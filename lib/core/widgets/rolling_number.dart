import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// 数值换挡时沿纵向滑入。读屏只读当前值。
class RollingNumber extends StatelessWidget {
  const RollingNumber(
    this.value, {
    super.key,
    required this.style,
    this.alignment = Alignment.center,
  });

  final String value;
  final TextStyle style;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      value,
      key: ValueKey(value),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (MediaQuery.disableAnimationsOf(context)) return text;

    return Semantics(
      label: value,
      excludeSemantics: true,
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: AppDurations.control,
          switchInCurve: AppMotion.standardCurve,
          switchOutCurve: Curves.easeIn,
          layoutBuilder: (current, previous) => Stack(
            alignment: alignment,
            children: [
              if (previous.isNotEmpty) previous.last,
              if (current != null) current,
            ],
          ),
          transitionBuilder: _roll,
          child: text,
        ),
      ),
    );
  }

  static Widget _roll(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final direction =
              animation.status == AnimationStatus.reverse ? -1 : 1;
          return FractionalTranslation(
            translation: Offset(0, direction * (1 - animation.value) * 0.48),
            child: child,
          );
        },
      ),
    );
  }
}
