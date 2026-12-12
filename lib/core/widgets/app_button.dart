import 'package:material_ui/material_ui.dart';

import '../platform/haptics.dart';
import '../theme/app_tokens.dart';
import 'app_loading_indicator.dart';

const appButtonRadius = BorderRadius.all(Radius.circular(AppRadii.pill));

/// 独立按钮的最小触控区随平台调整。父级更紧的约束仍然优先。
double appButtonTarget(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS ? 44 : 48;

/// 共用的点击反馈，也适用于自带外观的卡片、列表行和导航项。
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.haptic = true,
    this.showFeedbackFill = false,
    this.pressedTint,
    this.pressBuilder,
    this.semanticLabel,
    this.isButton = true,
    this.selected,
    this.focusNode,
    this.feedbackRadius =
        const BorderRadius.all(Radius.circular(AppRadii.panel)),
    this.feedbackColor,
  }) : _listRow = false;

  /// 分组行共用外层裁剪，按压时只改变底色，不缩放行内容。
  const Pressable.listRow({
    super.key,
    required this.child,
    required this.onTap,
    this.haptic = true,
    this.semanticLabel,
  })  : _listRow = true,
        showFeedbackFill = true,
        pressedTint = null,
        pressBuilder = null,
        isButton = true,
        selected = null,
        focusNode = null,
        feedbackRadius = BorderRadius.zero,
        feedbackColor = null;

  final Widget child;
  final VoidCallback? onTap;
  final bool _listRow;
  final bool haptic;
  final bool showFeedbackFill;
  final Color? pressedTint;

  /// 实色按钮只过渡底色，避免整层透明让文字和图标一起泛灰。
  final Widget Function(double press, Widget child)? pressBuilder;
  final String? semanticLabel;
  final bool isButton;
  final bool? selected;
  final FocusNode? focusNode;
  final BorderRadius feedbackRadius;
  final Color? feedbackColor;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  late final _pressAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _hovered = false;
  bool _focused = false;

  @override
  void didUpdateWidget(covariant Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onTap != null && widget.onTap == null) {
      _pressAnimation.reset();
    }
  }

  @override
  void dispose() {
    _pressAnimation.dispose();
    super.dispose();
  }

  void _activateWithFeedback() {
    if (widget.onTap == null) return;
    _pressAnimation.reverse(from: 1);
    _activate();
  }

  void _activate() {
    final onTap = widget.onTap;
    if (onTap == null) return;
    if (widget.haptic) AppHaptics.tap();
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final focused = enabled && _focused;
    final tokens = AppTokens.of(context);
    final feedback = widget.feedbackColor ?? tokens.textPrimary;
    final hovered = enabled && _hovered;
    final pressOpacity = widget._listRow ? .075 : .09;
    final tint = widget.pressedTint;
    final highContrast = MediaQuery.highContrastOf(context);

    return Semantics(
      label: widget.semanticLabel,
      button: widget.isButton ? true : null,
      enabled: widget.isButton ? enabled : null,
      selected: widget.selected,
      onTap: enabled ? _activateWithFeedback : null,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => _activateWithFeedback()),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
              onInvoke: (_) => _activateWithFeedback()),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: enabled ? (_) => _pressAnimation.value = 1 : null,
          onTapCancel: enabled ? _pressAnimation.reset : null,
          // 即使很快点完，松手后仍保留一个可见的淡出。
          onTapUp: enabled ? (_) => _pressAnimation.reverse() : null,
          onTap: enabled ? _activate : null,
          child: AnimatedBuilder(
            animation: _pressAnimation,
            child: widget._listRow ||
                    tint != null ||
                    widget.pressBuilder != null
                ? widget.child
                : FadeTransition(
                    opacity: _pressAnimation.drive(Tween(begin: 1.0, end: .84)),
                    child: widget.child,
                  ),
            builder: (context, child) {
              final press = enabled ? _pressAnimation.value : 0.0;
              final hoverOpacity = hovered ? 0.06 : 0.0;
              return Stack(
                fit: StackFit.passthrough,
                children: [
                  if (widget.pressBuilder != null)
                    widget.pressBuilder!(press, child!)
                  else if (tint != null && (press > 0 || hovered))
                    ColorFiltered(
                      colorFilter: ColorFilter.mode(
                        tint.withValues(
                            alpha: hovered ? .45 + .55 * press : press),
                        BlendMode.srcATop,
                      ),
                      child: child!,
                    )
                  else
                    child!,
                  if (focused ||
                      (widget.showFeedbackFill && (hovered || press > 0)))
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: widget.feedbackRadius,
                            color: widget.showFeedbackFill
                                ? feedback.withValues(
                                    alpha: hoverOpacity +
                                        (pressOpacity - hoverOpacity) * press)
                                : null,
                            border: focused
                                ? Border.all(
                                    color: feedback,
                                    width: highContrast ? 3 : 2)
                                : null,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

enum AppButtonVariant { filled, tonal, outlined, text, destructive }

/// 文字动作按钮。内容可换行，图标、忙碌和选中状态共享同一套触控反馈。
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.variant = AppButtonVariant.text,
    this.leading,
    this.trailing,
    this.loading = false,
    this.selected,
    this.semanticLabel,
    this.minHeight,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.foregroundColor,
    this.backgroundColor,
    this.textStyle,
    this.haptic = true,
  });

  final String label;
  final VoidCallback? onTap;
  final AppButtonVariant variant;
  final Widget? leading;
  final Widget? trailing;
  final bool loading;
  final bool? selected;
  final String? semanticLabel;
  final double? minHeight;
  final EdgeInsetsGeometry padding;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final TextStyle? textStyle;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final target = appButtonTarget(context);
    final enabled = onTap != null && !loading;
    final foreground = !enabled && !loading
        ? tokens.textSecondary
        : foregroundColor ??
            switch (variant) {
              AppButtonVariant.filled => brandActionInk,
              AppButtonVariant.destructive => tokens.danger,
              _ => tokens.textPrimary,
            };
    final background =
        !enabled && !loading && variant == AppButtonVariant.filled
            ? tokens.bgMuted
            : backgroundColor ??
                switch (variant) {
                  AppButtonVariant.filled => tokens.primaryActionFill,
                  AppButtonVariant.tonal ||
                  AppButtonVariant.outlined =>
                    tokens.bgCard,
                  AppButtonVariant.destructive =>
                    tokens.danger.withValues(alpha: 0.10),
                  _ => Colors.transparent,
                };
    final textOnly = variant == AppButtonVariant.text && background.a == 0;
    final leadingIcon = loading
        ? AppLoadingIndicator(
            size: 16, color: foreground, semanticsLabel: '正在处理')
        : leading;

    Widget surface(double press, Widget content) => ExcludeSemantics(
          child: Opacity(
            opacity: enabled || loading ? 1 : 0.55,
            child: Container(
              constraints: BoxConstraints(
                  minWidth: target,
                  minHeight: minHeight ??
                      (variant == AppButtonVariant.filled
                          ? NativeLayout.button
                          : target)),
              padding: padding,
              decoration: BoxDecoration(
                color: press == 0
                    ? background
                    : Color.lerp(
                        background, tokens.primaryActionPressed, press),
                borderRadius: appButtonRadius,
                border: background.a > 0
                    ? Border.all(
                        color: tokens.glassBorder, width: NativeLayout.rim)
                    : null,
              ),
              child: content,
            ),
          ),
        );
    final content = Align(
      widthFactor: 1,
      heightFactor: 1,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 7,
        runSpacing: 4,
        children: [
          if (leadingIcon != null) leadingIcon,
          Text(
            label,
            textAlign: TextAlign.center,
            style: (Theme.of(context).textTheme.labelLarge ?? const TextStyle())
                .copyWith(color: foreground)
                .merge(textStyle),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
    final gold = enabled &&
        variant == AppButtonVariant.filled &&
        backgroundColor == null;
    return Pressable(
      onTap: enabled ? onTap : null,
      haptic: haptic,
      selected: selected,
      semanticLabel: semanticLabel ?? (loading ? '$label，正在处理' : label),
      feedbackRadius: appButtonRadius,
      pressedTint: textOnly
          ? (foreground == tokens.textPrimary
              ? tokens.accentText
              : tokens.textPrimary)
          : null,
      feedbackColor: foreground,
      pressBuilder: gold ? surface : null,
      child: gold ? content : surface(0, content),
    );
  }
}

/// 图标动作使用圆形触控区，并为鼠标和辅助技术提供同一个名称。
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
    this.backgroundColor = Colors.transparent,
    this.borderColor,
    this.feedbackColor,
    this.size,
    this.haptic = true,
  });

  final String label;
  final VoidCallback? onTap;
  final Widget child;
  final Color backgroundColor;
  final Color? borderColor;
  final Color? feedbackColor;
  final double? size;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Pressable(
        onTap: onTap,
        semanticLabel: label,
        feedbackRadius: appButtonRadius,
        feedbackColor: feedbackColor,
        haptic: haptic,
        child: ExcludeSemantics(
          child: Opacity(
            opacity: onTap == null ? 0.55 : 1,
            child: Container(
              width: size ?? appButtonTarget(context),
              height: size ?? appButtonTarget(context),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: appButtonRadius,
                border: borderColor == null
                    ? null
                    : Border.all(color: borderColor!, width: NativeLayout.rim),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// 主操作支持说明文字和可单独聚焦的尾部动作。
class PrimaryAction extends StatelessWidget {
  const PrimaryAction({
    super.key,
    required this.label,
    this.subtitle,
    this.trailing,
    this.onTrailingTap,
    this.trailingSemanticLabel,
    this.onTap,
    this.onBlockedTap,
    this.leading,
    this.semanticLabel,
    this.loading = false,
  });

  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTrailingTap;
  final String? trailingSemanticLabel;
  final Widget? leading;
  final VoidCallback? onTap;

  /// 不可用的操作可用这个回调向用户说明原因。
  final VoidCallback? onBlockedTap;
  final String? semanticLabel;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final enabled = onTap != null && !loading;
    final action = loading ? null : onTap ?? onBlockedTap;
    final split = trailing != null && onTrailingTap != null;
    final leadingIcon = loading
        ? const AppLoadingIndicator(
            size: 18, color: brandActionInk, semanticsLabel: '正在处理')
        : leading;
    final buttonLabel = semanticLabel ??
        (loading
            ? '$label，正在处理'
            : !enabled && action != null
                ? '$label，不可用，激活查看原因'
                : null);

    final centered =
        leadingIcon == null && subtitle == null && trailing == null;
    final content = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(19, 12, split ? 8 : 19, 12),
      child: Row(
        children: [
          if (leadingIcon != null) ...[leadingIcon, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: centered
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: enabled || loading
                        ? brandActionInk
                        : tokens.textSecondary,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!,
                        style: const TextStyle(
                            fontSize: 12, color: brandActionInk)),
                  ),
              ],
            ),
          ),
          if (!split && trailing != null) trailing!,
        ],
      ),
    );

    Widget surface(Widget child, [double press = 0]) => Container(
          constraints: const BoxConstraints(minHeight: NativeLayout.button),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
              color: enabled || loading
                  ? Color.lerp(tokens.primaryActionFill,
                      tokens.primaryActionPressed, press)
                  : tokens.bgMuted,
              border: Border.all(
                  color: tokens.glassBorder, width: NativeLayout.rim),
              borderRadius: appButtonRadius),
          child: child,
        );

    Widget press(Widget child) => Pressable(
          onTap: action,
          haptic: enabled,
          semanticLabel: buttonLabel,
          feedbackRadius: appButtonRadius,
          feedbackColor: brandActionInk,
          pressBuilder: (progress, content) =>
              split ? content : surface(content, progress),
          child: buttonLabel == null ? child : ExcludeSemantics(child: child),
        );

    return Semantics(
      container: true,
      child: Opacity(
        opacity: enabled || loading ? 1 : 0.6,
        child: split
            ? surface(IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: press(content)),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: Center(
                        child: AppIconButton(
                          label: trailingSemanticLabel ?? label,
                          onTap: enabled ? onTrailingTap : null,
                          feedbackColor: brandActionInk,
                          child: trailing!,
                        ),
                      ),
                    ),
                  ],
                ),
              ))
            : press(content),
      ),
    );
  }
}
