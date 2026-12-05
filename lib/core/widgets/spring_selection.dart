import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// 等宽分段共用的选中片，按当前速度改变宽高。
class SpringSelection extends StatefulWidget {
  const SpringSelection({
    super.key,
    required this.index,
    required this.count,
    required this.child,
  });

  final int index;
  final int count;
  final Widget child;

  @override
  State<SpringSelection> createState() => _SpringSelectionState();
}

class _SpringSelectionState extends State<SpringSelection>
    with SingleTickerProviderStateMixin {
  // DesignBookmark 的分段控件以这组系数推进位置。
  static const _spring =
      SpringDescription(mass: 1, stiffness: 300, damping: 20);
  late final _position = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );

  @override
  void didUpdateWidget(covariant SpringSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index && oldWidget.count == widget.count) {
      return;
    }
    final destination = widget.index.toDouble();
    if (MediaQuery.disableAnimationsOf(context) ||
        oldWidget.count != widget.count) {
      _position.value = destination;
      return;
    }
    _position.animateWith(SpringSimulation(
      _spring,
      _position.value,
      destination,
      _position.velocity,
      snapToEnd: true,
    ));
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / widget.count;
          return AnimatedBuilder(
            animation: _position,
            child: widget.child,
            builder: (context, child) {
              final index =
                  reduceMotion ? widget.index.toDouble() : _position.value;
              final stretch = reduceMotion
                  ? 0.0
                  : math.min(_position.velocity.abs() * slotWidth / 1400, 0.22);
              final width =
                  math.min(slotWidth * (1 + stretch), constraints.maxWidth);
              final start = (index * slotWidth - (width - slotWidth) / 2)
                  .clamp(0.0, constraints.maxWidth - width);
              return Stack(
                children: [
                  PositionedDirectional(
                    start: start,
                    width: width,
                    top: 0,
                    bottom: 0,
                    child: Transform.scale(
                      scaleY: 1 - stretch * 0.5,
                      child: child,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
