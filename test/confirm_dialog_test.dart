import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/theme/app_tokens.dart';
import 'package:night_sleep/core/widgets/confirm_dialog.dart';
import 'package:night_sleep/core/widgets/ios_glass_view.dart';

void main() {
  const message = '这一晚的睡眠记录、睡眠阶段与声音事件都会被永久删除，此操作无法撤销。';

  /// 弹窗的宿主页面：一个普通页面上的按钮，点它打开确认弹窗。
  Future<void> pumpHost(
    WidgetTester tester, {
    required ValueChanged<bool> onResult,
    bool destructive = true,
    bool useIosGlass = false,
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light(),
        builder: (context, child) =>
            IosGlassScope(enabled: useIosGlass, child: child!),
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  final confirmed = await showConfirmDialog(
                    context,
                    title: '删除这条记录？',
                    message: message,
                    confirmLabel: '删除',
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
    );
  }

  Future<void> openDialog(
    WidgetTester tester, {
    required ValueChanged<bool> onResult,
    bool destructive = true,
    bool useIosGlass = false,
    ThemeData? theme,
  }) async {
    await pumpHost(
      tester,
      onResult: onResult,
      destructive: destructive,
      useIosGlass: useIosGlass,
      theme: theme,
    );
    await tester.tap(find.text('触发'));
    await tester.pumpAndSettle();
  }

  /// 动作按钮渲染出来的文字色。样式经 `DefaultTextStyle` 落地，读的就是屏幕上那一层。
  Color? actionColor(WidgetTester tester, String label) =>
      DefaultTextStyle.of(tester.element(find.text(label))).style.color;

  testWidgets('Flutter 备用弹窗显示完整文案', (tester) async {
    await openDialog(tester, onResult: (_) {});

    expect(
      find.byType(CupertinoAlertDialog),
      findsOneWidget,
      reason: '备用弹窗应使用 CupertinoAlertDialog',
    );

    expect(find.text('删除这条记录？'), findsOneWidget, reason: '标题');
    expect(find.text(message), findsOneWidget, reason: '正文');
    expect(find.text('取消'), findsOneWidget);
    expect(find.text('删除'), findsOneWidget);
  });

  testWidgets('取消返回 false', (tester) async {
    var result = true;
    await openDialog(tester, onResult: (value) => result = value);

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    expect(find.text('删除这条记录？'), findsNothing, reason: '点取消后弹窗应关闭');
    expect(result, false, reason: '取消必须返回 false，否则调用方会误删');
  });

  testWidgets('点确认返回 true', (tester) async {
    var result = false;
    await openDialog(tester, onResult: (value) => result = value);

    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();

    expect(find.text('删除这条记录？'), findsNothing);
    expect(result, true);
  });

  testWidgets('点蒙层关闭同样返回 false', (tester) async {
    var result = true;
    await openDialog(tester, onResult: (value) => result = value);

    // 弹窗定宽 270 且居中，左上角一定落在蒙层上。
    await tester.tapAt(const Offset(20, 40));
    await tester.pumpAndSettle();

    expect(find.text('删除这条记录？'), findsNothing);
    expect(result, false, reason: '点蒙层关闭不能返回 null，语义上必须等同取消');
  });

  testWidgets('取消在左、确认在右', (tester) async {
    await openDialog(tester, onResult: (_) {});

    final cancel = tester.getCenter(find.text('取消')).dx;
    final confirm = tester.getCenter(find.text('删除')).dx;

    expect(cancel, lessThan(confirm), reason: '按钮次序与原先两处弹窗相反了');
  });

  testWidgets('破坏性操作取 danger，普通操作取 accent', (tester) async {
    await openDialog(tester, onResult: (_) {}, destructive: true);
    expect(
      actionColor(tester, '删除'),
      AppTokens.light.danger,
      reason: '破坏性操作的确认按钮应盖回 tokens.danger（系统默认是 systemRed）',
    );
    expect(actionColor(tester, '取消'), AppTokens.light.accent);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    await openDialog(tester, onResult: (_) {}, destructive: false);
    expect(
      actionColor(tester, '删除'),
      AppTokens.light.accent,
      reason: '非破坏性操作的确认按钮应取 tokens.accent',
    );
  });

  testWidgets('原生弹窗收到主题和按钮参数，透传确认与取消结果', (tester) async {
    const channel = MethodChannel('night_sleep/ios_glass');
    final messenger = tester.binding.defaultBinaryMessenger;
    final results = <bool>[];
    for (final confirmed in [true, false]) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'confirm');
        expect(call.arguments, {
          'title': '删除这条记录？',
          'message': message,
          'confirmLabel': '删除',
          'cancelLabel': '取消',
          'destructive': true,
          'dark': true,
          'tint': AppTokens.dark.accent.toARGB32(),
        });
        return confirmed;
      });
      await openDialog(
        tester,
        onResult: results.add,
        useIosGlass: true,
        theme: AppTheme.dark(),
      );
      expect(find.byType(CupertinoAlertDialog), findsNothing);
    }
    expect(results, [true, false]);
  });

  testWidgets('原生宿主未能呈现时使用 Flutter 备用弹窗', (tester) async {
    const channel = MethodChannel('night_sleep/ios_glass');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => null,
    );
    await openDialog(tester, onResult: (_) {}, useIosGlass: true);
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
  });

  testWidgets('深色主题下弹窗亮度跟随应用，而不是系统', (tester) async {
    await openDialog(tester, onResult: (_) {}, theme: AppTheme.dark());

    final theme = CupertinoTheme.of(
      tester.element(find.byType(CupertinoAlertDialog)),
    );
    expect(
      theme.brightness,
      Brightness.dark,
      reason: '亮度没跟上的话，系统弹窗在深色应用里会是浅底',
    );
    expect(theme.primaryColor, AppTokens.dark.accent,
        reason: 'primaryColor 应取暗色令牌');
  });
}
