import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// 固定雾层高度，避免平板上把顶部光晕拉伸到整个页面。
class Atmosphere extends StatelessWidget {
  const Atmosphere({super.key, required this.child, this.scenic = false});
  final Widget child;
  final bool scenic;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return ColoredBox(
      color: tokens.bgBase,
      child: CustomPaint(
        painter: _Sky(tokens, scenic),
        child: child,
      ),
    );
  }
}

class _Sky extends CustomPainter {
  const _Sky(this.tokens, this.scenic);
  final AppTokens tokens;
  final bool scenic;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final mist = tokens.mist;
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: scenic
          ? [mist, tokens.horizon, tokens.bgBase]
          : [mist.withValues(alpha: .9), tokens.bgBase],
      stops: scenic ? const [0, .56, .82] : null,
    );
    canvas.drawRect(
        rect,
        Paint()
          ..shader = gradient.createShader(
              Rect.fromLTWH(0, 0, size.width, scenic ? 580 : 330)));
    final center =
        scenic ? Offset(size.width * .8, 175) : Offset(size.width * .92, 85);
    final radius = scenic ? size.width / 2 : 250.0;
    Color glow(double alpha) => tokens.primaryActionFill
        .withValues(alpha: tokens.isDark ? alpha / 2 : alpha);
    final light = RadialGradient(
      colors: scenic ? [glow(.55), glow(.16), glow(0)] : [glow(.34), glow(0)],
      stops: scenic ? const [0, .33, 1] : null,
    );
    canvas.drawRect(
        rect,
        Paint()
          ..shader = light
              .createShader(Rect.fromCircle(center: center, radius: radius)));
  }

  @override
  bool shouldRepaint(_Sky oldDelegate) =>
      tokens != oldDelegate.tokens || scenic != oldDelegate.scenic;
}
