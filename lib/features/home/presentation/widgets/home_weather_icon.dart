import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../domain/weather_snapshot.dart';

/// 首页的天气图标。天气文案和读屏说明由外层统一提供。
class HomeWeatherIcon extends StatelessWidget {
  const HomeWeatherIcon({
    super.key,
    required this.snapshot,
    required this.onImage,
  });

  final WeatherSnapshot snapshot;
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final condition = switch (snapshot.weatherCode) {
      0 => _Condition.clear,
      1 || 2 => _Condition.partlyCloudy,
      3 => _Condition.cloudy,
      45 || 48 => _Condition.fog,
      51 || 53 || 55 || 61 || 63 || 65 || 80 || 81 || 82 => _Condition.rain,
      71 || 73 || 75 || 77 || 85 || 86 => _Condition.snow,
      95 || 96 || 99 => _Condition.thunder,
      _ => null,
    };
    if (condition == null) {
      return SizedBox.square(
        dimension: 40,
        child: Center(
          child: Text(
            snapshot.weatherEmoji,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(fontSize: 26),
          ),
        ),
      );
    }

    final dark = onImage || Theme.of(context).brightness == Brightness.dark;
    final animate = !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    return _WeatherGlyph(
      condition: condition,
      isDay: snapshot.isDay,
      dark: dark,
      animate: animate,
    );
  }
}

enum _Condition { clear, partlyCloudy, cloudy, fog, rain, snow, thunder }

class _WeatherGlyph extends StatefulWidget {
  const _WeatherGlyph({
    required this.condition,
    required this.isDay,
    required this.dark,
    required this.animate,
  });

  final _Condition condition;
  final bool isDay;
  final bool dark;
  final bool animate;

  @override
  State<_WeatherGlyph> createState() => _WeatherGlyphState();
}

class _WeatherGlyphState extends State<_WeatherGlyph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _phase = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _phase.repeat();
  }

  @override
  void didUpdateWidget(_WeatherGlyph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate == widget.animate) return;
    if (widget.animate) {
      _phase.repeat();
    } else {
      _phase.reset();
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: const Size.square(40),
        painter: _WeatherPainter(
          phase: _phase,
          condition: widget.condition,
          isDay: widget.isDay,
          dark: widget.dark,
        ),
      ),
    );
  }
}

class _WeatherPainter extends CustomPainter {
  _WeatherPainter({
    required this.phase,
    required this.condition,
    required this.isDay,
    required this.dark,
  }) : super(repaint: phase);

  final Animation<double> phase;
  final _Condition condition;
  final bool isDay;
  final bool dark;

