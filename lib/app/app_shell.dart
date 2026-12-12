import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/platform/haptics.dart';
import '../core/theme/app_tokens.dart';
import '../core/widgets/app_button.dart';
import '../core/widgets/app_icons.dart';
import '../core/widgets/bottom_fade.dart';
import '../core/widgets/quiet_surface.dart';
import '../core/widgets/app_sheet.dart' show openSheetCount;
import '../core/widgets/ios_glass_view.dart';
import '../core/widgets/spring_selection.dart';
import '../core/widgets/top_fade.dart';

/// The four primary destinations. Order matches the prototype's `NAV`.
enum AppTab {
  home('home', '首页'),
  log('log', '回顾'),
  stats('stats', '统计'),
  settings('settings', '设置');

  const AppTab(this.id, this.label);

  final String id;
  final String label;
}

/// The selected destination.
///
/// Held in a provider rather than widget state so a page can move the user
/// somewhere else — saving a record returns to Home, which is what the
/// prototype does.
final activeTabProvider = StateProvider<AppTab>((ref) => AppTab.home);

double tabBarFloat(BuildContext context) {
  final inset = MediaQuery.paddingOf(context).bottom;
  // 竖屏 iPhone 的手势区包含额外留白。仅让胶囊靠近手势条，横屏和平板沿用安全区。
  if (Theme.of(context).platform == TargetPlatform.iOS &&
      MediaQuery.sizeOf(context).width < kWideLayoutBreakpoint &&
      MediaQuery.orientationOf(context) == Orientation.portrait &&
      inset >= 30) {
    return inset - 14;
  }
  return math.max(12, inset);
}

double _nativeTabBarHeight(BuildContext context) =>
    64 + MediaQuery.paddingOf(context).bottom;

double tabBarReserve(BuildContext context) => IosGlassScope.of(context)
    ? _nativeTabBarHeight(context) + 16
    : kBottomNavigationHeight + tabBarFloat(context) + 18;

double pageBottomInset(BuildContext context) {
  final playerInset = context
          .dependOnInheritedWidgetOfExactType<FloatingPlayerInset>()
          ?.height ??
      0;
  return tabBarReserve(context) + playerInset;
}

/// 为悬浮控件留出滚动余量，让位于列表末尾的内容也能滚到控件上方。
class FloatingPlayerInset extends InheritedWidget {
  const FloatingPlayerInset(
      {super.key, required this.height, required super.child});

  final double height;

  @override
  bool updateShouldNotify(FloatingPlayerInset oldWidget) =>
      height != oldWidget.height;
}

/// 页面在状态栏下方需要的留白。
///
/// 与 [pageBottomInset]、[pageGutter] 一样，由各页自己的滚动视图施加，
/// **不是**外壳上的 `SafeArea`。外壳级的 `SafeArea` 会把整个外壳按该内边距
/// 一起下移，于是渐变带的原点落到了状态栏下沿：状态栏那段完全没有渐变填充，
/// 而带内第一个停点正好是满值，两者形成一条横贯页面的硬分界。
/// 把留白放在这里，视口才能顶到物理顶端，内容滚进状态栏下面，
/// 渐变带整整 144px 也才有东西可模糊。
double pageTopInset(BuildContext context) =>
    MediaQuery.paddingOf(context).top +
    math.max(
      iosWindowControlClearance(context),
      MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint ? 48 : 24,
    );

/// The page's horizontal gutter.
///
/// Applied by each page's own scroll view rather than by the shell, so the
/// scroll viewport itself spans the full width. That matters for shadows: a
/// scroll view clips at its own edge, so padding applied *outside* it leaves a
/// full-width card with nowhere for its shadow to fall, and the shadow reads as
/// cut off down both sides. Inside the scroll view, the gutter becomes room the
/// shadow can use — which is what a content inset does on iOS.
double pageGutter(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width -
      MediaQuery.paddingOf(context).horizontal;
  return math.max(
      NativeLayout.listMargin, (width - NativeLayout.panelWidth) / 2);
}

