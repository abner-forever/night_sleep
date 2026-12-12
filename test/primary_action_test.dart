import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/app/app_toast.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/theme/app_tokens.dart';
import 'package:night_sleep/core/widgets/app_basics.dart';
import 'package:night_sleep/core/widgets/subpage.dart';
import 'package:night_sleep/features/settings/presentation/sleep_import_page.dart';

/// 主按钮保留禁用反馈、回调优先级与触觉行为。
void main() {
  test('主要操作与辅助状态文字保持 4.5:1 对比度', () {
    double contrast(Color light, Color dark) =>
        (light.computeLuminance() + 0.05) / (dark.computeLuminance() + 0.05);

    for (final tokens in [AppTokens.light, AppTokens.dark]) {
      expect(
          contrast(tokens.primaryActionFill, brandActionInk), greaterThan(4.5));
      expect(contrast(tokens.primaryActionPressed, brandActionInk),
          greaterThan(4.5));
      final lightMode = tokens == AppTokens.light;
      final surface = lightMode ? tokens.bgMuted : tokens.bgRaised;
      for (final color in [
        tokens.textMuted,
        tokens.accentText,
        tokens.danger,
        tokens.warn,
        tokens.caution,
        tokens.good,
      ]) {
        expect(
          lightMode ? contrast(surface, color) : contrast(color, surface),
          greaterThan(4.5),
          reason: '$color 对 $surface',
        );
      }
    }
  });

  /// 按钮的宿主。`PrimaryAction` 读设计令牌，所以要有主题；它自己不带 `Scaffold`，
  /// 这里也不需要外壳。
  Widget host(Widget child) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: Center(child: child)),
      );

  for (final tokens in [AppTokens.light, AppTokens.dark]) {
    testWidgets('金色主按钮按住时只加深底色，松开恢复（${tokens.isDark ? "深色" : "浅色"}）',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: tokens.isDark ? AppTheme.dark() : AppTheme.light(),
        home: Scaffold(
            body: Center(
                child: SizedBox(
                    width: 350,
                    child: AppButton(
                      label: '进入睡眠模式',
                      variant: AppButtonVariant.filled,
                      onTap: () {},
                    )))),
      ));
      final label = find.text('进入睡眠模式');
      Color? fill() => (tester
              .widget<Container>(find
                  .ancestor(of: label, matching: find.byType(Container))
                  .first)
              .decoration! as BoxDecoration)
          .color;
      expect(fill(), tokens.primaryActionFill);
      final bounds = tester.getRect(label);
      final gesture = await tester.startGesture(tester.getCenter(label));
      await tester.pump(const Duration(milliseconds: 160));
      expect(fill(), tokens.primaryActionPressed);
      expect(tester.getRect(label), bounds);
      expect(tester.widget<Text>(label).style!.color, brandActionInk);
      expect(
          find.descendant(
              of: find.byType(Pressable),
              matching: find.byType(FadeTransition)),
          findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(fill(), tokens.primaryActionFill);
    });
  }

  /// 顶边那条 1px 镜面高光。颜色就是设计里写死的 `rgba(255,255,255,.25)`。
  ///
  /// 每次现构造 finder 而不是复用同一个对象，免得碰上 finder 的求值缓存。
  Finder litHighlight() => find.descendant(
        of: find.byType(PrimaryAction),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color ==
                  Colors.white.withValues(alpha: 0.25),
        ),
      );

  /// 按钮本体的装饰（渐变 + 圆角 + 可能有的投影）。
  BoxDecoration buttonDecoration(WidgetTester tester) {
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(PrimaryAction),
            matching: find.byType(Container),
          )
          .first,
    );
    return container.decoration! as BoxDecoration;
  }

  /// 按钮的不透明度。禁用态是 0.6，启用态是 1。
  double opacityOf(WidgetTester tester) => tester
      .widget<Opacity>(
        find
            .ancestor(of: find.text('导入'), matching: find.byType(Opacity))
            .first,
      )
      .opacity;

  /// 拦截 `HapticFeedback.vibrate`，把「按下去有没有手感」变成可断言的事实。
  ///
  /// 测试环境没有触觉引擎，`setMockMethodCallHandler` 既拦下调用也记录了次数。
  List<MethodCall> recordHaptics(WidgetTester tester) {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return calls;
  }

  group('共用按钮', () {
    testWidgets('纯文字动作按住时仅变色，取消后恢复', (tester) async {
      await tester.pumpWidget(host(AppButton(label: '查看更多', onTap: () {})));
      final target = find.byType(AppButton);
      final tint =
          find.descendant(of: target, matching: find.byType(ColorFiltered));
      final before = tester.getRect(find.text('查看更多'));
      final decorations =
          find.descendant(of: target, matching: find.byType(DecoratedBox));
      final count = decorations.evaluate().length;
      expect(tint, findsNothing);
      final gesture = await tester.press(target);
      await tester.pump(const Duration(milliseconds: 150));
      expect(tint, findsOneWidget);
      expect(tester.getRect(find.text('查看更多')), before);
      expect(decorations, findsNWidgets(count));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tint, findsNothing);
    });

    testWidgets('窄屏大字号下标签可换行，深浅主题均保持胶囊形', (tester) async {
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        await tester.pumpWidget(MaterialApp(
          theme: theme.copyWith(platform: TargetPlatform.android),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2.5)),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 128,
                    child: AppButton(
                      label: '手动补录某一晚',
                      onTap: () {},
                      variant: AppButtonVariant.filled,
                      leading: const Icon(Icons.add, size: 18),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ));
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(AppButton)).height, greaterThan(48));
        final surface = tester.widget<Container>(find
            .descendant(
              of: find.byType(AppButton),
              matching: find.byType(Container),
            )
            .first);
        expect((surface.decoration! as BoxDecoration).borderRadius,
            appButtonRadius);
      }
    });

    testWidgets('键盘分别激活主按钮和尾部动作', (tester) async {
      var primary = 0;
      var trailing = 0;
      await tester.pumpWidget(host(PrimaryAction(
        label: '读取备份',
        onTap: () => primary++,
        trailing: const Icon(Icons.folder),
        onTrailingTap: () => trailing++,
        trailingSemanticLabel: '选择文件',
      )));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(primary, 1);
      expect(trailing, 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(primary, 1);
      expect(trailing, 1);
    });

    testWidgets('取消触碰与加载状态都不会提交动作', (tester) async {
      var taps = 0;
      Widget button({bool loading = false}) => host(AppButton(
            label: '保存',
            onTap: () => taps++,
            loading: loading,
          ));
      await tester.pumpWidget(button());
      final target = find.byType(AppButton);
      final gesture = await tester.startGesture(tester.getCenter(target));
      await tester.pump(const Duration(milliseconds: 110));
      await gesture.cancel();
      await tester.pump();
      expect(taps, 0);

      await tester.pumpWidget(button(loading: true));
      await tester.tap(target);
      await tester.pump();
      expect(taps, 0);
      expect(tester.widget<Pressable>(find.byType(Pressable)).onTap, isNull);
    });
  });

  group('禁用态', () {
    testWidgets('不画顶边高光', (tester) async {
      await tester.pumpWidget(
        host(const PrimaryAction(label: '导入', onTap: null)),
      );

      expect(litHighlight(), findsNothing, reason: '禁用态不该有顶边高光');
    });

    testWidgets('使用凹槽底色且没有投影', (tester) async {
      await tester.pumpWidget(
        host(const PrimaryAction(label: '导入', onTap: null)),
      );

      final decoration = buttonDecoration(tester);
      expect(decoration.boxShadow, isNull, reason: '禁用态不该有那圈蓝色投影');
      expect(decoration.color, AppTokens.light.bgMuted);
    });
  });

  group('禁用但可点击', () {
    testWidgets('接住点击，外观保持禁用', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        host(
          PrimaryAction(
            label: '导入',
            onTap: null,
            onBlockedTap: () => tapped++,
          ),
        ),
      );

      await tester.tap(find.text('导入'));
      await tester.pump();

      expect(tapped, 1, reason: '点击必须被接住，否则用户看到的就是「点了没反应」');
      expect(opacityOf(tester), 0.6, reason: '不能因为接了回调就把按钮显示成可用');
    });

    testWidgets('仍不画高光与投影', (tester) async {
      await tester.pumpWidget(
        host(
          PrimaryAction(label: '导入', onTap: null, onBlockedTap: () {}),
        ),
      );

      expect(litHighlight(), findsNothing, reason: '接了回调也不该亮起顶边高光');
      expect(
        buttonDecoration(tester).boxShadow,
        isNull,
        reason: '接了回调也不该有那圈蓝色投影',
      );
    });

    testWidgets('不触发触觉反馈', (tester) async {
      final haptics = recordHaptics(tester);
      await tester.pumpWidget(
        host(
          PrimaryAction(label: '导入', onTap: null, onBlockedTap: () {}),
        ),
      );

      await tester.tap(find.text('导入'));
      await tester.pump();

      expect(haptics, isEmpty, reason: '禁用态给提示不该有「按下了」的手感');
    });
  });

  group('启用态', () {
    testWidgets('尾部动作只走自己的回调', (tester) async {
      var primary = 0;
      var trailing = 0;
      await tester.pumpWidget(
        host(
          PrimaryAction(
            label: '读取备份',
            onTap: () => primary++,
            trailing: const Text('换一份'),
            onTrailingTap: () => trailing++,
          ),
        ),
      );

      await tester.tap(find.text('换一份'));
      await tester.pump();

      expect(trailing, 1);
      expect(primary, 0, reason: '尾部操作不能同时触发主按钮');
    });

    testWidgets('onTap 非空时 onBlockedTap 让位', (tester) async {
      var taps = 0;
      var blocked = 0;
      await tester.pumpWidget(
        host(
          PrimaryAction(
            label: '导入',
            onTap: () => taps++,
            onBlockedTap: () => blocked++,
          ),
        ),
      );

      await tester.tap(find.text('导入'));
      await tester.pump();

      expect(taps, 1);
      expect(blocked, 0, reason: '两个回调都给了也必须走 onTap');
    });

    testWidgets('新版主按钮使用实色且不绘制高光与投影', (tester) async {
      await tester.pumpWidget(host(PrimaryAction(label: '导入', onTap: () {})));
      expect(litHighlight(), findsNothing);
      final decoration = buttonDecoration(tester);
      expect(decoration.color, AppTokens.light.primaryActionFill);
      expect(decoration.gradient, isNull);
      expect(decoration.boxShadow, isNull);
      expect(opacityOf(tester), 1);
    });

    testWidgets('点击调用 onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(PrimaryAction(label: '导入', onTap: () => taps++)),
      );

      await tester.tap(find.text('导入'));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('按压触发一次触觉反馈', (tester) async {
      final haptics = recordHaptics(tester);
      await tester.pumpWidget(host(PrimaryAction(label: '导入', onTap: () {})));

      await tester.tap(find.text('导入'));
      await tester.pump();

      expect(haptics, hasLength(1), reason: '启用态的「按下了」手感不能丢');
    });
  });

  group('导入页', () {
    testWidgets('点按禁用按钮给出页内提示，且不走全局 toast', (tester) async {
      tester.view.physicalSize = const Size(430, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SleepImportPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final tokens = AppTokens.of(tester.element(find.byType(SleepImportPage)));
      const resident = '需要你提供小米的导出样本后，这里才会启用。';
      const blockedNotice = '还没有接入导入：需要小米的导出样本或官方字段说明。';

      // 未点按：常驻那行是人人第一眼就能看到的解释，必须在。
      expect(find.text(resident), findsOneWidget);
      expect(
        find.text(blockedNotice),
        findsNothing,
        reason: '提示只该在点过之后出现',
      );

      await tester.ensureVisible(find.text('导入睡眠记录'));
      await tester.tap(find.text('导入睡眠记录'));
      await tester.pumpAndSettle();

      // 点按后：同一个槽位**换成**新提示——是替换，不是并列成两句说同一件事的话。
      expect(
        find.descendant(
          of: find.byType(Subpage),
          matching: find.text(blockedNotice),
        ),
        findsOneWidget,
        reason: '点了必须给一句解释，而不是毫无反应',
      );
      expect(
        find.text(resident),
        findsNothing,
        reason: '常驻那行必须被替换掉，不能与新提示并列',
      );
      expect(
        tester.widget<Text>(find.text(blockedNotice)).style?.color,
        tokens.caution,
        reason: '替换后要用 caution 色，与常驻那行的 muted 区分开',
      );

      // 再点一次不叠加、不新增第二行。
      await tester.tap(find.text('导入睡眠记录'));
      await tester.pumpAndSettle();
      expect(find.text(blockedNotice), findsOneWidget);
      expect(find.text(resident), findsNothing);

      // 缺少导入条件时，说明保留在按钮旁。
      expect(
        ProviderScope.containerOf(tester.element(find.byType(SleepImportPage)))
            .read(toastProvider),
        isNull,
        reason: '页内说明已足够',
      );
    });
  });
}
