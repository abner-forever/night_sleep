import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'app_button.dart';
import 'quiet_surface.dart';

/// 应用内共用的二次确认弹窗：iOS 27 的居中布局，底板改用磨砂背景。
///
/// 标题和正文左对齐，操作是等高的胶囊；有两个操作时通常左右并排，字号放大或
/// 文案排不下时改为上下堆叠，取消在最后。取消和点击蒙层都返回 `false`。
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = '取消',
  bool destructive = false,
}) async {
  final tokens = AppTokens.of(context);
  final theme = Theme.of(context);
  final media = MediaQuery.of(context);
  final textDirection = Directionality.of(context);
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  // 会话页在自己的路由里套了深色主题；确认框挂在根 Navigator 上，必须把调用点
  // 的主题、文字方向和媒体查询一起带过去，不能退回根 MaterialApp 的浅色主题。
  final themes = InheritedTheme.capture(from: context, to: navigator.context);

  final confirmed = await navigator.push<bool>(
    _ConfirmDialogRoute<bool>(
      barrierDismissible: true,
      barrierLabel: '关闭',
      barrierColor: tokens.dialogScrim,
      reduceMotion: reduceMotion,
      pageBuilder: (routeContext, animation, secondaryAnimation) => themes.wrap(
        Directionality(
          textDirection: textDirection,
          child: Theme(
            data: theme,
            child: MediaQuery(
              data: media,
              child: _FrostedConfirmDialog(
                title: title,
                message: message,
                confirmLabel: confirmLabel,
                cancelLabel: cancelLabel,
                destructive: destructive,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  return confirmed == true;
}

class _ConfirmDialogRoute<T> extends RawDialogRoute<T> {
  _ConfirmDialogRoute({
    required super.pageBuilder,
    required super.barrierDismissible,
    required super.barrierColor,
    required super.barrierLabel,
    required bool reduceMotion,
  })  : _reduceMotion = reduceMotion,
        super(
          transitionDuration:
              reduceMotion ? Duration.zero : AppDurations.alertIn,
          transitionBuilder: reduceMotion
              ? null
              : (context, animation, secondaryAnimation, child) =>
                  _AlertTransition(animation: animation, child: child),
        );

  final bool _reduceMotion;

  @override
  Duration get reverseTransitionDuration =>
      _reduceMotion ? Duration.zero : AppDurations.alertOut;
}

/// 进场整块从 1.2 收到 1 并淡入；退场只淡出，不再缩小。
class _AlertTransition extends StatefulWidget {
  const _AlertTransition({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  State<_AlertTransition> createState() => _AlertTransitionState();
}

class _AlertTransitionState extends State<_AlertTransition> {
  late final CurvedAnimation _entered = CurvedAnimation(
    parent: widget.animation,
    curve: AppMotion.alertEnterCurve,
    reverseCurve: Curves.easeOut,
  );

  @override
  void dispose() {
    _entered.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.animation,
      child: widget.child,
      builder: (context, child) {
        final visible = widget.animation.status != AnimationStatus.reverse;
        final progress = _entered.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: progress,
          child: Transform.scale(
            scale: visible ? 1.2 - .2 * progress : 1,
            child: child,
          ),
        );
      },
    );
  }
}

class _FrostedConfirmDialog extends StatelessWidget {
  const _FrostedConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.destructive,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final titleStyle = TextStyle(
      fontSize: 17,
      height: 22 / 17,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      color: tokens.textPrimary,
    );
    final messageStyle = TextStyle(
      fontSize: 15,
      height: 20 / 15,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: tokens.textSecondary,
    );

    final panel = QuietSurface(
      key: const ValueKey('confirm-dialog-surface'),
      expandWidth: false,
      borderRadius: BorderRadius.circular(AppRadii.alert),
      tint: highContrast ? tokens.bgCardSolid : tokens.dialogFill,
      borderColor: highContrast ? tokens.textMuted : tokens.border,
      borderWidth: highContrast ? 1 : .5,
      blur: highContrast ? 0 : NativeLayout.alertBlur,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(30, 22, 30, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: titleStyle),
                const SizedBox(height: 7.33),
                Text(message, style: messageStyle),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20.33, 16, 16),
            child: _AlertActions(
              confirmLabel: confirmLabel,
              cancelLabel: cancelLabel,
              destructive: destructive,
              onConfirm: () => Navigator.of(context).pop(true),
              onCancel: () => Navigator.of(context).pop(false),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      namesRoute: true,
      label: title,
      container: true,
      child: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: SizedBox(
              width: math.min(NativeLayout.alertWidth, constraints.maxWidth),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: panel,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertActions extends StatelessWidget {
  const _AlertActions({
    required this.confirmLabel,
    required this.cancelLabel,
    required this.destructive,
    required this.onConfirm,
    required this.onCancel,
  });

  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  static const double _gap = 8;
  static const double _horizontalPadding = 12;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final preferred = !destructive;
    final confirmStyle = _actionStyle(
      color: preferred ? brandActionInk : tokens.danger,
      weight: preferred ? FontWeight.w600 : FontWeight.w500,
    );
    final cancelStyle = _actionStyle(
      color: tokens.accentText,
      weight: FontWeight.w500,
    );
    final confirmFill =
        preferred ? tokens.primaryActionFill : tokens.dialogActionFill;
    final cancelFill = tokens.dialogActionFill;
    final pressTint = tokens.textPrimary.withValues(alpha: .06);

    final confirm = _DialogAction(
      key: const ValueKey('confirm-dialog-confirm'),
      label: confirmLabel,
      style: confirmStyle,
      background: confirmFill,
      pressedBackground: preferred
          ? tokens.primaryActionPressed
          : Color.alphaBlend(pressTint, confirmFill),
      onTap: onConfirm,
    );
    final cancel = _DialogAction(
      key: const ValueKey('confirm-dialog-cancel'),
      label: cancelLabel,
      style: cancelStyle,
      background: cancelFill,
      pressedBackground: Color.alphaBlend(pressTint, cancelFill),
      onTap: onCancel,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - _gap) / 2;
        final fitsSideBySide = _fits(context, cancelLabel, cancelStyle, half) &&
            _fits(context, confirmLabel, confirmStyle, half);
        if (fitsSideBySide) {
          return Row(
            children: [
              Expanded(child: cancel),
              const SizedBox(width: _gap),
              Expanded(child: confirm),
            ],
          );
        }
        // 堆叠时主操作在上、取消垫底，和 iOS 的按钮次序一致。
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            confirm,
            const SizedBox(height: _gap),
            cancel,
          ],
        );
      },
    );
  }

  TextStyle _actionStyle({required Color color, required FontWeight weight}) =>
      TextStyle(
        fontSize: 17,
        height: 22 / 17,
        fontWeight: weight,
        letterSpacing: 0,
        color: color,
      );

  bool _fits(
    BuildContext context,
    String label,
    TextStyle style,
    double width,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final labelWidth = painter.width;
    painter.dispose();
    return labelWidth <= width - _horizontalPadding * 2;
  }
}

class _DialogAction extends StatelessWidget {
  const _DialogAction({
    super.key,
    required this.label,
    required this.style,
    required this.background,
    required this.pressedBackground,
    required this.onTap,
  });

  final String label;
  final TextStyle style;
  final Color background;
  final Color pressedBackground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget surface(double press, Widget child) => DecoratedBox(
          decoration: BoxDecoration(
            color: Color.lerp(background, pressedBackground, press),
            borderRadius: appButtonRadius,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: NativeLayout.alertButton,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Center(child: child),
            ),
          ),
        );

    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      feedbackRadius: appButtonRadius,
      feedbackColor: style.color,
      pressBuilder: surface,
      child: ExcludeSemantics(
        child: Text(label, textAlign: TextAlign.center, style: style),
      ),
    );
  }
}