  Color get _gold => dark ? const Color(0xFFFFD58B) : const Color(0xFFAC6924);
  Color get _cloudInk => dark ? DuskColors.cream : DuskColors.raised;
  Color get _cloudFill =>
      dark ? const Color(0xFFCEDACC) : const Color(0xFFD9E5D6);
  Color get _water => dark ? const Color(0xFFA5DDF3) : const Color(0xFF3C7287);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 40, size.height / 40);
    final cycle = phase.value * 2 * math.pi;
    final drift = math.sin(cycle);

    switch (condition) {
      case _Condition.clear:
        _skyLight(canvas, const Offset(20, 20), 1, cycle);
      case _Condition.partlyCloudy:
        _skyLight(canvas, const Offset(13, 13), 0.70, cycle);
        _cloud(canvas, Offset(6 + drift * 1.4, 6));
      case _Condition.cloudy:
        _cloud(canvas, Offset(-1 - drift, -4), faint: true);
        _cloud(canvas, Offset(4 + drift * 1.4, 5));
      case _Condition.fog:
        _cloud(canvas, Offset(2 + drift, -4), faint: true);
        for (var row = 0; row < 3; row++) {
          final shift = math.sin(cycle + row * 0.9) * 2;
          final y = 24.0 + row * 5;
          canvas.drawLine(
            Offset(6 + row * 3 + shift, y),
            Offset(33 - row + shift, y),
            _stroke(_cloudInk, 1.7),
          );
        }
      case _Condition.rain:
        _cloud(canvas, const Offset(2, -5));
        for (var drop = 0; drop < 3; drop++) {
          final progress = (phase.value * 2 + drop / 3 + 0.25) % 1;
          final start =
              Offset(13.0 + drop * 7 - progress * 2, 26 + progress * 7);
          canvas.drawLine(
            start,
            start + const Offset(-1.5, 3.5),
            _stroke(_water.withValues(alpha: math.sin(progress * math.pi)), 2),
          );
        }
      case _Condition.snow:
        _cloud(canvas, const Offset(2, -5));
        for (var flake = 0; flake < 3; flake++) {
          final center = Offset(
            12.0 + flake * 8 + math.sin(cycle + flake) * 1.2,
            30 + math.cos(cycle + flake) * 2 + (flake.isOdd ? 2 : 0),
          );
          _rays(canvas, center, 3, 0, 2.8, cycle / 3, _stroke(_water, 1.25),
              bothDirections: true);
        }
      case _Condition.thunder:
        _cloud(canvas, const Offset(2, -5));
        canvas.drawPath(
          Path()
            ..moveTo(20, 24)
            ..lineTo(16, 31)
            ..lineTo(21, 31)
            ..lineTo(18, 38)
            ..lineTo(27, 28)
            ..lineTo(22, 28)
            ..lineTo(24, 24)
            ..close(),
          Paint()..color = _gold.withValues(alpha: 0.87 + drift * 0.13),
        );
    }
    canvas.restore();
  }

  void _skyLight(Canvas canvas, Offset center, double scale, double cycle) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    if (isDay) {
      canvas.drawCircle(Offset.zero, 7.7, Paint()..color = _gold);
      _rays(canvas, Offset.zero, 8, 11, 14, cycle / 8, _stroke(_gold, 1.75));
    } else {
      final moon = Path()
        ..moveTo(3, -11)
        ..cubicTo(-9, -13, -16, 1, -7, 9)
        ..cubicTo(-2, 14, 7, 12, 11, 6)
        ..cubicTo(1, 9, -6, -3, 3, -11)
        ..close();
      canvas.drawPath(moon, Paint()..color = _gold);
      final star = Offset(9, -5 + math.sin(cycle) * 1.8);
      _rays(canvas, star, 4, 0, 3, 0, _stroke(_gold, 1.35));
    }
    canvas.restore();
  }

  void _cloud(Canvas canvas, Offset offset, {bool faint = false}) {
    final shape = Path()
      ..moveTo(10, 27)
      ..cubicTo(3, 27, 2, 17, 10, 16)
      ..cubicTo(12, 9, 22, 8, 25, 17)
      ..cubicTo(34, 16, 36, 27, 28, 27)
      ..close();
    final cloud = shape.shift(offset);
    final fill = faint ? Color.lerp(_cloudFill, _cloudInk, 0.30)! : _cloudFill;
    canvas.drawPath(cloud, Paint()..color = fill);
    canvas.drawPath(cloud, _stroke(_cloudInk, 1.3));
  }

  void _rays(
    Canvas canvas,
    Offset center,
    int count,
    double inner,
    double outer,
    double angle,
    Paint stroke, {
    bool bothDirections = false,
  }) {
    final turn = bothDirections ? math.pi : 2 * math.pi;
    for (var ray = 0; ray < count; ray++) {
      final direction = Offset.fromDirection(angle + turn * ray / count);
      canvas.drawLine(
        center + direction * (bothDirections ? -outer : inner),
        center + direction * outer,
        stroke,
      );
    }
  }

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(_WeatherPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.condition != condition ||
      oldDelegate.isDay != isDay ||
      oldDelegate.dark != dark;
}
