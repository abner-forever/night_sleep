import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';

import '../platform/haptics.dart';
import '../theme/app_tokens.dart';
import 'app_button.dart';
import 'ios_glass_view.dart';
import 'quiet_surface.dart';

/// How many bottom sheets are on screen.
///
/// The prototype retires the top scroll fade while a sheet is open, so the
/// navigation chrome has to know. A counter rather than a flag, because sheets
/// stack — a wheel picker opens on top of the sound sheet.
///
/// It is driven by the host's lifecycle, not by the `showAppSheet` future: a
/// sheet that is torn down without being popped would otherwise leave the count
/// permanently above zero and retire the fade for good.
final openSheetCount = ValueNotifier<int>(0);

/// 面板下滑关闭的两个判据：甩动速度够快，或者位移超过面板高度的这个比例。
///
/// **顶部常量而不是 [_SheetHostState] 的私有字段**：会话页那个整屏面板
/// （`sleep_session_page.dart` 的下拉关闭）要用同一份。两份拷贝会漂，而
/// `.claude/skills/flutter-pitfalls/SKILL.md` 已经把这两个数写成了项目级知识。
const double kPanelDismissVelocity = 700.0;
const double kPanelDismissFraction = 0.28;

/// Opens a bottom sheet styled like the prototype's `.sheet-panel`.
///
/// Built on a dialog route rather than [showModalBottomSheet] for two reasons:
///
///  * the design blurs its own scrim (`backdrop-filter: blur(14px)`), and
///    `showModalBottomSheet` gives no way to blur the barrier;
///  * the scrim has to **fade**, not ride up with the panel. When the scrim is
///    a child of the sheet, it inherits the sheet's slide transition and appears
///    to be dragged in from the bottom edge.
///
/// [_SheetRoute] 接管转场和退场时长。`showGeneralDialog`
/// 不暴露那个参数，而进场 340ms / 退场 240ms 的差别正是「升起来从容、收回去干脆」
/// 的来处——两者共用一个时长时，关闭看起来像先愣了一下再走。
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool expanded = false,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  // `rootNavigator: true` 与原来的 `showGeneralDialog` 默认值一致：弹层挂在根
  // Navigator 上，不随调用点的局部 Navigator 走。
  return Navigator.of(context, rootNavigator: true).push<T>(
    _SheetRoute<T>(
      barrierDismissible: isDismissible,
      barrierLabel: '关闭',
      // The host paints the blurred scrim itself — a barrier colour would be an
      // opaque layer *over* that blur. Transparent keeps the route's own modal
      // semantics and focus handling without painting anything.
      barrierColor: Colors.transparent,
      transitionDuration: reduceMotion ? Duration.zero : AppDurations.sheetIn,
      reduceMotion: reduceMotion,
      pageBuilder: (context, animation, secondaryAnimation) => _SheetHost(
        animation: animation,
        isDismissible: isDismissible,
        expanded: expanded,
        child: Builder(builder: builder),
      ),
    ),
  );
}

class _SheetRoute<T> extends RawDialogRoute<T> {
  _SheetRoute({
    required super.pageBuilder,
    required super.barrierDismissible,
    required super.barrierColor,
    required super.barrierLabel,
    required super.transitionDuration,
    required this.reduceMotion,
  }) : super(
          // 面板自己处理位移，只有蒙层需要淡入淡出。
          transitionBuilder: (context, animation, secondaryAnimation, child) =>
              child,
        );

  final bool reduceMotion;

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : AppDurations.sheetOut;
}

/// Lets any [AppSheet] nested in the host wire its drag handle to the host's
/// gesture state without threading callbacks through every sheet body.
class _SheetDragScope extends InheritedWidget {
  const _SheetDragScope({
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onHandleTap,
    required this.isDismissible,
    required super.child,
  });

  final ValueChanged<double> onDragUpdate;
  final void Function(double velocity) onDragEnd;
  final VoidCallback onHandleTap;
  final bool isDismissible;

  static _SheetDragScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SheetDragScope>();

  @override
  bool updateShouldNotify(_SheetDragScope oldWidget) => false;
}

class _SheetHost extends StatefulWidget {
  const _SheetHost({
    required this.child,
    required this.isDismissible,
    required this.animation,
    required this.expanded,
  });

  final Widget child;
  final bool isDismissible;
  final Animation<double> animation;
  final bool expanded;

  @override
  State<_SheetHost> createState() => _SheetHostState();
}

