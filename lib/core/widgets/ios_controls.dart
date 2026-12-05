import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../platform/haptics.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'app_button.dart';
import 'glass_surface.dart';
import 'ios_glass_view.dart';
import 'quiet_surface.dart';
import 'spring_selection.dart';

/// `ios-toggle` — a 52×32 track with a 26px thumb that travels 20px.
///
/// 滑块随拖动短暂拉伸，松手后沿同一方向平滑停靠。
///
/// **开关可以拖。** 按住滑块横向拖动，滑块跟着手指走，松手时按位置与甩动速度
/// 决定开 / 关；中途跨过中线补一次轻微触感。点击仍然是切换，两条路共用
/// [_IosToggleState._commit]——否则「点」与「拖」会在父层拒绝时给出两种不同的收尾。
class IosToggle extends StatefulWidget {
  const IosToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final FutureOr<void> Function(bool)? onChanged;
  final String? semanticLabel;

  @override
  State<IosToggle> createState() => _IosToggleState();
}

class _IosToggleState extends State<IosToggle> with TickerProviderStateMixin {
  /// 轨道内宽减去滑块后的行程：52 - 3×2 - 26。
  static const double _travel = 20;

  /// 拖拽时滑块最多横向拉长多少（iOS 那种「被拉出来一截」的手感）。
  static const double _maxStretch = 7;

  /// 甩动超过这个速度（逻辑像素/秒）就直接按方向判，不看松手位置。
  static const double _flingVelocity = 260;

  /// 0 = 关、1 = 开。拖拽时直接写值，点击与外部改值走动画。
  late final AnimationController _progress = AnimationController(
    vsync: this,
    value: widget.value ? 1 : 0,
    duration: AppDurations.springy,
  );

