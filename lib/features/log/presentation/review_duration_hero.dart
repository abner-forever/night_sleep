import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hero_surface.dart';

/// 手动补录页的时长概览。
class ReviewDurationHero extends StatelessWidget {
  const ReviewDurationHero({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return HeroSurface(
      borderRadius: BorderRadius.circular(AppRadii.card),
      borderColor: tokens.cardEdge,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [tokens.bgCard, tokens.bgRaised],
      ),
      shadow: tokens.quietShadow,
      padding: padding,
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: child,
    );
  }
}
