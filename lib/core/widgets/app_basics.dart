import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_button.dart';
import 'glass_surface.dart';

export 'app_button.dart';

/// 新版分区标题。
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.label, {super.key, this.padding});

  final String label;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Padding(
      padding: padding ?? const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: tokens.textPrimary,
        ),
      ),
    );
  }
}

/// 页面标题与可选的辅助说明。
class PageHeading extends StatelessWidget {
  const PageHeading({super.key, this.eyebrow, required this.title});

  final String? eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              eyebrow!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.96,
                color: tokens.textMuted,
              ),
            ),
          ),
        Text(
          title,
          style: TextStyle(
            fontSize: 29,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
            height: 1.2,
            color: tokens.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// `empty-state` — a glass card with an accent orb, title, body and optional
/// call to action. Used by Home and Statistics when nothing is recorded yet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final Widget icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return GlassSurface(
      borderRadius: BorderRadius.circular(AppRadii.card),
      padding: const EdgeInsets.fromLTRB(24, 44, 24, 44),
      // **`SizedBox(width: double.infinity)` 是必须的。** `GlassSurface` 把子项画在
      // `Stack` 里，而非定位子项拿到的是**宽松**约束——`Column` 于是在那种约束下缩到
      // 最宽子项的宽度（这里就是标题那一行的宽度）并被左锚定，`crossAxisAlignment`
      // 的中心只在那一小段里生效，整块看着就是「贴着左边、没居中」。
      // `GlassSurface.expandWidth` 撑的是**卡**，不是卡里的内容，两者不是一件事。
      // 2026-10-16 使用方在真机上看出「兜底组件没居中」就是这一处；它影响的是
      // 全应用每个空状态（首页 / 统计 / 全部数据页 / 导出预览 / 详情弹层都在用）。
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: 68,
              height: 68,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: tokens.accentSoft,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: icon,
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: tokens.textMuted,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: actionLabel!,
                  onTap: onAction,
                  variant: AppButtonVariant.filled,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small rounded label, e.g. the quality tag on a record card.
class Tag extends StatelessWidget {
  const Tag({
    super.key,
    required this.label,
    this.background,
    this.foreground,
    this.fontSize = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  });

  final String label;
  final Color? background;
  final Color? foreground;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background ?? tokens.bgMuted,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          color: foreground ?? tokens.textMuted,
        ),
      ),
    );
  }
}

/// `--bg-muted` inset block: used for stat tiles, transcripts and notes.
class InsetPanel extends StatelessWidget {
  const InsetPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius,
    this.color,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final Color? color;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? tokens.bgMuted,
        borderRadius: borderRadius ?? BorderRadius.circular(AppRadii.panel),
        border: border,
      ),
      child: child,
    );
  }
}