  /// 滑块横向拉伸的独立进度：按下拉长，松手缩回。
  late final AnimationController _stretch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );

  late final Listenable _repaint = Listenable.merge([_progress, _stretch]);

  /// 这次拖拽是否已经跨过中线。跨过时补一次触感，一来一回只响两次。
  bool _crossed = false;
  bool _committing = false;

  bool get _enabled => widget.onChanged != null;

  @override
  void didUpdateWidget(covariant IosToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _animateTo(widget.value ? 1 : 0);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _stretch.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _progress.value = target;
      return;
    }
    _progress.animateTo(
      target,
      duration: AppDurations.springy,
      curve: Curves.easeOutCubic,
    );
  }

  /// 提交一个目标值。
  ///
  /// 父层确认新值时由 didUpdateWidget 完成停靠；未确认时回到原值。
  Future<void> _commit(bool target) async {
    final onChanged = widget.onChanged;
    if (onChanged == null || _committing) return;
    final previous = widget.value;
    if (target == previous) {
      _animateTo(previous ? 1 : 0);
      return;
    }
    _committing = true;
    AppHaptics.select();
    try {
      await onChanged(target);
    } finally {
      // 留一帧给父层提交确认的值。等待权限或写库期间保持当前滑块位置。
      if (mounted) {
        final binding = WidgetsBinding.instance;
        binding.addPostFrameCallback((_) {
          if (!mounted) return;
          _committing = false;
          if (widget.value == previous) _animateTo(previous ? 1 : 0);
        });
        binding.ensureVisualUpdate();
      }
    }
  }

  void _onDragStart(DragStartDetails details) {
    if (!_enabled || _committing) return;
    _progress.stop();
    _crossed = _progress.value >= 0.5;
    _stretch.forward();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_enabled || _committing) return;
    final next = (_progress.value + details.delta.dx / _travel).clamp(0.0, 1.0);
    _progress.value = next;
    if ((next >= 0.5) != _crossed) {
      _crossed = next >= 0.5;
      AppHaptics.select();
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_enabled || _committing) return;
    _stretch.reverse();
    final velocity = details.primaryVelocity ?? 0;
    final target = velocity.abs() >= _flingVelocity
        ? velocity > 0
        : _progress.value >= 0.5;
    _commit(target);
  }

  void _onDragCancel() {
    if (!_enabled || _committing) return;
    _stretch.reverse();
    _animateTo(widget.value ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final enabled = _enabled;

    final supportsNativeGlass = IosGlassScope.of(context);
    if (IosGlassScope.usePlatformViews(context)) {
      return SizedBox(
        width: 68,
        height: 44,
        child: IosGlassView(
          control: IosGlassControl.toggle,
          properties: {
            'value': widget.value,
            'enabled': enabled,
            'label': widget.semanticLabel,
            'tint': tokens.accent.toARGB32(),
          },
          onAction: (value) {
            if (value is bool && value != widget.value) {
              widget.onChanged?.call(value);
            }
          },
        ),
      );
    }

    final toggle = Semantics(
      label: widget.semanticLabel,
      toggled: widget.value,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => _commit(!widget.value) : null,
          onHorizontalDragStart: enabled ? _onDragStart : null,
          onHorizontalDragUpdate: enabled ? _onDragUpdate : null,
          onHorizontalDragEnd: enabled ? _onDragEnd : null,
          onHorizontalDragCancel: enabled ? _onDragCancel : null,
          child: SizedBox(
            width: 52,
            height: 32,
            child: AnimatedBuilder(
              animation: _repaint,
              builder: (context, _) {
                // 先按固定行程定位中心，再限住拉伸量。手指停住时，
                // 宽度动画也不会把中心推离原位，包括贴近端点时。
                final t = _progress.value.clamp(0.0, 1.0);
                final center = 16 + t * _travel;
                final maxStretch = 2 * _travel * (t <= 0.5 ? t : 1 - t);
                final stretch = (_maxStretch * _stretch.value).clamp(
                  0.0,
                  maxStretch,
                );
                final knobWidth = 26 + stretch;
                final left = center - knobWidth / 2;
                final trackColor = Color.lerp(
                  const Color(0x52787880),
                  tokens.accent,
                  t,
                )!;
                final borderColor = Color.lerp(
                  Colors.white.withValues(alpha: 0.34),
                  Colors.transparent,
                  t,
                )!;

                return Stack(
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: trackColor,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          border: Border.all(color: borderColor),
                          boxShadow: t <= 0
                              ? null
                              : [
                                  BoxShadow(
                                    color: tokens.accent
                                        .withValues(alpha: 0.28 * t),
                                    blurRadius: 9,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: left,
                      top: 3,
                      width: knobWidth,
                      height: 26,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.24),
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    return supportsNativeGlass
        ? SizedBox(width: 68, height: 44, child: Center(child: toggle))
        : toggle;
  }
}

/// Segment label style, shared by the width measurement and the painted text so
/// the two can never disagree.
const _kSegmentTextStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w600,
  fontFeatures: AppTheme.tabular,
);

/// `ios-segmented-control` — a recessed track with a sliding raised selection.
///
/// The design uses this for the 7/14/30-day range on Statistics and the
/// appearance picker in Settings; both have exactly three options, but the
/// widget stays generic.
class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = false,
    this.fontSize = 12,
    this.minSegmentHeight = 44,
    this.trackColor,
  });

  final List<SegmentOption<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  /// When true the control fills its parent (Settings); otherwise it hugs its
  /// content (Statistics).
  final bool expand;
  final double fontSize;
  final double minSegmentHeight;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final textStyle = DefaultTextStyle.of(context)
        .style
        .merge(_kSegmentTextStyle)
        .copyWith(fontSize: fontSize);
    final index = segments.indexWhere((segment) => segment.value == selected);
    final activeIndex = index < 0 ? 0 : index;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (segments.isEmpty) return const SizedBox.shrink();
        var widest = 0.0;
        if (!expand || !constraints.hasBoundedWidth) {
          for (final segment in segments) {
            final painter = TextPainter(
              text: TextSpan(text: segment.label, style: textStyle),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout();
            widest = math.max(widest, painter.width);
            painter.dispose();
          }
        }
        final desiredWidth = expand && constraints.hasBoundedWidth
            ? constraints.maxWidth
            : (widest + 32) * segments.length + 6;
        final totalWidth = constraints.constrainWidth(desiredWidth);
        final segmentWidth = math.max(0.0, totalWidth - 6) / segments.length;

        return SizedBox(
          width: totalWidth,
          child: Container(
            decoration: BoxDecoration(
              color: trackColor ??
                  colorMix(tokens.textMuted, 0.18, tokens.bgMuted),
              borderRadius: appButtonRadius,
            ),
            padding: const EdgeInsets.all(3),
            child: Stack(
              children: [
                Positioned.fill(
                  child: SpringSelection(
                    index: activeIndex,
                    count: segments.length,
                    child: _SegmentCapsule(
                      key: const ValueKey('segmented-selection'),
                      tokens: tokens,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final segment in segments)
                      _Segment(
                        label: segment.label,
                        active: segment.value == selected,
                        width: segmentWidth,
                        textStyle: textStyle,
                        minHeight: minSegmentHeight,
                        onTap: () {
                          AppHaptics.select();
                          onChanged(segment.value);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 分段控件里那块会被推着走的选中片。
///
/// 它不单独做背景模糊：玻璃叠玻璃既读不清、又白花一次采样。改为一块
/// 「抬起来的」实面——外圈一条内缘亮边，底部一点投影；**顶部不画 1px 镜面线**，
/// 浅色模式下那条白线会在胶囊上缘留下一道硬边。
class _SegmentCapsule extends StatelessWidget {
  const _SegmentCapsule({super.key, required this.tokens});

  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? tokens.accentSoft
            : tokens.bgCardSolid,
        borderRadius: appButtonRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

class SegmentOption<T> {
  const SegmentOption({required this.value, required this.label});

  final T value;
  final String label;
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.active,
    required this.onTap,
    required this.textStyle,
    required this.minHeight,
    this.width,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final double? width;
  final TextStyle textStyle;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Pressable(
      selected: active,
      onTap: onTap,
      haptic: false,
      feedbackRadius: appButtonRadius,
      child: SizedBox(
        width: width,
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
          child: AnimatedDefaultTextStyle(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppDurations.control,
            curve: AppMotion.standardCurve,
            style: textStyle.copyWith(
              color: active ? tokens.textPrimary : tokens.textSecondary,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}

/// `ios-list-group` — a rounded grouped container whose rows are divided by a
/// hairline rule.
class IosListGroup extends StatelessWidget {
  const IosListGroup({
    super.key,
    required this.children,
    this.footer,
    this.onTap,
    this.semanticLabel,
    this.quiet = false,
  });

  final List<Widget> children;

  /// Optional muted row rendered under the group, inset to align with the
  /// primary text column (used by the sleep-import entry).
  final Widget? footer;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// 用**安静实体面**装这一组，而不是玻璃。
  ///
  /// 原型末层把 `.settings-surface` 这一族划给了「安静实体」——表单与列表容器
  /// 不参与氛围（见规格 §一）。默认仍是玻璃：容器形态本身没变，是**哪一页**用它
  /// 在变，所以由调用方点名，别的页面一个字节不受影响。
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      // Rows must fill the group. `center` (the default) shrink-wraps each row
      // to its own content and then centres it, which is what made a plain
      // label row look centred instead of left-aligned.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const InsetListDivider(),
          children[i],
        ],
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: SizedBox(
              width: double.infinity,
              child: DefaultTextStyle.merge(
                style: TextStyle(fontSize: 12, color: tokens.textMuted),
                child: footer!,
              ),
            ),
          ),
      ],
    );

    // 两种面只差「用哪一个」：`QuietSurface` 与 `GlassSurface` 的这五个参数同名同义。
    final radius = BorderRadius.circular(AppRadii.group);
    return quiet
        ? QuietSurface(
            borderRadius: radius,
            onTap: onTap,
            semanticLabel: semanticLabel,
            child: body,
          )
        : GlassSurface(
            borderRadius: radius,
            onTap: onTap,
            semanticLabel: semanticLabel,
            child: body,
          );
  }
}

/// `ios-list-item` — a 56px minimum row with a 12px internal gap.
///
/// 可点的行在按下时垫一层淡色底（iOS 表格那种按压反馈）。底色是矩形的，
/// 但行总是住在 `IosListGroup` 的圆角裁剪里，首行 / 末行的圆角由容器裁出来，
/// 这里不需要知道自己在组里的位置。
class IosListItem extends StatelessWidget {
  const IosListItem({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.minHeight = 56,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final double minHeight;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: child,
    );
    if (onTap == null) return row;
    return Pressable(
      onTap: onTap,
      haptic: haptic,
      scale: 1,
      feedbackRadius: BorderRadius.zero,
      child: row,
    );
  }
}

/// The rounded square icon badge used at the leading edge of list rows.
class ListIconBadge extends StatelessWidget {
  const ListIconBadge({
    super.key,
    required this.child,
    required this.background,
    this.size = 32,
    this.radius = 12,
  });

  final Widget child;
  final Color background;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}
