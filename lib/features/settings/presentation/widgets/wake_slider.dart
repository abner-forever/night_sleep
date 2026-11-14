import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../../../core/platform/haptics.dart';
import '../../../../core/theme/app_tokens.dart';

/// 每晚睡眠目标的无滑块刻度尺，交互参考 Bencho Wake Slider。
/// https://bencho.dev/licence
class WakeSlider extends StatefulWidget {
  const WakeSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.format,
    this.min = 5,
    this.max = 12,
    this.step = 0.5,
    this.semanticLabel = '每晚睡眠目标',
  });

  final double value;
  final ValueChanged<double> onChanged;
  final String Function(double hours) format;
  final double min;
  final double max;
  final double step;
  final String semanticLabel;

  @override
  State<WakeSlider> createState() => _WakeSliderState();
}

class _WakeSliderState extends State<WakeSlider>
    with SingleTickerProviderStateMixin {
  static const _height = 52.0;
  static const _barWidth = 3.0;
  static const _barPitch = 7.0; // 3 像素刻度之间留 4 像素。
  static const _maxBars = 64;

  final _energy = List<double>.filled(_maxBars, 0);
  final _frame = ValueNotifier<int>(0);
  final _dragClock = Stopwatch();
  late final Ticker _ticker = createTicker(_tick);
  Duration _previousFrame = Duration.zero;
  double _lastX = 0;
  double _speed = 0;
  double? _dragValue;
  double? _lastEmitted;
  bool _focused = false;

  double get _value => _dragValue ?? widget.value;

  double _fraction(double value) => widget.max > widget.min
      ? ((value - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0)
      : 0;

  double _snap(double value) {
    final steps = ((value - widget.min) / widget.step).round();
    return (widget.min + steps * widget.step).clamp(widget.min, widget.max);
  }

  void _tick(Duration elapsed) {
    final dt = math.min(0.05, (elapsed - _previousFrame).inMicroseconds / 1e6);
    _previousFrame = elapsed;
    // 所有刻度用同一衰减率，越早被扫过的刻度越早回落。
    final fall = math.exp(-dt * 6.5);
    var live = false;
    for (var i = 0; i < _energy.length; i++) {
      final next = _energy[i] * fall;
      _energy[i] = next < 0.002 ? 0 : next;
      live = live || _energy[i] > 0;
    }
    // 每帧只重绘刻度，数值变化才重建控件。
    _frame.value++;
    if (!live) _ticker.stop();
  }

  void _wake(double from, double to, double speed, int bars) {
    if (speed <= 0 || MediaQuery.disableAnimationsOf(context)) return;
    final a = (from * (bars - 1)).round();
    final b = (to * (bars - 1)).round();
    // 将速度映射到饱和曲线，快速扫动时每根刻度最多升到 2.6 倍。
    final push = 1 - math.exp(-speed / 900);
    for (var i = math.min(a, b); i <= math.max(a, b); i++) {
      _energy[i] = math.max(_energy[i], push);
    }
    if (!_ticker.isActive) {
      _previousFrame = Duration.zero;
      _ticker.start();
    }
  }

  void _change(double next) {
    AppHaptics.select();
    widget.onChanged(next);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final value = _value;
    final canIncrease = value < widget.max;
    final canDecrease = value > widget.min;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      slider: true,
      label: widget.semanticLabel,
      value: widget.format(value),
      increasedValue:
          canIncrease ? widget.format(_snap(value + widget.step)) : null,
      decreasedValue:
          canDecrease ? widget.format(_snap(value - widget.step)) : null,
      onIncrease:
          canIncrease ? () => _change(_snap(value + widget.step)) : null,
      onDecrease:
          canDecrease ? () => _change(_snap(value - widget.step)) : null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final bars = ((width + 4) / _barPitch).floor().clamp(2, _maxBars);

          void move(double dx, {required bool dragging}) {
            if (width <= 0) return;
            final fraction = (dx / width).clamp(0.0, 1.0);
            final next =
                _snap(widget.min + fraction * (widget.max - widget.min));
            if (dragging) {
              final dt = math.max(0.008, _dragClock.elapsedMicroseconds / 1e6);
              // 平滑相邻采样的速度，单帧抖动不会把刻度突然拉高。
              _speed = 0.5 * _speed + 0.5 * (dx - _lastX).abs() / dt;
              _wake((_lastX / width).clamp(0.0, 1.0), fraction, _speed, bars);
              _dragClock.reset();
              _lastX = dx;
            }
            if (next == (_lastEmitted ?? _value)) return;
            if (dragging) {
              _lastEmitted = next;
              setState(() => _dragValue = next);
            }
            _change(next);
          }

          void stop() {
            _dragClock.stop();
            _lastEmitted = null;
            if (_dragValue != null) setState(() => _dragValue = null);
          }

          return Focus(
            includeSemantics: false,
            onFocusChange: (focused) => setState(() => _focused = focused),
            onKeyEvent: (_, event) {
              if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
                return KeyEventResult.ignored;
              }
              final current = _value;
              final target = switch (event.logicalKey) {
                LogicalKeyboardKey.arrowRight ||
                LogicalKeyboardKey.arrowUp =>
                  current + widget.step,
                LogicalKeyboardKey.arrowLeft ||
                LogicalKeyboardKey.arrowDown =>
                  current - widget.step,
                LogicalKeyboardKey.home => widget.min,
                LogicalKeyboardKey.end => widget.max,
                _ => null,
              };
              if (target == null) return KeyEventResult.ignored;
              final next = _snap(target);
              if (next != current) {
                // 按键是一次短促的步进，只激起轻微回弹。
                _wake(_fraction(current), _fraction(next), 600, bars);
                _change(next);
              }
              return KeyEventResult.handled;
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) =>
                  move(details.localPosition.dx, dragging: false),
              dragStartBehavior: DragStartBehavior.down,
              onHorizontalDragStart: (details) {
                _lastX = details.localPosition.dx;
                _speed = 0;
                _dragClock
                  ..reset()
                  ..start();
                move(_lastX, dragging: true);
              },
              onHorizontalDragUpdate: (details) =>
                  move(details.localPosition.dx, dragging: true),
              onHorizontalDragEnd: (_) => stop(),
              onHorizontalDragCancel: stop,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: Size(width, _height),
                  painter: _WakeSliderPainter(
                    bars: bars,
                    fraction: _fraction(value),
                    energy: _energy,
                    reducedMotion: reducedMotion,
                    focused: _focused,
                    active: tokens.accent,
                    inactive:
                        Color.lerp(tokens.bgCardSolid, tokens.textMuted, 0.45)!,
                    repaint: _frame,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WakeSliderPainter extends CustomPainter {
  _WakeSliderPainter({
    required this.bars,
    required this.fraction,
    required this.energy,
    required this.reducedMotion,
    required this.focused,
    required this.active,
    required this.inactive,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final int bars;
  final double fraction;
  final List<double> energy;
  final bool reducedMotion;
  final bool focused;
  final Color active;
  final Color inactive;

  @override
  void paint(Canvas canvas, Size size) {
    final lit = (fraction * (bars - 1)).round();
    const barWidth = _WakeSliderState._barWidth;
    final width = math.min(barWidth, size.width / bars);
    final paint = Paint();
    for (var i = 0; i < bars; i++) {
      final height = 20 * (1 + (reducedMotion ? 0.0 : energy[i]) * 1.6);
      final x = width / 2 + i * (size.width - width) / (bars - 1);
      paint.color = (fraction > 0 && i <= lit) ? active : inactive;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(x, size.height / 2), width: width, height: height),
          Radius.circular(width / 2),
        ),
        paint,
      );
    }

    if (focused) {
      canvas.drawRRect(
        RRect.fromRectAndRadius((Offset.zero & size).deflate(1),
            const Radius.circular(AppRadii.wheelHighlight)),
        paint
          ..color = active
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_WakeSliderPainter oldDelegate) =>
      bars != oldDelegate.bars ||
      fraction != oldDelegate.fraction ||
      reducedMotion != oldDelegate.reducedMotion ||
      focused != oldDelegate.focused ||
      active != oldDelegate.active ||
      inactive != oldDelegate.inactive;
}
