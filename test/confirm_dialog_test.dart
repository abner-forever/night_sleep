import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/theme/app_tokens.dart';
import 'package:night_sleep/core/widgets/app_button.dart';
import 'package:night_sleep/core/widgets/confirm_dialog.dart';
import 'package:night_sleep/core/widgets/liquid_glass.dart';
import 'package:night_sleep/core/widgets/quiet_surface.dart';

const _surfaceKey = ValueKey('confirm-dialog-surface');
const _confirmKey = ValueKey('confirm-dialog-confirm');
const _cancelKey = ValueKey('confirm-dialog-cancel');

void main() {
  const title = '删除这条记录？';
  const message = '这一晚的睡眠记录、睡眠阶段与声音事件都会被永久删除，此操作无法撤销。';

  /// 弹窗的宿主页面：一个普通页面上的按钮，点它打开确认弹窗。
  Future<void> pumpHost(
    WidgetTester tester, {
    required ValueChanged<bool> onResult,
    bool destructive = true,
    ThemeData? theme,
    ThemeData? localTheme,
    String dialogTitle = title,
    String dialogMessage = message,
    String confirmLabel = '删除',
    String cancelLabel = '取消',
    Size surfaceSize = const Size(390, 844),
    double textScale = 1,
    bool highContrast = false,
    bool disableAnimations = false,
  }) async {
    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final appTheme = theme ?? AppTheme.light();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: TextScaler.linear(textScale),
              highContrast: highContrast,
              disableAnimations: disableAnimations,
            ),
            child: child!,
          );
        },
        home: Scaffold(
          body: Theme(
            data: localTheme ?? appTheme,
            child: Center(
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    final confirmed = await showConfirmDialog(
                      context,
                      title: dialogTitle,
                      message: dialogMessage,
                      confirmLabel: confirmLabel,
                      cancelLabel: cancelLabel,
                      destructive: destructive,
                    );
                    onResult(confirmed);
                  },
                  child: const Text('触发'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openDialog(
    WidgetTester tester, {
    required ValueChanged<bool> onResult,
    bool destructive = true,
    ThemeData? theme,
    ThemeData? localTheme,
    String dialogTitle = title,
    String dialogMessage = message,
    String confirmLabel = '删除',
    String cancelLabel = '取消',
    Size surfaceSize = const Size(390, 844),
    double textScale = 1,
    bool highContrast = false,
    bool disableAnimations = false,
  }) async {
    await pumpHost(
      tester,
      onResult: onResult,
      destructive: destructive,
      theme: theme,
      localTheme: localTheme,
      dialogTitle: dialogTitle,
      dialogMessage: dialogMessage,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      surfaceSize: surfaceSize,
      textScale: textScale,
      highContrast: highContrast,
      disableAnimations: disableAnimations,
    );
    await tester.tap(find.text('触发'));
    await tester.pumpAndSettle();
  }

  /// 动作按钮渲染出来的文字色。样式经 `DefaultTextStyle` 落地，读的就是屏幕上那一层。
  Color? actionColor(WidgetTester tester, Key key) => tester
      .widget<Text>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byType(Text),
        ),
      )
      .style
      ?.color;

  Color? actionFill(WidgetTester tester, Key key) {
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(of: find.byKey(key), matching: find.byType(DecoratedBox))
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.borderRadius, appButtonRadius);
    return decoration.color;
  }

  testWidgets('确认弹窗是 320 宽、34 圆角的 iOS 27 磨砂面板', (tester) async {
    await openDialog(tester, onResult: (_) {});

    final surfaceFinder = find.byKey(_surfaceKey);
    expect(surfaceFinder, findsOneWidget);
    final surface = tester.widget<QuietSurface>(surfaceFinder);
    expect(surface.blur, NativeLayout.alertBlur);
    expect(surface.blur, greaterThan(0), reason: '底板必须真的模糊背后的内容');
    expect(surface.tint, AppTokens.light.dialogFill);
    expect(surface.borderRadius, BorderRadius.circular(AppRadii.alert));
    expect(surface.borderColor, AppTokens.light.border);
    expect(
      find.byType(LiquidGlass),
      findsNothing,
      reason: '确认弹窗走磨砂背景，不再叠液态玻璃的高光与折射层',
    );
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(
      tester.widget<BackdropFilter>(find.byType(BackdropFilter)).enabled,
      isTrue,
    );

    final rect = tester.getRect(surfaceFinder);
    expect(rect.width, NativeLayout.alertWidth);
    expect(rect.height, greaterThan(0));
    expect(rect.center.dx, closeTo(390 / 2, .01));
    expect(rect.center.dy, closeTo(844 / 2, .01));

    final titleFinder = find.text(title);
    final messageFinder = find.text(message);
    expect(titleFinder, findsOneWidget);
    expect(messageFinder, findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
    expect(find.text('删除'), findsOneWidget);

    final titleWidget = tester.widget<Text>(titleFinder);
    expect(titleWidget.style?.fontSize, 17);
    expect(titleWidget.style?.fontWeight, FontWeight.w600);
    expect(titleWidget.style?.color, AppTokens.light.textPrimary);
    final messageWidget = tester.widget<Text>(messageFinder);
    expect(messageWidget.style?.fontSize, 15);
    expect(messageWidget.style?.fontWeight, FontWeight.w400);
    expect(messageWidget.style?.color, AppTokens.light.textSecondary);

    final titleRect = tester.getRect(titleFinder);
    final messageRect = tester.getRect(messageFinder);
    expect(titleRect.left - rect.left, closeTo(30, .01));
    expect(messageRect.left - rect.left, closeTo(30, .01));
    expect(titleRect.top - rect.top, closeTo(22, .01));
    expect(messageRect.top - titleRect.bottom, closeTo(7.33, .01));
  });

  testWidgets('两个操作是 48 高胶囊：取消在左、确认在右、底部留 16', (tester) async {
    await openDialog(tester, onResult: (_) {});

    final surfaceRect = tester.getRect(find.byKey(_surfaceKey));
    final cancelRect = tester.getRect(find.byKey(_cancelKey));
    final confirmRect = tester.getRect(find.byKey(_confirmKey));

    expect(cancelRect.width, closeTo(140, .01));
    expect(confirmRect.width, closeTo(140, .01));
    expect(cancelRect.height, NativeLayout.alertButton);
    expect(confirmRect.height, NativeLayout.alertButton);
    expect(cancelRect.center.dy, closeTo(confirmRect.center.dy, .01));
    expect(cancelRect.left - surfaceRect.left, closeTo(16, .01));
    expect(surfaceRect.right - confirmRect.right, closeTo(16, .01));
    expect(confirmRect.left - cancelRect.right, closeTo(8, .01));
    expect(surfaceRect.bottom - cancelRect.bottom, closeTo(16, .01));
    expect(confirmRect.top - surfaceRect.top, greaterThan(0));
  });

  testWidgets('取消返回 false', (tester) async {
    var result = true;
    await openDialog(tester, onResult: (value) => result = value);

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    expect(find.byKey(_surfaceKey), findsNothing, reason: '点取消后弹窗应关闭');
    expect(result, false, reason: '取消必须返回 false，否则调用方会误删');
  });

  testWidgets('点确认返回 true', (tester) async {
    var result = false;
    await openDialog(tester, onResult: (value) => result = value);

    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();

    expect(find.byKey(_surfaceKey), findsNothing);
    expect(result, true);
  });

  testWidgets('点蒙层关闭同样返回 false', (tester) async {
    var result = true;
    await openDialog(tester, onResult: (value) => result = value);

    // 弹窗定宽 320 且居中，左上角一定落在蒙层上。
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byKey(_surfaceKey), findsNothing);
    expect(result, false, reason: '点蒙层关闭不能返回 null，语义上必须等同取消');
  });

  testWidgets('破坏性确认保留红色文字与中性胶囊，普通确认才是主操作实心胶囊', (tester) async {
    await openDialog(tester, onResult: (_) {}, destructive: true);
    expect(
      actionColor(tester, _confirmKey),
      AppTokens.light.danger,
      reason: '破坏性操作的确认文字应取 danger',
    );
    expect(actionFill(tester, _confirmKey), AppTokens.light.dialogActionFill);
    expect(actionFill(tester, _cancelKey), AppTokens.light.dialogActionFill);
    expect(
      actionColor(tester, _cancelKey),
      AppTokens.light.accentText,
      reason: '浅色磨砂底上的取消文字用可读的强调色',
    );
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    await openDialog(tester, onResult: (_) {}, destructive: false);
    expect(actionColor(tester, _confirmKey), brandActionInk);
    expect(actionFill(tester, _confirmKey), AppTokens.light.primaryActionFill);
    expect(actionColor(tester, _cancelKey), AppTokens.light.accentText);
  });

  testWidgets('放大字号后两个胶囊改为上下堆叠，确认在上、取消垫底且不溢出', (tester) async {
    await openDialog(
      tester,
      onResult: (_) {},
      destructive: false,
      dialogTitle: '结束睡眠？',
      dialogMessage: '结束后将停止本次计时，接着可以评估睡眠质量。',
      confirmLabel: '结束睡眠',
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    final surfaceRect = tester.getRect(find.byKey(_surfaceKey));
    final confirmRect = tester.getRect(find.byKey(_confirmKey));
    final cancelRect = tester.getRect(find.byKey(_cancelKey));

    expect(confirmRect.top, lessThan(cancelRect.top));
    expect(confirmRect.left, closeTo(cancelRect.left, .01));
    expect(confirmRect.width, closeTo(cancelRect.width, .01));
    expect(confirmRect.width, closeTo(surfaceRect.width - 32, .01));
    expect(cancelRect.top - confirmRect.bottom, closeTo(8, .01));
    expect(surfaceRect.bottom - cancelRect.bottom, closeTo(16, .01));
    expect(cancelRect.height, greaterThanOrEqualTo(NativeLayout.alertButton));
    expect(
        cancelRect.top, greaterThan(tester.getRect(find.text('结束睡眠？')).bottom));
  });

  testWidgets('深色主题跟随调用点，包括会话页自己的局部深色主题', (tester) async {
    await openDialog(
      tester,
      onResult: (_) {},
      theme: AppTheme.light(),
      localTheme: AppTheme.dark(),
      destructive: true,
    );

    final surface = tester.widget<QuietSurface>(find.byKey(_surfaceKey));
    expect(
      surface.tint,
      AppTokens.dark.dialogFill,
      reason: '根主题是浅色时会话页仍必须拿到自己的深色磨砂底',
    );
    final titleWidget = tester.widget<Text>(find.text(title));
    expect(titleWidget.style?.color, AppTokens.dark.textPrimary);
    final messageWidget = tester.widget<Text>(find.text(message));
    expect(messageWidget.style?.color, AppTokens.dark.textSecondary);
    expect(actionColor(tester, _confirmKey), AppTokens.dark.danger);
    expect(actionFill(tester, _confirmKey), AppTokens.dark.dialogActionFill);
    expect(actionFill(tester, _cancelKey), AppTokens.dark.dialogActionFill);
    expect(actionColor(tester, _cancelKey), AppTokens.dark.accentText);
  });

  testWidgets('高对比度关闭模糊，换成实底和更清楚的描边', (tester) async {
    await openDialog(tester, onResult: (_) {}, highContrast: true);

    final surface = tester.widget<QuietSurface>(find.byKey(_surfaceKey));
    expect(surface.blur, 0);
    expect(surface.tint, AppTokens.light.bgCardSolid);
    expect(surface.borderColor, AppTokens.light.textMuted);
    expect(surface.borderWidth, 1);
    expect(
      tester.widget<BackdropFilter>(find.byType(BackdropFilter)).enabled,
      isFalse,
    );
  });

  testWidgets('减弱动态效果时进场退场立即完成', (tester) async {
    await pumpHost(
      tester,
      onResult: (_) {},
      disableAnimations: true,
    );
    await tester.tap(find.text('触发'));
    await tester.pump();

    final fade = find.ancestor(
      of: find.byKey(_surfaceKey),
      matching: find.byType(FadeTransition),
    );
    expect(find.byKey(_surfaceKey), findsOneWidget);
    expect(tester.widget<FadeTransition>(fade.first).opacity.value, 1);

    await tester.tap(find.text('取消'));
    await tester.pump();
    expect(find.byKey(_surfaceKey), findsNothing);
  });

  testWidgets('iOS 不再走原生液态玻璃确认，统一使用同一个磨砂弹窗', (tester) async {
    const channel = MethodChannel('night_sleep/ios_glass');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    bool? result;
    await openDialog(tester, onResult: (value) => result = value);
    expect(calls, isEmpty, reason: '确认框不应再请求 UIKit 的液态玻璃 UIAlertController');
    expect(find.byKey(_surfaceKey), findsOneWidget);
    expect(find.byType(CupertinoAlertDialog), findsNothing);

    await tester.tap(find.byKey(_confirmKey));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('手机、窄屏与宽屏的深浅主题都不溢出且保持 iOS 27 尺寸', (tester) async {
    for (final size in const [
      Size(320, 568),
      Size(390, 844),
      Size(1024, 768)
    ]) {
      for (final light in [true, false]) {
        final tokens = light ? AppTokens.light : AppTokens.dark;
        await openDialog(
          tester,
          onResult: (_) {},
          theme: light ? AppTheme.light() : AppTheme.dark(),
          surfaceSize: size,
        );

        final rect = tester.getRect(find.byKey(_surfaceKey));
        final expectedWidth =
            size.width < NativeLayout.alertWidth + 32 ? size.width - 32 : 320.0;
        expect(rect.width, closeTo(expectedWidth, .01),
            reason: '$size ${tokens.isDark}');
        expect(rect.left, greaterThanOrEqualTo(16));
        expect(rect.right, lessThanOrEqualTo(size.width - 16));
        expect(rect.top, greaterThanOrEqualTo(16));
        expect(rect.bottom, lessThanOrEqualTo(size.height - 16));
        expect(tester.widget<QuietSurface>(find.byKey(_surfaceKey)).tint,
            tokens.dialogFill);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
      }
    }
  });
}
