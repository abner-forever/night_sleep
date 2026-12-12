import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_sleep/app/app.dart';
import 'package:night_sleep/app/app_shell.dart';
import 'package:night_sleep/core/database/app_database.dart';
import 'package:night_sleep/core/widgets/confirm_dialog.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/theme/app_tokens.dart';
import 'package:night_sleep/core/widgets/app_menu_field.dart';
import 'package:night_sleep/core/widgets/app_sheet.dart';
import 'package:night_sleep/core/widgets/ios_glass_view.dart';
import 'package:night_sleep/core/widgets/subpage.dart';
import 'package:night_sleep/features/home/data/weather_service.dart';
import 'package:night_sleep/features/onboarding/presentation/onboarding_overlay.dart';
import 'package:night_sleep/features/onboarding/presentation/splash_screen.dart';
import 'package:night_sleep/features/home/presentation/home_page.dart';
import 'package:night_sleep/features/home/presentation/sleep_calendar_page.dart';
import 'package:night_sleep/main.dart' as app;
import 'package:night_sleep/features/sleep/presentation/sheets/detail_sheet.dart';
import 'package:night_sleep/features/sleep/presentation/sheets/noise_sheet.dart';
import 'package:night_sleep/features/sleep/presentation/sheets/sound_card.dart';
import 'package:night_sleep/features/sleep/data/session_repository.dart';
import 'package:night_sleep/features/sleep/data/sleep_repository.dart';
import 'package:night_sleep/features/sleep/domain/sleep_entry.dart';
import 'package:night_sleep/features/sleep/domain/sleep_quality.dart';
import 'package:night_sleep/features/sleep/domain/sleep_score.dart';
import 'package:night_sleep/features/session/presentation/widgets/hold_to_finish_button.dart';
import 'package:night_sleep/features/session/presentation/sheets/quality_rating_sheet.dart';
import 'package:night_sleep/features/session/presentation/sleep_session_page.dart';

enum _RecordsState { records, loading, empty, error }

