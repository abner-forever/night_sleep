import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../night_style.dart';

const _sleepMoonOutline =
    'M76 16C51 20 32 39 32 63c0 25 20 45 45 45 15 0 28-7 36-19'
    '-9 4-19 5-29 3-22-4-36-23-33-45 2-14 11-25 25-31Z';

/// 会话页的月牙轮廓。浮动和外部光晕由 [SleepMoonOrbit] 绘制。
const String sleepMoonSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="14 0 120 120">
  <defs>
    <linearGradient id="sleep-moon-body" x1="24" y1="18" x2="96" y2="104"
      gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#fff7e6"/>
      <stop offset=".42" stop-color="#e2d7ba"/>
      <stop offset="1" stop-color="#9ba88d"/>
    </linearGradient>
    <linearGradient id="sleep-moon-edge" x1="42" y1="24" x2="83" y2="93"
      gradientUnits="userSpaceOnUse">
      <stop stop-color="#ffffff" stop-opacity=".78"/>
      <stop offset="1" stop-color="#d7dfc9" stop-opacity=".08"/>
    </linearGradient>
    <radialGradient id="sleep-moon-crater">
      <stop stop-color="#7f927f" stop-opacity=".5"/>
      <stop offset=".72" stop-color="#bdc8ad" stop-opacity=".18"/>
      <stop offset="1" stop-color="#fff0da" stop-opacity=".45"/>
    </radialGradient>
    <clipPath id="sleep-moon-clip">
      <path d="$_sleepMoonOutline"/>
    </clipPath>
  </defs>
  <path d="$_sleepMoonOutline"
    fill="url(#sleep-moon-body)"/>
  <g clip-path="url(#sleep-moon-clip)">
    <ellipse cx="43" cy="63" rx="7" ry="5" fill="url(#sleep-moon-crater)"
      transform="rotate(-18 45 62)"/>
    <ellipse cx="63" cy="91" rx="6" ry="4" fill="url(#sleep-moon-crater)"
      transform="rotate(22 61 87)"/>
    <ellipse cx="48" cy="38" rx="3.5" ry="2.5" fill="url(#sleep-moon-crater)"/>
    <path d="M29 74c17-9 32-24 41-44" fill="none" stroke="url(#sleep-moon-edge)"
      stroke-width="5" stroke-linecap="round"/>
  </g>
  <path d="M76 16C51 20 32 39 32 63c0 25 20 45 45 45" fill="none"
    stroke="#FFFFFF" stroke-opacity=".58" stroke-width="1.2" stroke-linecap="round"/>
</svg>
''';

class SleepMoonMark extends StatelessWidget {
  const SleepMoonMark({super.key, this.size = 84});

  final double size;

  @override
  Widget build(BuildContext context) {
    // 原型 `.sleep-moon-mark { overflow: visible }`：月牙的两端会稍稍越出盒子，
    // 裁掉就会削掉两个尖。
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.string(
        sleepMoonSvg,
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    );
  }
}

/// 月亮 + 外面那圈轨道光晕。
///
/// `.sleep-moon-orbit`：116 见方的圆框，`1px rgba(150,167,255,.18)` 描边 + 径向
/// 渐变底 + 内外两层光晕。会话页中央那个大月亮（132 见方）额外套一层上下浮动。
class SleepMoonOrbit extends StatefulWidget {
  const SleepMoonOrbit({super.key, this.size = 116, this.live = false});

  /// 外圈直径。原型 setup 态是 116，激活态是 132。
  final double size;

  /// 激活态：整圈上下浮动（原型 `sleepFloat`，5 秒）。
  final bool live;

  @override
  State<SleepMoonOrbit> createState() => _SleepMoonOrbitState();
}

class _SleepMoonOrbitState extends State<SleepMoonOrbit>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );

  /// `live` 为真且没开减弱动态效果 → 起表；否则 → 停表。
  ///
  /// 减弱动态效果时停表既是无障碍要求（对应原型 CSS 的
  /// `@media (prefers-reduced-motion: reduce)`），也是测试能收敛的前提：
  /// 循环动画会让 `pumpAndSettle()` 永不收敛（见计划头部的 Global Constraints）。
  void _sync() {
    if (widget.live && !NightStyle.reduceMotion(context)) {
      if (!_float.isAnimating) _float.repeat();
    } else {
      _float.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 覆盖 MediaQuery（减弱动态效果）变化这一路。
    _sync();
  }

  @override
  void didUpdateWidget(SleepMoonOrbit oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 父组件在同一个元素位置重建、只把 `live` 从 false 翻成 true 时，
    // `didChangeDependencies` 不会再跑（State 被复用、依赖没变），只有这里能接住，
    // 否则月亮会静默地不浮动。
    _sync();
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.size;
    return AnimatedBuilder(
      animation: _float,
      builder: (context, child) => Transform.translate(
        // 原型 `@keyframes sleepFloat { 50% { transform: translateY(-7px) } }`
        // 配 `5s infinite`，**没有 alternate**：5 秒是「升到顶再落下」的一整轮，
        // 不是往返两轮。把 0→1 折成三角波（0→1→0）再套缓动，正好对上。
        offset: Offset(
          0,
          -7 *
              Curves.easeInOut.transform(
                1 - (2 * _float.value - 1).abs(),
              ),
        ),
        child: child,
      ),
      child: SizedBox(
        width: d,
        height: d,
        child: Center(child: SleepMoonMark(size: d * 0.79)),
      ),
    );
  }
}
