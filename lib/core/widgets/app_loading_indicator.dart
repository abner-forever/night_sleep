import 'package:cupertino_ui/cupertino_ui.dart';
import '../theme/app_tokens.dart';

class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({
    super.key,
    this.semanticsLabel = '正在加载',
    this.size = 24,
    this.color,
  });

  final String semanticsLabel;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppTokens.of(context).textSecondary;
    final radius = size / 2;
    return Semantics(
      label: semanticsLabel,
      child: MediaQuery.disableAnimationsOf(context)
          ? CupertinoActivityIndicator.partiallyRevealed(
              radius: radius, color: tint, progress: 0.7)
          : CupertinoActivityIndicator(radius: radius, color: tint),
    );
  }
}
