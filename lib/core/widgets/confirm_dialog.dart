import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import 'ios_glass_view.dart';

/// 应用内共用的二次确认弹窗。iOS 液态玻璃可用时交给 UIKit，其他平台使用
/// [CupertinoAlertDialog]。取消和点击蒙层都返回 `false`。
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = '取消',
  bool destructive = false,
}) async {
  final tokens = AppTokens.of(context);
  // 跟随应用主题、而不是 `MediaQuery.platformBrightness`：用户把外观设成「深色」时
  // 系统亮度可能仍是浅色，照抄会让弹窗底色与整个应用相反。
  final brightness = Theme.of(context).brightness;

  if (IosGlassScope.of(context)) {
    final confirmed = await tryShowIosGlassConfirmation({
      'title': title,
      'message': message,
      'confirmLabel': confirmLabel,
      'cancelLabel': cancelLabel,
      'destructive': destructive,
      'dark': brightness == Brightness.dark,
      'tint': tokens.accent.toARGB32(),
    });
    if (!context.mounted) return false;
    if (confirmed != null) return confirmed;
  }

  final confirmed = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭',
    // 蒙层色继续取令牌，与 `AppSheet` 同源。
    barrierColor: tokens.overlayScrim,
    builder: (context) => CupertinoTheme(
      data: CupertinoThemeData(
        brightness: brightness,
        primaryColor: tokens.accent,
      ),
      child: CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        // 顺序即左右次序：取消在左、确认在右，与它取代的两处弹窗一致，
        // 避免肌肉记忆错位。两个动作时系统会排成并排一行。
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            textStyle: TextStyle(color: tokens.accent),
            child: Text(cancelLabel),
          ),
          CupertinoDialogAction(
            isDefaultAction: !destructive,
            isDestructiveAction: destructive,
            onPressed: () => Navigator.of(context).pop(true),
            textStyle: TextStyle(
              color: destructive ? tokens.danger : tokens.accent,
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );

  return confirmed == true;
}