/// 全部尺寸使用悬浮导航，宽屏保留独立的音效入口。
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.current,
    required this.onSelect,
    required this.child,
    this.onOpenNoise,
    this.showBottomNavigation = true,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final Widget child;
  final VoidCallback? onOpenNoise;
  final bool showBottomNavigation;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _scrolled = false;

  bool _onScroll(ScrollNotification notification) {
    // Only vertical scrolling of the page itself should raise the fade; a
    // horizontal drag inside a chart must not.
    if (notification.metrics.axis != Axis.vertical) return false;
    final next = notification.metrics.pixels > TopFade.revealAfter;
    if (next != _scrolled) setState(() => _scrolled = next);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // 页面留白与导航共用窗口宽度，避免横向安全区使两者跨过不同断点。
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;
    final native = IosGlassScope.of(context);
    final softHomeTopFade = widget.current == AppTab.home &&
        Theme.of(context).brightness == Brightness.light;
    return Stack(children: [
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        // No bottom padding here: the pages inset their own scroll
        // views. See [pageBottomInset].
        child: widget.child,
      ),
      // 弹层打开时由弹层自行处理顶部安全区。
      ValueListenableBuilder<int>(
        valueListenable: openSheetCount,
        builder: (context, open, _) => TopFade(
          visible: _scrolled && open == 0,
          tint: softHomeTopFade
              ? AppTokens.of(context).mist.withValues(alpha: 0.22)
              : null,
          blurSigma: softHomeTopFade ? 8 : 14,
        ),
      ),
      if (widget.showBottomNavigation)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ValueListenableBuilder<int>(
            valueListenable: openSheetCount,
            // 弹层自然覆盖底栏，保留系统玻璃及选中态，只暂停交互。
            builder: (context, open, child) => IgnorePointer(
              ignoring: open > 0,
              child: child!,
            ),
            child: Stack(alignment: Alignment.bottomCenter, children: [
              BottomFade(
                height: native
                    ? _nativeTabBarHeight(context) + 12
                    : kBottomNavigationHeight + tabBarFloat(context),
              ),
              SafeArea(
                top: false,
                bottom: false,
                child: Center(
                    child: ConstrainedBox(
                  constraints: const BoxConstraints(
                      maxWidth: NativeLayout.panelWidth + 40),
                  child: Padding(
                    padding: native
                        ? EdgeInsets.zero
                        : EdgeInsets.fromLTRB(20, 0, 20, tabBarFloat(context)),
                    child: Row(children: [
                      Expanded(
                          child: _BottomNavigation(
                              current: widget.current,
                              onSelect: widget.onSelect)),
                      if (isWide && widget.onOpenNoise != null) ...[
                        if (!native) const SizedBox(width: 10),
                        Padding(
                            padding: native
                                ? EdgeInsets.only(
                                    right: 20,
                                    bottom:
                                        MediaQuery.paddingOf(context).bottom)
                                : EdgeInsets.zero,
                            child: SizedBox.square(
                              key: const ValueKey('wide-noise-action'),
                              dimension: kBottomNavigationHeight,
                              child: QuietSurface(
                                semanticLabel: '助眠音效',
                                onTap: widget.onOpenNoise,
                                borderRadius: appButtonRadius,
                                child: Center(
                                    child: AppIcons.music(
                                        size: 24,
                                        color:
                                            AppTokens.of(context).textPrimary)),
                              ),
                            )),
                      ],
                    ]),
                  ),
                )),
              ),
            ]),
          ),
        ),
    ]);
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.current, required this.onSelect});

  final AppTab current;
  final ValueChanged<AppTab> onSelect;

  static final _labels = [for (final tab in AppTab.values) tab.label];

  @override
  Widget build(BuildContext context) {
    if (!IosGlassScope.of(context)) {
      return _TabBar(current: current, onSelect: onSelect);
    }
    return SizedBox(
      key: const ValueKey('app-bottom-navigation'),
      height: _nativeTabBarHeight(context),
      child: IosGlassView(
        control: IosGlassControl.tabs,
        properties: {
          'selected': current.index,
          'labels': _labels,
          'tint': AppTokens.of(context).accent.toARGB32(),
        },
        onAction: (index) {
          if (index is int && index >= 0 && index < AppTab.values.length) {
            onSelect(AppTab.values[index]);
          }
        },
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.current, required this.onSelect});

  final AppTab current;
  final ValueChanged<AppTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return SizedBox(
      key: const ValueKey('app-bottom-navigation'),
      height: kBottomNavigationHeight,
      child: QuietSurface(
        borderRadius: appButtonRadius,
        tint: MediaQuery.highContrastOf(context)
            ? tokens.bgCardSolid
            : tokens.navFrost,
        borderColor: tokens.navRim,
        blur: NativeLayout.blur,
        padding: const EdgeInsets.all(4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            SpringSelection(
              index: current.index,
              count: AppTab.values.length,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.navSelection,
                  borderRadius: appButtonRadius,
                ),
              ),
            ),
            Row(children: [
              for (final tab in AppTab.values)
                Expanded(
                    child: _TabItem(
                  tab: tab,
                  active: tab == current,
                  onTap: () => onSelect(tab),
                )),
            ]),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem(
      {required this.tab, required this.active, required this.onTap});

  final AppTab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final color = active ? tokens.accent : tokens.textPrimary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final glyph = _tabGlyph(tab, color, active);

    return Pressable(
      selected: active,
      semanticLabel: tab.label,
      feedbackRadius: appButtonRadius,
      haptic: false,
      onTap: () {
        AppHaptics.select();
        onTap();
      },
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: NativeLayout.row),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 28,
                height: 27,
                child: Center(
                  // 切换描边粗细时淡入淡出。
                  // 位移胶囊已经在滑，图标跟着换颜色与形状，整条标签才像一次动作。
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    switchInCurve: const Cubic(0.2, 0.8, 0.3, 1.15),
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.88, end: 1)
                            .animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey('${tab.id}-$active'),
                      child: glyph,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: reduceMotion ? Duration.zero : AppDurations.control,
                curve: AppMotion.standardCurve,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                  color: color,
                ),
                child: Text(tab.label,
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.5)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _tabGlyph(
  AppTab tab,
  Color color,
  bool active,
) {
  return AppIcons.tabGlyph(
    tab.id,
    active: active,
    size: 24,
    color: color,
  );
}