final _recordsState = StateProvider((ref) => _RecordsState.records);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const holdSeconds = int.fromEnvironment('VISUAL_HOLD_SECONDS');
  const homePullOnly = bool.fromEnvironment('HOME_PULL_ONLY');
  const skipHomePull = bool.fromEnvironment('SKIP_HOME_PULL');
  const largeText = bool.fromEnvironment('VISUAL_LARGE_TEXT');
  const skipLightRecordMatrix =
      bool.fromEnvironment('SKIP_LIGHT_RECORD_MATRIX');
  const screenshotDirectory = String.fromEnvironment(
    'VISUAL_SCREENSHOT_DIRECTORY',
    defaultValue: 'visual-v19',
  );

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 480));
    await tester.pump();
  }

  Future<void> waitForSplash(WidgetTester tester) async {
    await tester.pump();
    for (var frame = 0;
        frame < 30 && find.byType(SplashScreen).evaluate().isNotEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() => Future<void>.delayed(
            const Duration(milliseconds: 50),
          ));
    }
    expect(find.byType(SplashScreen), findsNothing);
  }

  Future<void> checkpoint(
    WidgetTester tester,
    String name, {
    bool settleFirst = true,
  }) async {
    if (settleFirst) await settle(tester);
    final exception = tester.takeException();
    debugPrint('VISUAL_CHECKPOINT $name');
    if (holdSeconds > 0) {
      await tester.runAsync(() async {
        // 等这一帧提交给 UIKit，避免窗口截到路由切换前的画面。
        await Future<void>.delayed(const Duration(milliseconds: 100));
        final bytes = await binding.takeScreenshot(name);
        final directory = Directory(
          '${(await getApplicationSupportDirectory()).path}/$screenshotDirectory',
        );
        await directory.create(recursive: true);
        final file =
            await File('${directory.path}/$name.png').writeAsBytes(bytes);
        // PNG 已保存到沙盒，测试结果无需再通过 VM Service 传一份。
        binding.reportData?.remove('screenshots');
        debugPrint('VISUAL_SAVED ${file.path}');
      });
    }
    expect(exception, isNull, reason: name);
  }

  Future<void> back(WidgetTester tester, Finder button) async {
    final native = find.descendant(
      of: button,
      matching: find.byType(IosGlassView),
    );
    if (native.evaluate().isEmpty) {
      await tester.tap(button);
    } else {
      tester.widget<IosGlassView>(native).onAction(null);
    }
    await settle(tester);
  }

  Future<void> tapVisible(WidgetTester tester, Finder target) async {
    expect(target, findsOneWidget);
    await tester.ensureVisible(target);
    await settle(tester);
    expect(target.hitTestable(), findsOneWidget);
    await tester.tap(target);
    await settle(tester);
  }

  void closeSheet(WidgetTester tester) {
    Navigator.of(tester.element(find.byType(AppSheet).last)).pop();
  }

  // UIKit 控件由 RunnerTests 验证，这里巡检 Flutter 备用弹层。
  Future<void> withFlutterDialogs(
    WidgetTester tester,
    Future<void> Function() verify,
  ) async {
    const channel = MethodChannel('night_sleep/ios_glass');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    try {
      await verify();
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
    }
  }

  testWidgets('音效分类切换与播放器音量', (tester) async {
    final supportsGlass = await tester.runAsync(loadIosGlassSupport) ?? false;
    for (final mode in ['light', 'dark']) {
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: mode == 'light' ? AppTheme.light() : AppTheme.dark(),
        builder: (context, child) => IosGlassScope(
          enabled: supportsGlass,
          suspendPlatformViews: supportsGlass,
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showNoiseSheet(context),
              child: const Text('打开音效'),
            ),
          ),
        ),
      )));
      await tapVisible(tester, find.text('打开音效'));
      await tapVisible(tester, find.text('白噪音'));
      expect(find.text('暂无白噪音录音'), findsOneWidget);
      await tapVisible(tester, find.text('自然'));
      await tapVisible(tester, find.bySemanticsLabel('打开播放设置'));
      final slider = find.byWidgetPredicate(
        (widget) =>
            widget is IosGlassView && widget.control == IosGlassControl.slider,
      );
      if (supportsGlass) {
        expect(slider.hitTestable(), findsOneWidget);
        tester.widget<IosGlassView>(slider).onAction(0.68);
        await settle(tester);
        expect(find.text('68%'), findsOneWidget);
      }
      await checkpoint(tester, 'sound-controls-$mode');
      // 播放设置叠在音效目录上，两层都关闭后才可切换测试主题。
      closeSheet(tester);
      await settle(tester);
      expect(find.byType(NoiseSheet), findsOneWidget);
      final panel = tester.getRect(find.byType(NoiseSheet));
      await tester.dragFrom(
          panel.centerLeft + const Offset(6, 0), Offset(panel.width * .7, 0));
      await settle(tester);
      expect(find.byType(NoiseSheet), findsOneWidget);
      await tester.dragFrom(
          tester.getCenter(find.text('助眠音效')), Offset(0, panel.height * .45));
      await settle(tester);
      expect(openSheetCount.value, 0);
    }
  });

  Future<void> checkEdges(WidgetTester tester, String name) async {
    await checkpoint(tester, name);
    final subpage = find.byType(Subpage);
    final sheet = find.byType(AppSheet);
    final session = find.byType(SleepSessionPage);
    final scope = sheet.evaluate().isNotEmpty
        ? sheet.last
        : subpage.evaluate().isNotEmpty
            ? subpage.last
            : session.evaluate().isNotEmpty
                ? session.last
                : null;
    final candidates = scope == null
        ? find.byType(Scrollable)
        : find.descendant(of: scope, matching: find.byType(Scrollable));
    final vertical = candidates.evaluate().where((element) {
      final direction = (element.widget as Scrollable).axisDirection;
      return direction == AxisDirection.down || direction == AxisDirection.up;
    });
    if (vertical.isEmpty) return;
    final scroll = (vertical.first as StatefulElement).state as ScrollableState;
    if (subpage.evaluate().isNotEmpty && sheet.evaluate().isEmpty) {
      final context = tester.element(subpage.last);
      final media = MediaQuery.of(context);
      final viewport = tester.getRect(find.descendant(
          of: subpage.last, matching: find.byType(CustomScrollView)));
      expect(viewport.bottom,
          closeTo(media.size.height - media.viewInsets.bottom, 1),
          reason: '$name：二级页不能在底部安全区上沿截断滚动内容');
    }
    for (var frame = 0; frame < 3; frame++) {
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pump(const Duration(milliseconds: 150));
    }
    await checkpoint(tester, '$name-bottom');
    scroll.position.jumpTo(0);
    await settle(tester);
  }

  testWidgets('基础视觉升级保留导航、主题持久化与弹层关闭行为', (tester) async {
    await tester.runAsync(app.main);
    await tester.pump();
    if (find.byType(SplashScreen).evaluate().isNotEmpty) {
      await checkpoint(tester, 'launch');
    }
    await waitForSplash(tester);
    for (var step = 0; step < 3; step++) {
      final next = find.text('下一步');
      final finish = find.text('开始使用');
      if (find.byType(OnboardingOverlay).evaluate().isNotEmpty) {
        await checkpoint(tester, 'onboarding-${step + 1}');
      }
      if (finish.evaluate().isNotEmpty) {
        await tester.tap(finish);
      } else if (next.evaluate().isNotEmpty) {
        await tester.tap(next);
      } else {
        break;
      }
      await tester.pump(const Duration(milliseconds: 600));
    }

    for (var frame = 0;
        frame < 20 && find.byType(OnboardingOverlay).evaluate().isNotEmpty;
        frame++) {
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() => Future<void>.delayed(
            const Duration(milliseconds: 50),
          ));
    }
    expect(find.byType(OnboardingOverlay), findsNothing);

    expect(find.byType(AppScaffold), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppScaffold)),
    );
    final database = container.read(databaseProvider);
    final originalSettings = (await tester.runAsync(database.getSettings))!;
    final originalRecords = (await tester.runAsync(database.allRecords))!;
    final supportsGlass = await tester.runAsync(loadIosGlassSupport) ?? false;
    final router = tester
        .widget<MaterialApp>(find.byType(MaterialApp))
        .routerConfig! as GoRouter;

    try {
      for (final mode in ['light', 'dark']) {
        await tester.runAsync(() => database.updateSettings(
              AppSettingsCompanion(themeMode: Value(mode)),
            ));
        await tester.pump(const Duration(seconds: 1));
        router.go('/');
        container.read(activeTabProvider.notifier).state = AppTab.home;
        await tester.pump(const Duration(seconds: 1));
        expect(AppTokens.of(tester.element(find.byType(AppScaffold))),
            mode == 'light' ? AppTokens.light : AppTokens.dark);
        final nativeTabs = find.byWidgetPredicate(
          (widget) =>
              widget is IosGlassView && widget.control == IosGlassControl.tabs,
        );
        expect(nativeTabs, supportsGlass ? findsOneWidget : findsNothing);
        final homeScroll =
            tester.state<ScrollableState>(find.byType(Scrollable).last);
        homeScroll.position.jumpTo(0);
        await checkEdges(tester, 'home-$mode');
        if (!skipHomePull &&
            MediaQuery.sizeOf(tester.element(find.byType(HomePage))).width <
                kWideLayoutBreakpoint) {
          final gesture = await tester
              .startGesture(tester.getCenter(find.byType(Scrollable).last));
          try {
            // 先越过拖拽阈值，让下一次位移真正滚动列表。
            await gesture.moveBy(const Offset(0, 24));
            await tester.pump();
            await gesture.moveBy(const Offset(0, 276));
            await tester.pump();
            expect(homeScroll.position.pixels,
                lessThan(homeScroll.position.minScrollExtent));
            await checkpoint(tester, 'home-pull-$mode');
            await gesture.moveBy(const Offset(0, 400));
            await checkpoint(tester, 'home-pull-extended-$mode');
          } finally {
            await gesture.up();
            await tester.pump();
            await tester.pump(const Duration(seconds: 2));
            await settle(tester);
          }
          expect(homeScroll.position.pixels,
              closeTo(homeScroll.position.minScrollExtent, 1));
        }
        if (homePullOnly) continue;
        await Scrollable.ensureVisible(
          tester.element(find.byKey(const ValueKey('home-noise-card'))),
          alignment: 0.4,
        );
        await checkpoint(tester, 'home-utilities-$mode');
        homeScroll.position.jumpTo(0);
        await settle(tester);

        await tester.tap(find.bySemanticsLabel('打开睡眠日历'));
        await tester.pump(const Duration(milliseconds: 800));
        expect(find.byType(SleepCalendarPage), findsOneWidget);
        await checkEdges(tester, 'calendar-$mode');
        router.pop();
        await settle(tester);

        final entries = container.read(sleepEntriesProvider).valueOrNull ?? [];
        if (entries.isNotEmpty) {
          await tester.tap(find.text('最近一次睡眠'));
          await settle(tester);
          expect(find.byType(DetailSheet), findsOneWidget);
          await checkEdges(tester, 'detail-$mode');
          final soundCard = find.byType(SoundCard);
          if (soundCard.evaluate().isNotEmpty) {
            await tapVisible(tester, soundCard.first);
            await checkpoint(tester, 'detail-sound-expanded-$mode');
          }
          await back(tester, find.byKey(const ValueKey('sleep-detail-back')));
          expect(find.byType(DetailSheet), findsNothing);
        }

        if (nativeTabs.evaluate().isEmpty) {
          await tester.tap(find.text('设置').last);
        } else {
          tester
              .widget<IosGlassView>(nativeTabs)
              .onAction(AppTab.settings.index);
        }
        await tester.pump(const Duration(milliseconds: 600));
        expect(container.read(activeTabProvider), AppTab.settings);
        await checkEdges(tester, 'settings-$mode');

        await tester.tap(find.text('外观'));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(Subpage), findsOneWidget);
        expect(find.text('显示模式'), findsWidgets);
        await checkEdges(tester, 'appearance-$mode');
        await back(tester, find.byKey(const ValueKey('subpage-back')));
        await tester.pump(const Duration(milliseconds: 600));
        expect(container.read(activeTabProvider), AppTab.settings);

        for (final destination in <(String, String)>[
          ('sleep-settings', '/settings/sleep'),
          ('sleep-import', '/settings/import'),
          ('insight', '/settings/insight'),
          ('data-management', '/settings/export'),
          ('backup-restore', '/settings/restore'),
          ('export-preview', '/settings/export/preview'),
          ('demo-settings', '/settings/demo'),
          ('event-log', '/settings/event-log'),
          ('about', '/settings/about'),
          ('privacy', '/settings/about/privacy'),
          ('compass', '/settings/compass'),
          ('compass-manual', '/settings/compass/manual'),
          ('history', '/stats/all'),
          ('edit-missing', '/log/edit'),
        ]) {
          router.push(destination.$2);
          await tester.pump(const Duration(milliseconds: 800));
          await checkEdges(tester, '${destination.$1}-$mode');
          router.pop();
          await settle(tester);
        }

        if (entries.isNotEmpty) {
          router.push('/log/edit', extra: entries.first);
          await settle(tester);
          await checkEdges(tester, 'edit-record-$mode');
          router.pop();
          await settle(tester);
        }

        router.push('/settings/insight');
        await settle(tester);
        final input = find.byType(TextField).first;
        await tester.ensureVisible(input);
        await tester.tap(input);
        await tester.pump(const Duration(milliseconds: 800));
        await checkpoint(tester, 'insight-keyboard-$mode');
        FocusManager.instance.primaryFocus?.unfocus();
        await settle(tester);
        router.pop();
        await settle(tester);

        router.push('/sleep/session');
        await settle(tester);
        await checkpoint(tester, 'session-setup-$mode');
        expect(find.byType(SleepSessionPage), findsOneWidget);
        expect(find.text('开始睡眠').hitTestable(), findsOneWidget);
        await tester.tap(find.descendant(
          of: find.byType(SleepSessionPage),
          matching: find.text('完整设置'),
        ));
        await tester.pump(const Duration(milliseconds: 600));
        await checkpoint(tester, 'session-sounds-$mode');
        expect(find.text('白噪音设置'), findsOneWidget);
        Navigator.of(tester.element(find.text('白噪音设置'))).pop();
        await settle(tester);
        await tester.tap(find.text('收起'));
        await settle(tester);

        container.read(activeTabProvider.notifier).state = AppTab.stats;
        await checkEdges(tester, 'statistics-$mode');

        container.read(activeTabProvider.notifier).state = AppTab.log;
        await checkEdges(tester, 'review-$mode');
        router.push('/log/new');
        await settle(tester);
        await checkEdges(tester, 'manual-entry-$mode');
        await tester.ensureVisible(find.text('保存记录'));
        await checkpoint(tester, 'manual-entry-bottom-$mode');
        await back(tester, find.byKey(const ValueKey('subpage-back')));
        await settle(tester);

        container.read(activeTabProvider.notifier).state = AppTab.home;
        await tester.pump(const Duration(milliseconds: 600));
        await Scrollable.ensureVisible(
          tester.element(find.text('助眠音效').first),
          alignment: 0.4,
        );
        await settle(tester);
        expect(find.text('助眠音效').first.hitTestable(), findsOneWidget);
        final platformTab =
            find.descendant(of: nativeTabs, matching: find.byType(UiKitView));
        final originalTab = supportsGlass ? tester.state(platformTab) : null;
        await tester.tap(find.text('助眠音效').first);
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(AppSheet), findsOneWidget);
        if (supportsGlass) {
          expect(tester.state(platformTab), same(originalTab));
          expect(platformTab.hitTestable(), findsNothing);
        }
        await checkEdges(tester, 'sound-sheet-$mode');
        final nativeBack = find.descendant(
          of: find.byType(AppSheet),
          matching: find.byType(SubpageBackButton),
        );
        await back(
          tester,
          nativeBack.evaluate().isEmpty
              ? find.bySemanticsLabel('关闭助眠音效')
              : nativeBack,
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(AppSheet), findsNothing);
        expect(openSheetCount.value, 0);
        if (supportsGlass) {
          expect(tester.state(platformTab), same(originalTab));
          expect(platformTab.hitTestable(), findsOneWidget);
        }
      }
      expect(
          (await tester.runAsync(database.allRecords))!
              .map((record) => record.id),
          originalRecords.map((record) => record.id));
    } finally {
      await tester.runAsync(() => database.updateSettings(
            AppSettingsCompanion(themeMode: Value(originalSettings.themeMode)),
          ));
      router.go('/');
      container.read(activeTabProvider.notifier).state = AppTab.home;
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(database.close);
    }
  });

  testWidgets('巡检记录空态与错误、表单弹层及睡眠会话', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    final end = DateTime.now().toUtc().subtract(const Duration(hours: 2));
    await tester.runAsync(() async {
      await database.updateSettings(const AppSettingsCompanion(
        onboarded: Value(true),
        soundRecordingEnabled: Value(false),
        wakeReminderEnabled: Value(true),
        wakeReminderMinutes: Value(420),
      ));
      final repository = SleepRepository(database);
      for (var i = 0; i < 2; i++) {
        final wake = end.subtract(Duration(days: i));
        await repository.save(
          id: 'visual-review-$i',
          startAtUtc: wake.subtract(Duration(hours: 8 - i)),
          endAtUtc: wake,
          timeZoneId: 'UTC',
          quality: i == 0 ? SleepQuality.good : null,
          notes: i == 0 ? '截图测试用的手动记录' : '',
          events: LoggedEvents.none,
        );
      }
    });
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        weatherProvider.overrideWith((ref) async => null),
        sleepEntriesProvider.overrideWith((ref) {
          return switch (ref.watch(_recordsState)) {
            _RecordsState.records =>
              ref.watch(sleepRepositoryProvider).loadAll(),
            _RecordsState.loading => Completer<List<SleepEntry>>().future,
            _RecordsState.empty => Future.value(const <SleepEntry>[]),
            _RecordsState.error => throw StateError('巡检注入的读取失败'),
          };
        }),
      ],
    );
    try {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const NightSleepApp(),
        ),
      );
      await waitForSplash(tester);
      final router = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig! as GoRouter;
      router.go('/');

      for (final mode in ['light', 'dark']) {
        await tester.runAsync(() => database.updateSettings(
              AppSettingsCompanion(themeMode: Value(mode)),
            ));
        if (!skipLightRecordMatrix || mode == 'dark') {
          for (final state in [
            _RecordsState.loading,
            _RecordsState.error,
            _RecordsState.empty,
          ]) {
            container.read(_recordsState.notifier).state = state;
            for (final tab in [AppTab.home, AppTab.log, AppTab.stats]) {
              container.read(activeTabProvider.notifier).state = tab;
              await checkpoint(tester, '${tab.id}-${state.name}-$mode');
            }
            for (final (page, route) in [
              ('calendar', '/calendar'),
              ('history', '/stats/all'),
              ('data-management', '/settings/export'),
              ('export-preview', '/settings/export/preview'),
            ]) {
              router.push(route);
              await checkpoint(tester, '$page-${state.name}-$mode');
              router.pop();
              await settle(tester);
            }
          }
        }

        container.read(_recordsState.notifier).state = _RecordsState.records;
        container.read(activeTabProvider.notifier).state = AppTab.log;
        await checkEdges(tester, 'review-record-$mode');
        await tapVisible(
            tester, find.byKey(const ValueKey('review-night-selector')));
        await checkpoint(tester, 'review-night-picker-$mode');
        closeSheet(tester);
        await settle(tester);

        router.push('/settings/sleep');
        await settle(tester);
        await checkpoint(tester, 'sleep-settings-controls-$mode');
        await withFlutterDialogs(tester, () async {
          await tapVisible(tester, find.text('07:00'));
          expect(find.byType(IosGlassView), findsNothing,
              reason: 'Flutter 弹层出现后，背景 UIKit 控件不得穿过面板');
          await checkpoint(tester, 'reminder-time-picker-fallback-$mode');
          await tapVisible(tester, find.text('取消'));
          expect(find.byType(AppSheet), findsNothing);
        });
        router.pop();
        await settle(tester);

        router.push('/settings/appearance');
        await settle(tester);
        await tapVisible(tester, find.byType(AppMenuField));
        await checkpoint(tester, 'appearance-menu-$mode');
        await tapVisible(tester, find.text('跟随系统'));
        expect(find.byType(MenuItemButton), findsNothing);
        await tester.runAsync(() => database.updateSettings(
              AppSettingsCompanion(themeMode: Value(mode)),
            ));
        router.pop();
        await settle(tester);

        router.push('/calendar');
        await settle(tester);
        final month = find.textContaining(RegExp(r'\d{4} 年 \d{1,2} 月'));
        final before = tester.widget<Text>(month).data;
        await tapVisible(tester, find.bySemanticsLabel('下个月'));
        expect(tester.widget<Text>(month).data, isNot(before));
        await checkpoint(tester, 'calendar-month-controls-$mode');
        router.pop();
        await settle(tester);

        router.push('/log/new');
        await settle(tester);
        await withFlutterDialogs(tester, () async {
          for (final (label, name) in [
            ('日期', 'date-picker'),
            ('入睡时间', 'time-picker'),
          ]) {
            await tapVisible(tester, find.text(label).first);
            await checkpoint(tester, '$name-$mode');
            closeSheet(tester);
            await settle(tester);
          }
        });
        router.pop();
        await settle(tester);

        router.push('/settings/export/preview');
        await checkEdges(tester, 'export-preview-records-$mode');
        router.pop();
        await settle(tester);

        unawaited(showQualityRatingSheet(
          tester.element(find.byType(AppScaffold)),
        ));
        await checkpoint(tester, 'quality-unselected-$mode');
        await tapVisible(
          tester,
          find.descendant(
            of: find.byType(AppSheet).last,
            matching: find.bySemanticsLabel('睡眠质量 良好'),
          ),
        );
        await checkpoint(tester, 'quality-selected-$mode');
        closeSheet(tester);
        await settle(tester);

        final sessions = container.read(sessionRepositoryProvider);
        await tester.runAsync(() => sessions.start(wakeMinutes: 420));
        router.push('/sleep/session');
        await settle(tester);
        final hold = find.byType(HoldToFinishButton);
        await tester.ensureVisible(hold);
        await checkpoint(tester, 'session-active-$mode');
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('长按结束睡眠')),
        );
        try {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 650));
          await checkpoint(tester, 'session-holding-$mode', settleFirst: false);
          await tester.pump(const Duration(seconds: 2));
        } finally {
          await gesture.up();
        }
        await checkpoint(tester, 'session-too-short-$mode');
        closeSheet(tester);
        router.pop();
        await tester.runAsync(sessions.discard);
        await settle(tester);
      }
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.runAsync(database.close);
    }
  });

  testWidgets('巡检补充交互与系统字号', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() => database.updateSettings(
          const AppSettingsCompanion(onboarded: Value(true)),
        ));
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        weatherProvider.overrideWith((ref) async => null),
        if (!largeText)
          iosGlassSupportProvider.overrideWith((ref) async => false),
      ],
    );
    final previousErrorHandler = FlutterError.onError;
    if (largeText) {
      FlutterError.onError = (details) {
        debugPrint(details.toString());
        previousErrorHandler?.call(details);
      };
    }
    final layoutFailures = <String>[];
    try {
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const NightSleepApp(),
      ));
      await waitForSplash(tester);
      final router = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig! as GoRouter;
      router.go('/');
      await settle(tester);
      final shell = tester.element(find.byType(AppScaffold));
      if (largeText) {
        expect(MediaQuery.textScalerOf(shell).scale(17), greaterThan(25));
        expect(MediaQuery.highContrastOf(shell), isTrue);
      }
      const prefix = largeText ? 'large-' : 'flow-';

      for (final (page, route) in [
        ('calendar', '/calendar'),
        ('sleep-settings', '/settings/sleep'),
        ('import', '/settings/import'),
        ('insight', '/settings/insight'),
        ('privacy', '/settings/about/privacy'),
        ('log', '/log/new'),
        ('session-setup', '/sleep/session'),
      ]) {
        router.push(route);
        try {
          await checkEdges(tester, '$prefix$page');
        } on TestFailure catch (failure) {
          if (!largeText) rethrow;
          layoutFailures.add('$page: ${failure.message}');
          router.pop();
          await settle(tester);
          continue;
        }
        if (page == 'import') {
          await tapVisible(tester, find.text('导入睡眠记录'));
          await checkpoint(tester, '${prefix}import-disabled');
        }
        if (page == 'privacy' && !largeText) {
          await tester.pump(const Duration(seconds: 13));
          await checkpoint(tester, '${prefix}privacy-settled');
        }
        router.pop();
        await settle(tester);
      }

      if (!largeText) {
        await withFlutterDialogs(tester, () async {
          final confirmation = showConfirmDialog(
            shell,
            title: '删除这条记录？',
            message: '这条睡眠记录及其录音将被删除。',
            confirmLabel: '删除',
            destructive: true,
          );
          await checkpoint(tester, '${prefix}destructive-confirm');
          await tapVisible(tester, find.text('取消'));
          expect(await confirmation, isFalse);
        });
      }

      unawaited(showNoiseSheet(shell));
      await checkEdges(tester, '${prefix}noise');
      await tapVisible(tester, find.text('白噪音').last);
      expect(find.text('暂无白噪音录音'), findsOneWidget);
      await checkpoint(tester, '${prefix}noise-empty-category');

      if (!largeText) {
        await tapVisible(tester, find.text('自然').last);
        await tapVisible(tester, find.bySemanticsLabel('海浪，播放'));
        await settle(tester);
        expect(find.bySemanticsLabel('海浪，暂停播放'), findsOneWidget);
        await tapVisible(tester, find.bySemanticsLabel('打开播放设置'));
        await tapVisible(tester, find.text('15分'));
        await checkpoint(tester, '${prefix}noise-playing-timed');
        closeSheet(tester);
        await settle(tester);
        expect(find.byType(NoiseSheet), findsOneWidget);
      }
      closeSheet(tester);
      await settle(tester);
      expect(openSheetCount.value, 0);
      if (!largeText) {
        await tapVisible(tester, find.bySemanticsLabel(RegExp(r'^展开悬浮播放器')));
        await checkpoint(tester, '${prefix}noise-floating-expanded');
        await tapVisible(tester, find.text('关闭播放器'));
      }
      expect(layoutFailures, isEmpty);
    } finally {
      FlutterError.onError = previousErrorHandler;
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.runAsync(database.close);
    }
  });
}
