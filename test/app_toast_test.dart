import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/app/app_toast.dart';
import 'package:night_sleep/core/theme/app_theme.dart';

void main() {
  Future<ToastController> pumpApp(
    WidgetTester tester, {
    required ThemeData theme,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: 48),
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: ToastOverlay(child: child!),
        ),
        home: Scaffold(
          body: Builder(builder: (context) {
            return TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('操作弹层'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('关闭'),
                    ),
                  ],
                ),
              ),
              child: const Text('打开弹层'),
            );
          }),
        ),
      ),
    ));
    return ProviderScope.containerOf(tester.element(find.byType(ToastOverlay)))
        .read(toastProvider.notifier);
  }

  testWidgets('同一句提示再次触发时重新计时', (tester) async {
    final toast = await pumpApp(tester, theme: AppTheme.light());
    toast.show('操作完成', type: ToastType.success);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    toast.show('操作完成', type: ToastType.success);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('操作完成'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('操作完成'), findsNothing);
  });

  testWidgets('窄屏大字号下显示在弹层上方，提示带有类型语义', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    try {
      final toast = await pumpApp(tester, theme: AppTheme.dark(), textScale: 2);

      await tester.tap(find.text('打开弹层'));
      await tester.pumpAndSettle();
      expect(find.text('操作弹层'), findsOneWidget);

      const message = '没有获得通知权限。可在系统设置中允许「夜深」发送通知。';
      for (final (type, label) in [
        (ToastType.info, '提示'),
        (ToastType.success, '成功'),
        (ToastType.warning, '警告'),
        (ToastType.error, '错误'),
      ]) {
        toast.show(message, type: type);
        await tester.pump();

        final content = find.text(message);
        expect(content, findsOneWidget);
        expect(find.bySemanticsLabel('$label，$message'), findsOneWidget);
        expect(tester.getTopLeft(content).dy, greaterThan(48));
        expect(tester.getSize(content).width, lessThan(320));
        expect(tester.takeException(), isNull);
      }

      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      expect(find.text('操作弹层'), findsNothing);

      await tester.pump(const Duration(seconds: 4));
      expect(find.text(message), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(message), findsNothing);
    } finally {
      semantics.dispose();
    }
  });
}