/// 自定义弹窗与通用弹窗共享生命周期，退场完成后才恢复底层原生控件。
mixin SheetVisibility<T extends StatefulWidget> on State<T> {
  @override
  void initState() {
    super.initState();
    _adjustSheetCount(1);
  }

  @override
  void dispose() {
    // Paired with `initState` rather than with the route future, so the count
    // cannot drift if a host goes away without being popped.
    _adjustSheetCount(-1);
    super.dispose();
  }

  /// Moves [openSheetCount] without notifying mid-build.
  ///
  /// Both `initState` and `dispose` run inside the build phase — a route is
  /// mounted and unmounted while the tree is being built or finalised. Notifying
  /// there makes the navigation chrome's `ValueListenableBuilder` call
  /// `setState` mid-build, which throws "setState() called during build". It only
  /// surfaces once a sheet and the shell are on screen together, so it appears
  /// on every real open and close and in no isolated widget test.
  static void _adjustSheetCount(int delta) {
    scheduleMicrotask(() {
      final next = openSheetCount.value + delta;
      openSheetCount.value = next < 0 ? 0 : next;
    });
  }
}

class _SheetHostState extends State<_SheetHost>
    with SingleTickerProviderStateMixin, SheetVisibility {
  /// 进场 / 退场各用各的曲线。`FadeTransition` 与 `SlideTransition` 共用它，
  /// 蒙层才不会在面板收回去之后还多留一截。
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: widget.animation,
    curve: AppMotion.sheetEnterCurve,
    reverseCurve: AppMotion.sheetExitCurve,
  );

  /// 面板沿关闭方向的位移（逻辑像素）。
  ///
  /// 用控制器而不是 `setState` 的数字：松手没够着关闭阈值时要**弹回去**，
  /// 直接赋 0 是瞬移，没有回弹。
  late final AnimationController _drag = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  /// 进场时面板从 98.5% 长到 100%，落位有一点「压下来」的重量感。
  late final Animation<double> _scale = Tween<double>(
    begin: widget.expanded ? 1 : 0.985,
    end: 1,
  ).animate(_curved);

  double _panelHeight = 0;
  bool _pullFromTop = false;

  // 只接管从顶部开始的下拉，正文从中途滚回顶部时不能顺势关掉面板。
  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (notification is ScrollStartNotification) {
      _pullFromTop = notification.dragDetails != null &&
          notification.metrics.extentBefore == 0;
    } else if (_pullFromTop &&
        notification is OverscrollNotification &&
        notification.dragDetails != null &&
        notification.overscroll < 0) {
      _onDragUpdate(-notification.overscroll);
    } else if (_pullFromTop &&
        notification is ScrollUpdateNotification &&
        notification.metrics.extentBefore > 0) {
      _pullFromTop = false;
      _resetDrag();
    } else if (_pullFromTop && notification is ScrollEndNotification) {
      _pullFromTop = false;
      if (_drag.value > 0) {
        _onDragEnd(notification.dragDetails?.primaryVelocity ?? 0);
      }
    }
    return false;
  }

  Widget _panelGestures(Widget child) {
    if (!widget.expanded || !widget.isDismissible) return child;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        dragStartBehavior: DragStartBehavior.down,
        // 固定标题和短列表没有滚动通知，直接跟随手指。
        onVerticalDragUpdate: (details) => _onDragUpdate(details.delta.dy),
        onVerticalDragEnd: (details) =>
            _onDragEnd(details.primaryVelocity ?? 0),
        onVerticalDragCancel: () {
          if (_drag.value > 0) _resetDrag();
        },
        child: child,
      ),
    );
  }

  @override
  void dispose() {
    _curved.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _onDragUpdate(double delta) {
    if (!widget.isDismissible) return;
    // 下拉时直接跟手，不经过动画——中间那一帧的延迟会被手指看成「粘」。
    _drag.stop();
    _drag.value = (_drag.value + delta).clamp(0.0, double.infinity);
  }

  void _onDragEnd(double velocity) {
    if (!widget.isDismissible) return;
    final flung = velocity > kPanelDismissVelocity;
    final extent = _panelHeight;
    final pulled = extent > 0 && _drag.value > extent * kPanelDismissFraction;
    if ((flung || pulled) && ModalRoute.isCurrentOf(context) == true) {
      // 不复位位移：路由的退场动画接着从这里往下滑走。复位会让面板先跳回
      // 原位再下滑，是一次看得见的闪跳。
      Navigator.of(context).pop();
      return;
    }
    _resetDrag();
  }

  void _resetDrag() {
    // 没够着阈值：弹回原位，而不是瞬移回去。
    if (MediaQuery.disableAnimationsOf(context)) {
      _drag.value = 0;
      return;
    }
    _drag.animateTo(
      0,
      duration: AppDurations.sheetSettle,
      curve: AppMotion.standardCurve,
    );
  }

  void _dismiss() {
    if (!widget.isDismissible) return;
    AppHaptics.tap();
    // 点蒙层 / 点把手时可能还有一次回弹在跑，先停下，退场动画自己会接管。
    _drag.stop();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final media = MediaQuery.of(context);
    final isWide = media.size.width >= (widget.expanded ? 768 : 640);

    // iOS 平台视图由 UIKit 单独合成。整屏模糊会在原生玻璃控件上叠出一块滤镜。
    final scrimColor = media.highContrast
        ? tokens.overlayScrim.withValues(alpha: 0.68)
        : tokens.overlayScrim;
    final dim = ColoredBox(color: scrimColor);
    final scrim = FadeTransition(
      opacity: _curved,
      child: media.highContrast || IosGlassScope.of(context)
          ? dim
          : BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              blendMode: BlendMode.src,
              child: dim,
            ),
    );

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.isDismissible ? _dismiss : null,
            child: scrim,
          ),
        ),
        Positioned.fill(
          left: media.padding.left,
          right: media.padding.right,
          bottom: media.viewInsets.bottom,
          child: Align(
            alignment: widget.expanded && isWide
                ? Alignment.center
                : Alignment.bottomCenter,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(_curved),
              // 位移在缩放的**外面**：拖拽跟手的是屏幕像素，不该被进场时那
              // 1.5% 的缩放折算一遍。
              child: AnimatedBuilder(
                animation: _drag,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, _drag.value),
                  child: child,
                ),
                child: ScaleTransition(
                  scale: _scale,
                  alignment: Alignment.bottomCenter,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      _panelHeight = widget.expanded && isWide
                          ? math.max(0, constraints.maxHeight - 56)
                          : constraints.maxHeight;
                      return ConstrainedBox(
                        // 宽屏限宽，但**下沿一律贴屏幕底**。原型那条「宽屏浮起
                        // 24px」是桌面浏览器的规则：这里照搬会在面板下缘留出
                        // 一条遮罩，面板像是悬空断在屏幕底之上（使用方在 iPad
                        // 横屏上实测后裁定，见规格第 8 章）。
                        constraints: BoxConstraints(
                          maxWidth: isWide
                              ? (widget.expanded ? 620 : 560)
                              : double.infinity,
                          maxHeight: math.max(
                            0,
                            widget.expanded
                                ? _panelHeight
                                : math.min(constraints.maxHeight * 0.92,
                                    constraints.maxHeight - media.padding.top),
                          ),
                        ),
                        child: _SheetDragScope(
                          onDragUpdate: _onDragUpdate,
                          onDragEnd: _onDragEnd,
                          onHandleTap: _dismiss,
                          isDismissible: widget.isDismissible,
                          child: _panelGestures(widget.child),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The grabber.
///
/// Visually it is the design's 34×5px bar, but it carries a taller invisible hit
/// area and owns the sheet's two dismiss gestures: tap to close, and a
/// finger-following pull. The drag deliberately lives **here** and not on the
/// whole panel — the detail sheet's body is a scroll view, and a panel-wide
/// vertical drag would fight it for every scroll.
class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final scope = _SheetDragScope.maybeOf(context);
    final canDismiss = scope?.isDismissible ?? false;

    final handle = SizedBox(
      height: canDismiss ? 44 : 28,
      child: Center(
        child: Container(
          width: 36,
          height: 5,
          decoration: BoxDecoration(
            color: MediaQuery.highContrastOf(context)
                ? tokens.textSecondary
                : tokens.ink3,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
        ),
      ),
    );
    if (!canDismiss || scope == null) return handle;
    return Semantics(
      label: '收起面板',
      button: true,
      onTap: scope.onHandleTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: scope.onHandleTap,
        onVerticalDragUpdate: (details) => scope.onDragUpdate(details.delta.dy),
        onVerticalDragEnd: (details) =>
            scope.onDragEnd(details.primaryVelocity ?? 0),
        onVerticalDragCancel: () => scope.onDragEnd(0),
        child: handle,
      ),
    );
  }
}

class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    this.child,
    this.slivers,
    this.showHandle = true,
    this.padding,
    this.scrollable = false,
    this.heightFactor,
    this.expanded = false,
    this.background,
    this.respectTopSafeArea = true,
  }) : assert(
          (child == null) != (slivers == null),
          'AppSheet 要么给 child，要么给 slivers——两者只能有一个。',
        );

  final Widget? child;
  final bool showHandle;
  final EdgeInsetsGeometry? padding;

  /// Wraps [child] in a scroll view; used by the tall detail sheet.
  final bool scrollable;

  /// 面板高度 = 屏幕高度 × 这个比例；`null` = 按内容收放（上限仍是宿主的 92%）。
  ///
  /// 睡眠详情页用 2/3 固定一个「半弹窗」：内容多了在面板里滚，内容少了面板也不缩。
  final double? heightFactor;
  final bool expanded;
  final Widget? background;

  /// 是否由 [AppSheet] 统一避让顶部安全区。
  ///
  /// 普通弹层保持开启；带自绘吸顶导航的全屏弹层要关掉，让导航底板从屏幕
  /// 物理顶部开始绘制，再由导航自身把状态栏高度算进行高。否则状态栏和
  /// 导航会各铺一层不同背景，交界处出现一条硬边。
  final bool respectTopSafeArea;

  /// 直接由 sliver 组成的正文，与 [child] 二选一。
  ///
  /// 详情页的片段列表可能上百条，`SingleChildScrollView` + `Column` 会一次建完
  /// **整份**内容（每张卡还带 38 根波形条），弹窗第一帧因此被拖到动画都看不见。
  /// 改由 sliver 列表按需构建，只有真正进到视口里的卡片才存在。
  ///
  /// 走这条路时面板占满宿主给的可用高度（详情页再按 [heightFactor] 定成 2/3 屏）。
  final List<Widget>? slivers;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final media = MediaQuery.of(context);
    const radius = Radius.circular(AppRadii.sheet);

    final Widget content;
    if (slivers != null) {
      content = CustomScrollView(
        physics: expanded ? const ClampingScrollPhysics() : null,
        slivers: [
          ...slivers!,
          // 安全区留白放在滚动内容**里面**，与 `scrollable` 那条路同一个口径。
          SliverToBoxAdapter(child: SizedBox(height: media.padding.bottom)),
        ],
      );
    } else {
      Widget padded = Padding(
        padding: padding ?? EdgeInsets.zero,
        child: child!,
      );
      if (scrollable) {
        padded = SingleChildScrollView(
          physics: expanded ? const ClampingScrollPhysics() : null,
          padding: EdgeInsets.only(bottom: media.padding.bottom),
          child: padded,
        );
      } else {
        padded = Padding(
          padding: EdgeInsets.only(bottom: media.padding.bottom),
          child: padded,
        );
      }
      content = padded;
    }

    // 全屏面板从第一帧起遮住底页；UIKit 底栏上方也避免跨平台模糊产生色带。
    final solid = expanded || IosGlassScope.of(context);
    final panel = QuietSurface(
      borderRadius: expanded
          ? const BorderRadius.all(radius)
          : const BorderRadius.vertical(top: radius),
      tint: solid ? tokens.sheetBg : tokens.bgCard,
      blur: solid ? 0 : NativeLayout.blur,
      // 弹层按内容收放：不要像卡片那样强行撑满宿主宽度。
      expandWidth: false,
      // A sheet is not a `Dialog`, and `showGeneralDialog` — unlike
      // `showDialog` — wraps its route in nothing. Without a `Material`
      // ancestor every `Text` in here falls back to Flutter's error style,
      // which renders as a yellow double underline under all of it.
      child: Stack(
        children: [
          if (background != null) Positioned.fill(child: background!),
          Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: respectTopSafeArea &&
                  expanded &&
                  media.size.width < kWideLayoutBreakpoint,
              bottom: false,
              left: false,
              right: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showHandle) const _SheetHandle(),
                  Flexible(child: content),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (expanded) return SizedBox.expand(child: panel);
    if (heightFactor == null) return panel;
    return SizedBox(height: media.size.height * heightFactor!, child: panel);
  }
}

/// `关闭 / 标题 / 占位` toolbar used by the noise sheet.
class SheetToolbar extends StatelessWidget {
  const SheetToolbar({
    super.key,
    required this.title,
    this.subtitle,
    this.onClose,
    this.closeLabel = '关闭',
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onClose;
  final String closeLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border, width: 0.5)),
      ),
      child: Row(
        children: [
          if (onClose != null)
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  label: closeLabel,
                  onTap: onClose,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  foregroundColor: tokens.textMuted,
                ),
              ),
            )
          else
            const Spacer(),
          Expanded(
            flex: 3,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontFeatures: const [ui.FontFeature.tabularFigures()],
                      color: tokens.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}
