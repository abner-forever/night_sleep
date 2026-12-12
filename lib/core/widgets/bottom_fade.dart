import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// 胶囊内部由 UIKit 或 QuietSurface 提供模糊，底部仅淡出滚入手势区的内容。
class BottomFade extends StatelessWidget {
  const BottomFade({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final base = AppTokens.of(context).bgBase;
    return IgnorePointer(
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                base.withValues(alpha: 0),
                base.withValues(alpha: .28),
                base.withValues(alpha: .48),
                base,
              ],
              stops: const [0, .38, .70, 1],
            ),
          ),
        ),
      ),
    );
  }
}
