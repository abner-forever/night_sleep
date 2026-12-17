import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/app/app.dart';
import 'package:night_sleep/app/app_shell.dart';
import 'package:night_sleep/core/database/app_database.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/theme/app_tokens.dart';
import 'package:night_sleep/core/widgets/app_basics.dart';
import 'package:night_sleep/core/widgets/app_icons.dart';
import 'package:night_sleep/core/widgets/atmosphere.dart';
import 'package:night_sleep/core/widgets/app_menu_field.dart';
import 'package:night_sleep/core/widgets/liquid_glass.dart';
import 'package:night_sleep/core/widgets/glass_surface.dart';
import 'package:night_sleep/core/widgets/hero_surface.dart';
import 'package:night_sleep/core/widgets/ios_controls.dart';
import 'package:night_sleep/core/widgets/subpage.dart';
import 'package:night_sleep/core/widgets/top_fade.dart';
import 'package:night_sleep/features/home/presentation/home_page.dart';
import 'package:night_sleep/features/home/presentation/widgets/sleep_hero.dart';
import 'package:night_sleep/features/home/presentation/widgets/tonight_comfort.dart';
import 'package:night_sleep/features/home/data/device_location.dart';
import 'package:night_sleep/features/home/data/weather_service.dart';
import 'package:night_sleep/features/home/domain/location_fix.dart';
import 'package:night_sleep/features/home/domain/weather_snapshot.dart';
import 'package:night_sleep/features/compass/presentation/compass_page.dart';
import 'package:night_sleep/features/log/presentation/log_page.dart';
import 'package:night_sleep/features/log/presentation/review_page.dart';
import 'package:night_sleep/features/sleep/presentation/widgets/quality_rating.dart';
import 'package:night_sleep/features/sleep/presentation/widgets/event_tiles.dart';
import 'package:night_sleep/features/settings/presentation/appearance_settings_page.dart';
import 'package:night_sleep/features/settings/presentation/about_page.dart';
import 'package:night_sleep/features/settings/presentation/demo_data_page.dart';
import 'package:night_sleep/features/settings/presentation/export_page.dart';
import 'package:night_sleep/features/settings/presentation/export_preview_page.dart';
import 'package:night_sleep/features/settings/data/app_cache.dart';
import 'package:night_sleep/features/settings/data/insight_credentials.dart';
import 'package:night_sleep/features/settings/data/insight_service.dart';
import 'package:night_sleep/features/settings/presentation/insight_config_page.dart';
import 'package:night_sleep/features/settings/presentation/settings_page.dart';
import 'package:night_sleep/features/settings/presentation/sleep_import_page.dart';
import 'package:night_sleep/features/settings/presentation/sleep_settings_page.dart';
import 'package:night_sleep/features/settings/presentation/widgets/wake_slider.dart';
import 'package:night_sleep/features/sleep/data/demo_seed.dart';
import 'package:night_sleep/features/sleep/data/session_repository.dart';
import 'package:night_sleep/features/sleep/data/sleep_repository.dart';
import 'package:night_sleep/features/sleep/domain/sleep_entry.dart';
import 'package:night_sleep/features/sleep/domain/sleep_quality.dart';
import 'package:night_sleep/features/sleep/domain/sleep_score.dart';
import 'package:night_sleep/features/sleep/domain/sleep_session.dart';
import 'package:night_sleep/features/sleep/domain/sound_event.dart' as domain;
import 'package:night_sleep/features/stats/presentation/all_sleep_data_page.dart';
import 'package:night_sleep/features/stats/presentation/stats_page.dart';
import 'package:package_info_plus/package_info_plus.dart';

void _noop() {}

/// Widget tests for the four primary pages.
///
/// These deliberately **do not** subscribe to the app's drift streams.
/// `watchAllRecords` / `watchSettings` drive their updates off timers, which
/// the widget-tester's fake clock never advances, so a subscribed query leaves
/// a pending timer at teardown (and can hang the test outright). Instead the
/// pages are handed the same data through provider overrides, and the two tests
/// that exercise a write path assert against the database directly.
/// 一条 `daysAgo` 天前醒来的记录（本机时区的墙钟时刻，跨时区跑也稳）。
///
/// **带声音事件**：柱状图每根柱子下面那行小图标就是它们画的。不带的话那行是空的，
/// 「窄柱子上图标放不下」这件事在测试里根本不会发生——用户报的溢出正是从那里来的。
SleepEntry _nightDaysAgo(int daysAgo) {
  final end = DateTime(2026, 10, 15, 7).subtract(Duration(days: daysAgo));
  final start = end.subtract(const Duration(hours: 8));
  return SleepEntry(
    id: 'r$daysAgo',
    startAtUtc: start.toUtc(),
    endAtUtc: end.toUtc(),
    timeZoneId: 'UTC',
    quality: SleepQuality.good,
    createdAtUtc: end.toUtc(),
    updatedAtUtc: end.toUtc(),
    soundClips: [
      domain.SoundClip(
        id: 'snore-$daysAgo',
        kind: domain.SoundEventKind.snore,
        startedAtUtc: start.add(const Duration(hours: 1)).toUtc(),
        durationMs: 30000,
      ),
      domain.SoundClip(
        id: 'talk-$daysAgo',
        kind: domain.SoundEventKind.talk,
        startedAtUtc: start.add(const Duration(hours: 2)).toUtc(),
        durationMs: 8000,
      ),
    ],
  );
}

/// 假定位，避免 widget 测试真去碰平台通道。
///
class _FakeDeviceLocation implements DeviceLocation {
  _FakeDeviceLocation(this.result);

  final DeviceLocationResult result;
  int permissionRequests = 0;
  int appSettingsOpens = 0;

  @override
  Future<DeviceLocationResult> current({bool interactive = false}) async {
    if (interactive) permissionRequests++;
    return result;
  }

  @override
  Future<void> openAppSettings() async {
    appSettingsOpens++;
  }

  @override
  Future<void> openLocationSettings() async {}
}

void main() {
  late AppDatabase database;

  setUp(() => database = AppDatabase(NativeDatabase.memory()));
  tearDown(() => database.close());

  // 声明「系统开了减弱动态效果」。首页 hero 的月晕是**永远在跑**的呼吸动画
  // （规格 §3.4），只要它挂着，`pumpAndSettle` 就永不收敛——凡是挂真外壳、库里
  // 有记录的用例都会踩到。`_BreathingGlow` 读到这个标志会**不启动**（而不是跑一个
  // 零幅度的动画），于是 settle 得下来。放在 `setUp` 里，本文件每个 harness
  // （含各个用例自己手搓的）都覆盖到，不必逐处重复。
  setUp(() {
    TestWidgetsFlutterBinding
            .instance.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
  });

  // 版本号由 `package_info_plus` 提供，而测试环境没有那条平台通道——静态缓存
  // 空着时 `PackageInfo.fromPlatform()` 的 future 永不完成。这里直接填上缓存，
  // 关于卡片才会走「拿到构建信息」那一支。
  setUpAll(
    () => PackageInfo.setMockInitialValues(
      appName: '夜深',
      packageName: 'com.abner.night_sleep',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    ),
  );

  /// Seeds the demo nights and returns them as domain objects.
  Future<List<SleepEntry>> demoEntries() async {
    await DemoSeed.install(database, now: DateTime(2026, 9, 27, 12));
    return SleepRepository(database).loadAll();
  }

  AppSetting settings({
    String themeMode = 'system',
    int goalMinutes = 480,
  }) =>
      AppSetting(
        id: 'default',
        themeMode: themeMode,
        sleepGoalMinutes: goalMinutes,
        bedtimeReminderEnabled: false,
        bedtimeReminderMinutes: null,
        wakeReminderEnabled: false,
        wakeReminderMinutes: null,
        soundRecordingEnabled: false,
        onboarded: true,
        insightProvider: null,
        insightModel: null,
      );

  Future<void> pumpWithOverrides(
    WidgetTester tester,
    Widget home, {
    List<SleepEntry> entries = const [],
    AppSetting? appSettings,
    Size surface = const Size(430, 2600),
    SleepSession? activeSession,
    DateTime? clock,
    WeatherSnapshot? weather,
    Future<WeatherSnapshot?> Function()? loadWeather,
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = surface;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          sleepEntriesProvider.overrideWith((ref) => entries),
          settingsProvider.overrideWith(
            (ref) => Stream.value(appSettings ?? settings()),
          ),
          // 会话也走 provider 覆盖：真订阅 `activeSessionWatchProvider` 会留下
          // pending timer（见文件头的说明）。默认 null = 没有会话在跑。
          activeSessionProvider.overrideWith((ref) => activeSession),
          weatherProvider.overrideWith((ref) =>
              loadWeather == null ? Future.value(weather) : loadWeather()),
          // 冻住「现在」，好让「已睡 3h 42m」这类读数与跑测试的日期无关。
          if (clock != null) homeNowProvider.overrideWithValue(() => clock),
          ...overrides,
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: home,
          builder: weather == null
              ? null
              : (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(disableAnimations: true),
                    child: child!,
                  ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// A tab page. It genuinely lives inside the shell's Scaffold, so the test
  /// supplies one.
  Future<void> pumpPage(
    WidgetTester tester,
    Widget page, {
    List<SleepEntry> entries = const [],
    AppSetting? appSettings,
    Size surface = const Size(430, 2600),
    SleepSession? activeSession,
    DateTime? clock,
    WeatherSnapshot? weather,
    Future<WeatherSnapshot?> Function()? loadWeather,
    List<Override> overrides = const [],
  }) {
    return pumpWithOverrides(
      tester,
      Scaffold(body: page),
      entries: entries,
      appSettings: appSettings,
      surface: surface,
      activeSession: activeSession,
      clock: clock,
      weather: weather,
      loadWeather: loadWeather,
      overrides: overrides,
    );
  }

  /// 真实路由外壳。用来验证「Tab 入口 → `/log/new` → 手动补录页」这条链路真的连上，
  /// 而不只是把页面单独挂起来渲染。
  Future<void> pumpRealApp(
    WidgetTester tester, {
    List<SleepEntry> entries = const [],
  }) async {
    tester.view.physicalSize = const Size(430, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          sleepEntriesProvider.overrideWith((ref) => entries),
          settingsProvider.overrideWith(
            (ref) => Stream.value(settings()),
          ),
          activeSessionProvider.overrideWith((ref) => null),
          weatherProvider.overrideWith((ref) async => null),
        ],
        child: const NightSleepApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// A pushed sub-page, rendered the way the router renders it: **no Scaffold**.
  ///
  /// This distinction is the whole point. An earlier version of these tests
  /// wrapped sub-pages in `Scaffold(body: page)` too, which quietly supplied the
  /// two things a pushed route has to bring itself — a background and a
  /// `Material` ancestor — so the tests passed while the real pages rendered on
  /// bare black with Flutter's yellow double-underline error text.
  Future<void> pumpRoute(
    WidgetTester tester,
    Widget page, {
    List<SleepEntry> entries = const [],
    List<Override> overrides = const [],
  }) {
    return pumpWithOverrides(tester, page,
        entries: entries, overrides: overrides);
  }

  /// 手动补录表单现在是**推入页**：保存走 `Navigator.pop`。
  ///
  /// 必须真的把它压在一个能 pop 的路由之上，否则保存分支会退到 `context.go('/')`
  /// （这里没有 GoRouter，会直接抛错），「保存后 pop 掉」这条断言也就无从谈起。
  Future<void> pumpLogPushed(
    WidgetTester tester, {
    List<SleepEntry> entries = const [],
  }) async {
    tester.view.physicalSize = const Size(430, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          sleepEntriesProvider.overrideWith((ref) => entries),
          settingsProvider.overrideWith(
            (ref) => Stream.value(settings()),
          ),
          activeSessionProvider.overrideWith((ref) => null),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: Center(child: Text('外壳'))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => const LogPage()));
    await tester.pumpAndSettle();
  }

  /// Guards the failure above: the text must be on a `Material`, not on the
  /// framework's "no Material ancestor" error style.
  void expectProperlyRendered(WidgetTester tester, String text) {
    final finder = find.text(text);
    expect(finder, findsWidgets, reason: '找不到「$text」');
    expect(
      DefaultTextStyle.of(tester.element(finder.first)).style.decoration,
      isNot(TextDecoration.underline),
      reason: '「$text」带有下划线，说明它落在了 Flutter 的无 Material 错误样式上',
    );
    expect(
      find.ancestor(of: finder.first, matching: find.byType(Material)),
      findsWidgets,
      reason: '「$text」缺少 Material 祖先，推入路由必须自己提供',
    );
  }

  /// 首页。`onStartSleep` 默认什么都不做——它的真实接线（推入会话页）在
  /// 「点「进入睡眠模式」只进页面，不写会话行」那条里走真实路由验证。
  Widget home({VoidCallback onStartSleep = _noop}) => HomePage(
        animateRing: false,
        onRingConsumed: () {},
        onOpenNoise: () {},
        onStartSleep: onStartSleep,
      );

  group('首页', () {
    testWidgets('手机有记录时顶部保留日期和星期，不重复系统时间', (tester) async {
      await pumpPage(
        tester,
        home(),
        entries: await demoEntries(),
        clock: DateTime(2026, 10, 25, 21, 8),
        surface: const Size(430, 932),
      );

      expect(find.byKey(const ValueKey('home-clock')), findsOneWidget);
      expect(find.text('21:08'), findsNothing);
      expect(find.text('10 月 25 日'), findsOneWidget);
      expect(find.text('周日'), findsOneWidget);
    });

    testWidgets('首页天气模块显示服务返回的实况', (tester) async {
      await pumpPage(
        tester,
        home(),
        entries: await demoEntries(),
        clock: DateTime(2026, 10, 25, 21, 8),
        surface: const Size(430, 932),
        weather: const WeatherSnapshot(
          city: '上海',
          temperature: 24.4,
          temperatureMax: 27,
          temperatureMin: 19,
          weatherCode: 1,
          weatherText: '多云',
          weatherEmoji: '⛅',
          isDay: false,
          windspeed: 12,
          humidity: 68,
        ),
      );

      expect(find.byKey(const ValueKey('home-weather')), findsOneWidget);
      expect(find.text('24°'), findsOneWidget);
      expect(find.text('多云'), findsOneWidget);
      expect(find.text('上海'), findsOneWidget);
      expect(find.byKey(const ValueKey('home-weather-icon')), findsOneWidget);
      expect(find.text('⛅'), findsNothing);
      for (final metric in ['最高 27°', '最低 19°', '湿度 68%']) {
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('home-comfort')),
                matching: find.text(metric)),
            findsOneWidget);
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('home-weather')),
                matching: find.text(metric)),
            findsNothing);
      }
      final weather =
          tester.getRect(find.byKey(const ValueKey('home-weather')));
      final score = tester.getRect(find.descendant(
        of: find.byType(SleepHeroCard),
        matching: find.text('82'),
      ));
      expect(weather.bottom, lessThan(score.top));
      expect(
          score.bottom,
          lessThan(tester
              .getTopLeft(find.byKey(const ValueKey('home-start-sleep')))
              .dy));
      expect(
          score.center.dy, closeTo(tester.getCenter(find.text('睡眠评分')).dy, 1));
    });

    testWidgets('天气可用时给出「今晚怎么睡」的结论，并能在详情里开始入睡', (tester) async {
      var started = 0;
      await pumpPage(
        tester,
        home(onStartSleep: () => started++),
        entries: await demoEntries(),
        clock: DateTime(2026, 10, 25, 21, 8),
        surface: const Size(430, 2600),
        weather: const WeatherSnapshot(
          city: '上海',
          temperature: 24.4,
          temperatureMax: 27,
          temperatureMin: 19,
          weatherCode: 1,
          weatherText: '多云',
          weatherEmoji: '⛅',
          isDay: false,
          windspeed: 12,
          humidity: 68,
        ),
      );

      // 19° 这一档：不用开空调、中等厚度被子、湿度 68% 睡前除湿。
      expect(find.byKey(const ValueKey('home-comfort')), findsOneWidget);
      expect(find.text('今晚怎么睡'), findsOneWidget);
      expect(find.text('不用开'), findsOneWidget);
      expect(find.text('中等厚度，4–5 斤'), findsOneWidget);
      expect(find.text('睡前除湿 1 小时'), findsOneWidget);

      final start = find.byKey(const ValueKey('home-start-sleep'));
      expect(
        tester.getTopLeft(start).dy,
        greaterThan(tester.getBottomLeft(find.text('最近一次睡眠')).dy),
      );
      expect(
        tester.getBottomLeft(start).dy,
        lessThan(tester.getTopLeft(find.text('睡眠阶段')).dy),
      );
      final card = find.byKey(const ValueKey('home-comfort'));
      expect(
          tester.getBottomLeft(start).dy, lessThan(tester.getTopLeft(card).dy));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();

      // 详情里每条都带依据，底部那颗按钮真的接到开始入睡。
      final sheet = find.byType(TonightComfortSheet);
      for (final item in ['不用开空调，盖中等厚度的被子', '最高 27°', '最低 19°', '湿度 68%']) {
        expect(find.descendant(of: sheet, matching: find.text(item)),
            findsOneWidget);
      }
      final topic = find.descendant(of: sheet, matching: find.text('被子'));
      final action =
          find.descendant(of: sheet, matching: find.text('中等厚度，4–5 斤'));
      final reason = find.textContaining('4–5 斤的中等厚度被子刚好');
      expect(
          tester.getTopLeft(topic).dy, lessThan(tester.getTopLeft(action).dy));
      expect(
          tester.getTopLeft(action).dy, lessThan(tester.getTopLeft(reason).dy));
      expect(find.textContaining('2–3 斤的薄被'), findsNothing);
      final comfortAction = find.byKey(const ValueKey('comfort-start-sleep'));
      expect(
        find.descendant(of: comfortAction, matching: find.text('进入睡眠模式')),
        findsOneWidget,
      );
      await tester.tap(comfortAction);
      await tester.pumpAndSettle();

      expect(started, 1);
      expect(find.byKey(const ValueKey('comfort-start-sleep')), findsNothing);
    });

    testWidgets('天气请求失败时隐藏天气卡和「今晚怎么睡」', (tester) async {
      await pumpPage(
        tester,
        home(),
        entries: await demoEntries(),
        clock: DateTime(2026, 10, 25, 21, 8),
        surface: const Size(430, 2600),
        loadWeather: () async => throw const WeatherServiceException(503),
      );

      expect(find.byKey(const ValueKey('home-weather')), findsNothing);
      expect(find.byKey(const ValueKey('home-comfort')), findsNothing);
      expect(find.text('21:08'), findsNothing);
    });

    testWidgets('宽屏在等待天气和定位失败时都只显示时间和日期', (tester) async {
      final request = Completer<WeatherSnapshot?>();
      await pumpPage(
        tester,
        home(),
        entries: await demoEntries(),
        clock: DateTime(2026, 10, 25, 21, 8),
        surface: const Size(1024, 1200),
        loadWeather: () => request.future,
      );

      expect(find.byKey(const ValueKey('home-weather')), findsNothing);
      expect(find.text('21:08'), findsOneWidget);
      request.completeError(const WeatherLocationRequired());
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('home-weather')), findsNothing);
      expect(find.text('位置未知'), findsNothing);
      expect(find.text('21:08'), findsOneWidget);
    });

    testWidgets('只有天气时仍显示温度和建议，省略城市名', (tester) async {
      await pumpPage(
        tester,
        Theme(data: AppTheme.dark(), child: home()),
        weather: const WeatherSnapshot(
          temperature: 24.4,
          temperatureMax: 27,
          temperatureMin: 19,
          weatherCode: 1,
          weatherText: '多云',
          weatherEmoji: '⛅',
          isDay: false,
          windspeed: 12,
        ),
      );

      expect(find.text('24°'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^多云，24 度')), findsOneWidget);
      final comfort = find.byKey(const ValueKey('home-comfort'));
      await tester.ensureVisible(comfort);
      await tester.tap(comfort);
      await tester.pumpAndSettle();
      expect(find.textContaining('多云 · '), findsOneWidget);
      expect(find.textContaining('null'), findsNothing);
      expect(find.textContaining('缺少湿度数据'), findsOneWidget);
      expect(find.text('空气'), findsNothing);
      await tester.tap(find.descendant(
          of: find.byType(TonightComfortSheet), matching: find.text('关闭')));
      await tester.pumpAndSettle();
      expect(find.byType(TonightComfortSheet), findsNothing);
    });

    testWidgets('宽屏顶部保留时间并展示天气', (tester) async {
      await pumpPage(
        tester,
        home(),
        entries: await demoEntries(),
        clock: DateTime(2026, 10, 25, 21, 8),
        surface: const Size(1024, 1200),
        weather: const WeatherSnapshot(
          city: '上海',
          temperature: 24.4,
          temperatureMax: 27,
          temperatureMin: 19,
          weatherCode: 1,
          weatherText: '多云',
          weatherEmoji: '⛅',
          isDay: false,
          windspeed: 12,
        ),
      );

      expect(find.byKey(const ValueKey('home-clock')), findsOneWidget);
      expect(find.byKey(const ValueKey('home-weather')), findsOneWidget);
      expect(find.text('21:08'), findsOneWidget);
      expect(find.text('24°'), findsOneWidget);
      expect(find.text('上海'), findsOneWidget);
    });

    testWidgets('窄屏将时间和天气上下排列且不溢出', (tester) async {
      await pumpPage(
        tester,
        home(),
        clock: DateTime(2026, 10, 25, 21, 8),
        surface: const Size(320, 932),
        weather: const WeatherSnapshot(
          city: '上海',
          temperature: 24.4,
          temperatureMax: 27,
          temperatureMin: 19,
          weatherCode: 1,
          weatherText: '多云',
          weatherEmoji: '⛅',
          isDay: false,
          windspeed: 12,
          humidity: 68,
        ),
      );

      expect(find.byKey(const ValueKey('home-clock')), findsOneWidget);
      expect(find.byKey(const ValueKey('home-weather')), findsOneWidget);
      expect(find.text('21:08'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (name, width, dark) in [
      ('窄屏浅色', 320.0, false),
      ('宽屏深色', 1024.0, true),
    ]) {
      testWidgets('$name 2 倍字号下首页内容可以换行', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpPage(
          tester,
          Theme(data: dark ? AppTheme.dark() : AppTheme.light(), child: home()),
          entries: await demoEntries(),
          clock: DateTime(2026, 10, 25, 21, 8),
          surface: Size(width, 2600),
          weather: const WeatherSnapshot(
            city: '上海市浦东新区',
            temperature: 24.4,
            temperatureMax: 27,
            temperatureMin: 19,
            weatherCode: 1,
            weatherText: '多云转小雨',
            weatherEmoji: '⛅',
            isDay: false,
            windspeed: 12,
            humidity: 68,
          ),
        );

        final time = find.byKey(const ValueKey('home-clock'));
        final weather = find.byKey(const ValueKey('home-weather'));
        final timeRect = tester.getRect(time);
        final weatherRect = tester.getRect(weather);
        if (width == 320) {
          expect(weatherRect.top, greaterThan(timeRect.bottom));
        } else {
          expect(weatherRect.overlaps(timeRect), isFalse);
        }
        expect(find.ancestor(of: time, matching: find.byType(FittedBox)),
            findsNothing);
        expect(tester.widget<Text>(find.text('上海市浦东新区')).maxLines, isNull);
        expect(tester.widget<Text>(find.text('睡前除湿 1 小时')).maxLines, isNull);
        expect(find.text('睡眠评分 82'), findsOneWidget);
        expect(find.byType(HomeRecordRow), findsWidgets);
        final more = find.ancestor(
          of: find.text('查看更多'),
          matching: find.byType(AppButton),
        );
        expect(
            tester.getRect(more).right,
            closeTo(
                tester.getRect(find.byType(HomeRecordRow).first).right, .01));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('首页最近记录仅列七条，查看更多进入全部数据', (tester) async {
      final entries = List.generate(9, _nightDaysAgo);
      await pumpRealApp(tester, entries: entries);

      final rows = tester.widgetList<HomeRecordRow>(find.byType(HomeRecordRow));
      expect(rows.map((row) => row.entry.id), entries.take(7).map((e) => e.id));

      final more = find.ancestor(
        of: find.text('查看更多'),
        matching: find.byType(AppButton),
      );
      expect(tester.getRect(more).right,
          closeTo(tester.getRect(find.byType(HomeRecordRow).first).right, .01));
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.byType(AllSleepDataPage), findsOneWidget);

      GoRouter.of(tester.element(find.byType(AllSleepDataPage))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('首页主按钮和辅助文字达到 4.5:1 的对比度', (tester) async {
      double contrast(Color foreground, Color background) {
        final a = foreground.computeLuminance();
        final b = background.computeLuminance();
        return a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
      }

      final entries = await demoEntries();
      for (final dark in [false, true]) {
        await pumpPage(
          tester,
          Theme(data: dark ? AppTheme.dark() : AppTheme.light(), child: home()),
          entries: entries,
          surface: const Size(1024, 2600),
        );
        final start = find.byKey(const ValueKey('home-start-sleep'));
        final fill = tester
            .widget<Container>(
              find
                  .descendant(of: start, matching: find.byType(Container))
                  .first,
            )
            .decoration! as BoxDecoration;
        final label = tester.widget<Text>(
          find.descendant(of: start, matching: find.text('进入睡眠模式')),
        );
        expect(contrast(label.style!.color!, fill.color!),
            greaterThanOrEqualTo(4.5));

        final average = find.text('最近 ${entries.take(7).length} 条平均时长');
        final surfaceColor = AppTokens.of(tester.element(average)).quietFill;
        final averageColor = tester.widget<Text>(average).style!.color!;
        expect(contrast(averageColor, surfaceColor), greaterThanOrEqualTo(4.5));
      }
    });

    testWidgets('手机首页雾层底边渐隐到页面底色', (tester) async {
      await pumpPage(
        tester,
        home(),
        entries: await demoEntries(),
        surface: const Size(430, 932),
      );

      final background = find.byKey(
        const ValueKey('home-header-background'),
      );
      final mask = find.ancestor(
        of: background,
        matching: find.byType(ShaderMask),
      );
      expect(mask, findsOneWidget);
      expect(tester.widget<ShaderMask>(mask).blendMode, BlendMode.dstIn);
    });

    for (final dark in [false, true]) {
      for (final wide in [false, true]) {
        testWidgets('${dark ? '深色' : '浅色'}${wide ? '宽屏' : '手机'}下拉背景与回弹',
            (tester) async {
          await pumpPage(
            tester,
            Theme(
              data: (dark ? AppTheme.dark() : AppTheme.light())
                  .copyWith(platform: TargetPlatform.iOS),
              child: Atmosphere(scenic: true, child: home()),
            ),
            entries: await demoEntries(),
            surface: Size(wide ? 1024 : 430, 932),
          );
          final scroll = find.byType(Scrollable).last;
          final background = find.byType(Atmosphere);
          final viewport = tester.getRect(background);
          expect(viewport, Rect.fromLTWH(0, 0, wide ? 1024 : 430, 932));
          final gesture = await tester.startGesture(tester.getCenter(scroll));
          await gesture.moveBy(const Offset(0, 300));
          await tester.pump();
          final position = tester.state<ScrollableState>(scroll).position;
          expect(position.pixels, lessThan(position.minScrollExtent));
          expect(tester.getRect(background), viewport);
          expect(tester.getTopLeft(find.byKey(const ValueKey('home-clock'))).dy,
              greaterThan(-position.pixels));
          await gesture.up();
          await tester.pump();
          await tester.pump(const Duration(seconds: 2));
          await tester.pump();
          expect(position.pixels, closeTo(position.minScrollExtent, 1));
          expect(tester.getRect(background), viewport);
          await tester.drag(scroll, const Offset(0, -250));
          await tester.pump(const Duration(seconds: 1));
          expect(tester.getRect(background), viewport);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('空状态引导用户记录第一晚', (tester) async {
      await pumpPage(tester, home());

      expect(find.text('夜深'), findsOneWidget);
      expect(find.text('还没有睡眠记录'), findsOneWidget);
      expect(find.text('进入睡眠模式'), findsOneWidget);
      // Nothing fabricated without data.
      expect(find.text('最近一次睡眠'), findsNothing);
      expect(find.text('暂无记录'), findsOneWidget);
      expect(find.textContaining('正在显示演示数据'), findsNothing);
    });

    testWidgets('有数据时渲染睡眠盘、时长与阶段图例', (tester) async {
      final entries = await demoEntries();
      await pumpPage(tester, home(), entries: entries);

      expect(find.text('最近一次睡眠'), findsOneWidget);
      expect(
          find.byWidgetPredicate((widget) =>
              widget is Pressable &&
              widget.semanticLabel == '查看 ${entries.first.dateLabel} 的睡眠详情'),
          findsOneWidget);
      expect(find.text('最近记录'), findsOneWidget);
      // 8h05m on the newest demo night.
      expect(find.text('8'), findsWidgets);
      expect(find.text('5'), findsWidgets);
      final hero = find.byType(SleepHeroCard);
      for (final label in ['8', '5', '${entries.first.bedtimeLabel} 入睡']) {
        final text = tester.widget<Text>(
          find.descendant(of: hero, matching: find.text(label)),
        );
        expect(text.style?.fontFamily, AppTheme.sleepDigits);
      }
      final score = tester.widget<Text>(
        find.descendant(of: hero, matching: find.text('82')),
      );
      expect(score.style?.fontFamily, AppTheme.sleepDigits);
      // Hypnogram legend uses the design's stage labels.
      expect(find.text('深睡'), findsWidgets);
      expect(find.text('浅睡'), findsWidgets);
      expect(find.text('REM'), findsWidgets);
    });

    testWidgets('旧记录显示实际日期，时长比较只引用已有样本', (tester) async {
      final latest = _nightDaysAgo(5);
      await pumpPage(
        tester,
        home(),
        clock: DateTime(2026, 10, 15, 20),
        entries: [latest, _nightDaysAgo(12)],
      );

      expect(find.text('最近一次睡眠'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(SleepHeroCard),
              matching: find.text(latest.shortDateLabel)),
          findsOneWidget);
      expect(find.text('与上一次基本持平'), findsOneWidget);
      expect(find.text('最近 2 条平均时长'), findsOneWidget);
      expect(find.text('昨夜睡眠'), findsNothing);
      expect(find.text('睡眠良好'), findsNothing);
    });

    testWidgets('短时睡眠省略零小时，未测量的阶段和声音不占首页', (tester) async {
      await SleepRepository(database).save(
        id: 'manual-1',
        startAtUtc: DateTime(2026, 9, 27, 6, 40).toUtc(),
        endAtUtc: DateTime(2026, 9, 27, 7, 0).toUtc(),
        timeZoneId: 'UTC',
        quality: SleepQuality.good,
        notes: '',
        events: LoggedEvents.none,
      );
      final entries = await SleepRepository(database).loadAll();
      await pumpPage(tester, home(), entries: entries);

      expect(find.text('最近一次睡眠'), findsOneWidget);
      expect(find.text('20'), findsWidgets);
      expect(find.text('分钟'), findsOneWidget);
      expect(find.text('小时'), findsNothing);
      expect(find.text('睡眠阶段'), findsNothing);
      expect(find.textContaining('无声音片段'), findsNothing);
      expect(find.textContaining('全程安静'), findsNothing,
          reason: '不许再下那个没有依据的「安静」结论');
    });

    testWidgets('首页展示样例时不重复显示来源提示', (tester) async {
      await pumpPage(tester, home(), entries: await demoEntries());
      expect(find.textContaining('正在显示演示数据'), findsNothing);
    });

    testWidgets('没有会话时主按钮是「进入睡眠模式」', (tester) async {
      await pumpPage(tester, home(), activeSession: null);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('home-start-sleep')),
          matching: find.text('进入睡眠模式'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('空摘要下方只有一个可操作的睡眠入口', (tester) async {
      await pumpPage(tester, home(), activeSession: null);

      final emptySummary = find.byKey(const ValueKey('home-first-night'));
      final action = find.text('进入睡眠模式');
      expect(action, findsOneWidget);
      expect(
        tester.getTopLeft(action).dy,
        greaterThan(tester.getBottomLeft(emptySummary).dy),
      );
      expect(
          find.descendant(of: emptySummary, matching: find.byType(Pressable)),
          findsNothing);
    });

    testWidgets('有会话时同一位置显示「返回睡眠会话」', (tester) async {
      final start = DateTime(2026, 8, 30, 23, 14);
      await pumpPage(
        tester,
        home(),
        entries: await demoEntries(),
        surface: const Size(1024, 2600),
        activeSession: SleepSession(
          startAtUtc: start.toUtc(),
          timeZoneId: 'UTC',
          wakeMinutes: 7 * 60,
          alarmEnabled: false,
          createdAtUtc: start.toUtc(),
        ),
        clock: start.add(const Duration(hours: 3, minutes: 42)),
      );

      expect(find.text('返回睡眠会话'), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text('返回睡眠会话')).dy,
        lessThan(tester.getTopLeft(find.text('睡眠阶段')).dy),
      );
      // 收紧过：只断言「已睡」二字的话，时长算错也照样通过；这里钉住具体读数。
      expect(find.text('已睡 3h 42m'), findsOneWidget);
      expect(find.text('进入睡眠模式'), findsNothing, reason: '会话在跑时不该再给开始按钮');
    });

    testWidgets('助眠音效小卡片的箭头按整张卡片垂直居中', (tester) async {
      await pumpPage(tester, home(), entries: await demoEntries());

      final card = tester.getRect(
        find.byKey(const ValueKey('home-noise-card')),
      );
      final arrow = tester.getRect(
        find.byKey(const ValueKey('home-noise-chevron')),
      );
      expect(
        arrow.center.dy,
        moreOrLessEquals(card.center.dy, epsilon: 1),
        reason: '箭头没有按卡片整体高度居中',
      );
    });

    /// v3.3 起首页那颗按钮**只进页面**：记录起点在页内那颗「开始睡眠」上，所以
    /// 「点进来看一眼又退出」不该留下一段并不存在的睡眠。走真实路由，顺带覆盖
    /// `app.dart` 里注册的 `path: 'sleep/session'`。
    testWidgets('点「进入睡眠模式」只进页面，不写会话行', (tester) async {
      // 会话页的夜景是 60 秒循环动画，开着它 `pumpAndSettle()` 会 timed out（已实测）。
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await pumpRealApp(tester);

      await tester.tap(find.text('进入睡眠模式'));
      await tester.pumpAndSettle();

      expect(find.text('准备好休息了吗？'), findsOneWidget, reason: '进的是入睡前那一屏');
      expect(
        await database.activeSession(),
        isNull,
        reason: '进页面不许写会话行——写库的是页内的「开始睡眠」',
      );

      // 收起回首页，库里依然什么都没有。
      await tester.tap(find.text('收起'));
      await tester.pumpAndSettle();

      expect(find.text('夜深'), findsOneWidget);
      expect(await database.activeSession(), isNull);
    });
  });

  group('记录页', () {
    testWidgets('表单分组齐全', (tester) async {
      await pumpPage(tester, const LogPage());

      expect(find.text('手动补录'), findsOneWidget, reason: '作为推入页应自带标题');
      expect(find.text('今天睡得怎么样？'), findsNothing, reason: 'Tab 版的页头已删除');
      expect(find.text('入睡时间'), findsOneWidget);
      expect(find.text('起床时间'), findsOneWidget);
      expect(find.text('睡眠质量'), findsOneWidget);
      expect(find.text('睡眠事件'), findsOneWidget);
      expect(find.text('备注'), findsOneWidget);
    });

    testWidgets('手动补录复用回顾页的事件胶囊并写回多选事件', (tester) async {
      await pumpLogPushed(tester);

      expect(find.byType(SleepEventPicker), findsOneWidget);
      expect(find.byKey(const ValueKey('log-event-calm')), findsOneWidget);
      final save = tester.getRect(find.widgetWithText(AppButton, '保存记录'));
      final notes = tester.getRect(find.byType(TextField));
      expect(save.left, closeTo(notes.left, 1));
      expect(save.right, closeTo(notes.right, 1));
      expect(save.height, greaterThanOrEqualTo(NativeLayout.button));
      expect(
          tester.getCenter(find.text('保存记录')).dx, closeTo(save.center.dx, 1));

      await tester.tap(find.text('打鼾'));
      await tester.pump();
      await tester.tap(find.text('说梦话'));
      await tester.pump();

      final picker = tester.widget<SleepEventPicker>(
        find.byType(SleepEventPicker),
      );
      expect(picker.events.snore, isTrue);
      expect(picker.events.talk, isTrue);

      await tester.tap(find.text('保存记录'));
      await tester.pumpAndSettle();

      final saved = (await SleepRepository(database).loadAll()).single;
      expect(saved.loggedEvents.snore, isTrue);
      expect(saved.loggedEvents.talk, isTrue);
    });

    testWidgets('时长由起止时间派生并给出充足度提示', (tester) async {
      await pumpPage(tester, const LogPage());
      // Defaults 23:00 → 07:00.
      expect(find.text('睡眠充足'), findsOneWidget);
    });

    testWidgets('未选质量保存时，记录没有评分', (tester) async {
      await pumpLogPushed(tester);

      // 表单初始无选中：没碰质量就保存，记录**没有**评分。
      // v3.34 起未选时不摆占位符（规格 §3.3），所以这里断的是控件自身的值。
      final choice = tester.widget<QualityChoice>(find.byType(QualityChoice));
      expect(choice.value, isNull, reason: '表单初始一个药丸都不该选中');
      expect(find.text('未评分'), findsNothing, reason: '不摆占位符');

      await tester.tap(find.text('保存记录'));
      await tester.pumpAndSettle();

      // 保存后 pop 掉这一页，不再有任何「切回首页 Tab」或「2 秒后重置」的副作用。
      expect(find.text('保存记录'), findsNothing, reason: '保存后应离开补录页');
      expect(find.text('外壳'), findsOneWidget, reason: '应回到推入页下面的路由');

      final saved = await SleepRepository(database).loadAll();
      expect(saved, hasLength(1));
      expect(saved.single.quality, isNull, reason: '未选星级就不该写质量');
      expect(saved.single.durationHours, closeTo(8, 0.001));
      // 没有质量就没有分：不是喂个占位值给 estimateScore 拿半截分数冒充。
      expect(saved.single.scoreSource, ScoreSource.none);
      expect(saved.single.score, isNull);
      expect(saved.single.estimatedSummary, isNull);
      // 手写记录没有测量数据，不得声称有阶段或音频。
      expect(saved.single.hasStages, isFalse);
      expect(saved.single.hasSoundEvents, isFalse);
    });

    testWidgets('点第 4 档再保存，质量是「良好」并按它估算', (tester) async {
      // `ensureSemantics` 必须在用例体内释放：绑定会在 tearDown 里检查。
      final semantics = tester.ensureSemantics();
      await pumpLogPushed(tester);

      await tester.tap(find.bySemanticsLabel('睡眠质量 良好'));
      await tester.pump();

      await tester.tap(find.text('保存记录'));
      await tester.pumpAndSettle();

      expect(find.text('外壳'), findsOneWidget, reason: '保存后应 pop 回下面的路由');

      final saved = await SleepRepository(database).loadAll();
      expect(saved, hasLength(1));
      expect(saved.single.quality, SleepQuality.good);
      // 8h + 良好 + 无事件 → 45 + 26.25 + 20 = 91.25 → 91。
      expect(saved.single.scoreSource, ScoreSource.onDeviceEstimate);
      expect(saved.single.isEstimated, isTrue);
      expect(saved.single.score, 91);
      semantics.dispose();
    });
  });

  group('手动补录页', () {
    testWidgets('作为推入页渲染时自带 Material 祖先与标题', (tester) async {
      // 推入路由什么都继承不到：没有 Scaffold、没有 Material、没有背景、没有
      // 留白。这一页必须自己带齐，否则文字会落到 Flutter 的黄色双下划线错误样式。
      // `pumpRoute` 不套 Scaffold，正是为了暴露这类问题。
      await pumpRoute(tester, const LogPage());

      expectProperlyRendered(tester, '睡眠质量');
      expectProperlyRendered(tester, '手动补录');
    });

    testWidgets('回顾页底部的入口真的落在 /log/new 上', (tester) async {
      // 这条走真实路由：Tab 入口 → `/log/new` → 手动补录页。app.dart 里那条
      // 路由一旦缺失，用户看到的就是 go_router 的 Page Not Found。
      await pumpRealApp(tester, entries: const []);

      await tester.tap(find.text('回顾'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('手动补录某一晚'));
      await tester.pumpAndSettle();

      expect(find.text('手动补录'), findsOneWidget, reason: '应落在手动补录页');
      expect(find.text('Page Not Found'), findsNothing,
          reason: '/log/new 必须注册');
    });
  });

  testWidgets('首页之外的主页面顶部只保留大标题', (tester) async {
    final entry = _nightDaysAgo(0);

    await pumpPage(tester, const ReviewPage(), entries: [entry]);
    expect(find.text('睡眠回顾'), findsOneWidget);
    expect(find.text('回顾'), findsNothing);

    await pumpPage(tester, const StatsPage(), entries: [entry]);
    expect(find.text('统计'), findsOneWidget);
    expect(find.text('睡眠统计'), findsNothing);

    await pumpPage(tester, const SettingsPage(), entries: [entry]);
    expect(find.text('设置'), findsOneWidget);
    expect(find.text('偏好设置'), findsNothing);
  });

  group('图标颜色', () {
    test('SVG 用调用方给的颜色，不会退化成黑色', () {
      final svg = AppIcons.svgFor('<path d="M4 7h16"/>',
          color: const Color(0xFF5AC8FA), strokeWidth: 1.5);

      expect(svg, contains('#5ac8fa'), reason: '颜色没写进 stroke');
      expect(svg, isNot(contains('#000000')),
          reason: '出现了黑色——这正是深色模式下图标看不见的原因');
    });

    test('currentColor 会被文本替换掉，不留字面量', () {
      // flutter_svg 不解析 currentColor，留着它这些图形会被画成黑色。
      final svg = AppIcons.svgFor('<path fill="currentColor" d="M1 1"/>',
          color: const Color(0xFFFFFFFF));
      expect(svg, isNot(contains('currentColor')));
    });

    test('漏传颜色直接断言失败，而不是静默画成黑色', () {
      expect(
        () => AppIcons.glyph('<path d="M4 7h16"/>'),
        throwsA(isA<AssertionError>()),
        reason: '兜底必须是「炸」，不能是「画黑」',
      );
    });

    testWidgets('记录页的事件图标在渲染时不会触发漏传颜色的断言', (tester) async {
      // 这个用例的护栏作用来自上一条断言：任何一处调用点忘了传 color，
      // 构建这一页就会抛 AssertionError，而不是安静地渲染成黑图标。
      await pumpPage(tester, const LogPage());
      for (final label in ['打鼾', '说梦话', '辗转难眠', '噩梦']) {
        expect(find.text(label), findsOneWidget, reason: '找不到事件「$label」');
      }
    });
  });

  group('统计页', () {
    testWidgets('空数据不显示虚假趋势', (tester) async {
      await pumpPage(tester, const StatsPage());

      expect(find.text('统计'), findsOneWidget);
      expect(find.text('暂无统计数据'), findsOneWidget);
      expect(find.text('每日睡眠时长'), findsNothing);
    });

    testWidgets('有数据时渲染目标线、汇总与时间范围', (tester) async {
      await pumpPage(tester, const StatsPage(), entries: await demoEntries());

      expect(find.text('每日睡眠时长'), findsOneWidget);
      expect(find.textContaining('柱高代表时长'), findsNothing);
      expect(find.text('目标 7h'), findsOneWidget, reason: 'y 轴目标刻度');
      expect(find.text('平均时长'), findsOneWidget);
      expect(find.text('达标天数'), findsOneWidget);
      expect(find.text('记录夜数'), findsOneWidget);
      expect(find.text('打鼾夜数'), findsOneWidget);
      expect(find.text('梦话夜数'), findsOneWidget);
      expect(find.text('7天'), findsOneWidget);
      expect(find.text('14天'), findsOneWidget);
      expect(find.text('30天'), findsOneWidget);
    });

    testWidgets('手机和宽屏在深浅主题下均对齐页头并可点选摘要', (tester) async {
      final entries = [for (var i = 0; i < 7; i++) _nightDaysAgo(i)];
      for (final width in [390.0, 1024.0]) {
        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          await pumpPage(
              tester, Theme(data: theme, child: StatsPage(key: UniqueKey())),
              entries: entries, surface: Size(width, 900));
          final title = tester.getRect(find.text('统计'));
          final action = tester.getRect(find.widgetWithText(AppButton, '全部数据'));
          final period = tester.getRect(find.ancestor(
            of: find.text('7天'),
            matching:
                find.byWidgetPredicate((widget) => widget is SegmentedControl),
          ));
          expect(action.right, closeTo(width - title.left, 1));
          expect(action.center.dy, closeTo(title.center.dy, 1));
          expect(period.left, closeTo(title.left, 1));
          expect(period.right, closeTo(action.right, 1));
          expect(find.textContaining('质量良好'), findsNothing);
          final other = tester.widget<AnimatedContainer>(find.descendant(
            of: find.byKey(statsDurationBarKey('r1')),
            matching: find.byType(AnimatedContainer),
          ));
          final fill = (other.decoration! as BoxDecoration).color!;
          expect(fill.b, greaterThan(fill.g));
          expect(fill.g, greaterThan(fill.r));
          await tester.tap(find.byKey(statsDurationBarKey('r0')));
          await tester.pumpAndSettle();
          final bar = find.descendant(
            of: find.byKey(statsDurationBarKey('r0')),
            matching: find.byType(AnimatedContainer),
          );
          expect(
              tester.getRect(find.byKey(statsSelectedDurationLabelKey)).bottom,
              lessThan(tester.getRect(bar).top));
          expect(find.text('质量良好 · 打鼾 · 梦话'), findsOneWidget);
          final detail = find.widgetWithText(
            AppButton,
            '查看 ${entries.first.dateLabel.substring(5)} 详情',
          );
          expect(
              tester.widget<AppButton>(detail).variant, AppButtonVariant.tonal);
          final footer =
              find.ancestor(of: detail, matching: find.byType(OverflowBar));
          expect(tester.getRect(detail).right, tester.getRect(footer).right);
          await tester.tap(detail);
          await tester.pumpAndSettle();
          expect(find.text('睡眠详情'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.byKey(const ValueKey('sleep-detail-back')));
          await tester.pumpAndSettle();
          expect(find.text('睡眠详情'), findsNothing);
        }
      }
    });

    testWidgets('演示洞察被呈现并附免责声明', (tester) async {
      await pumpPage(tester, const StatsPage(), entries: await demoEntries());

      expect(find.text('本周睡眠评分'), findsOneWidget);
      expect(
          tester.widget<Text>(find.text('/100')).style?.fontFamily, 'DINCond');
      expect(find.textContaining('不构成医疗建议'), findsWidgets);
      expect(find.text('梦话记录'), findsOneWidget);
    });

    testWidgets('小屏和横屏大字号下图表可选且减少动效', (tester) async {
      for (final size in [
        const Size(375, 812),
        const Size(812, 375),
        const Size(1194, 834)
      ]) {
        await pumpPage(
            tester,
            Builder(
                builder: (context) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                          disableAnimations: true,
                          textScaler: const TextScaler.linear(3.2)),
                      child: StatsPage(key: UniqueKey()),
                    )),
            surface: size,
            entries: [for (var i = 0; i < 7; i++) _nightDaysAgo(i)]);
        final bar = find.byKey(statsDurationBarKey('r1'));
        await tester.scrollUntilVisible(bar, 160,
            scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
        await tester.tap(bar);
        await tester.pumpAndSettle();
        final label = find.descendant(
            of: find.byKey(statsSelectedDurationLabelKey),
            matching: find.byType(AnimatedPositioned));
        expect(
            tester.widget<AnimatedPositioned>(label).duration, Duration.zero);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('14 天与 30 天在手机宽度上不溢出', (tester) async {
      // 用户报的「14 天 / 30 天时柱状列表有异常布局提示」。夹具给满 30 晚，
      // 视口用手机宽度（此前那几条用的是 430×2600 的画布，柱子再挤也不会露馅）。
      final entries = [
        for (var i = 0; i < 30; i++) _nightDaysAgo(i),
      ];

      await pumpPage(tester, const StatsPage(),
          entries: entries, surface: const Size(390, 844));
      expect(tester.takeException(), isNull, reason: '7 天就溢出的话，先记在这里');

      for (final label in ['14天', '30天']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$label 有溢出');
      }

      // 30 天视图最右一根柱子只有约 7px 宽。选中徽标必须夹在图表内，
      // 不能再靠柱位向两侧扩张而被卡片圆角裁掉。
      final chartStack = tester.widget<Stack>(
        find.byKey(statsDurationChartKey),
      );
      expect(chartStack.clipBehavior, Clip.none, reason: '首尾柱标签不能被绘图区裁切');

      await tester.tap(find.byKey(statsDurationBarKey('r29')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '最左柱的选中态不能溢出或遮挡');

      await tester.tap(find.byKey(statsDurationBarKey('r0')));
      await tester.pumpAndSettle();
      expect(find.byKey(statsSelectedDurationLabelKey), findsOneWidget);
      final selectedBar = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byKey(statsDurationBarKey('r0')),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final decoration = selectedBar.decoration! as BoxDecoration;
      expect(decoration.color, AppTokens.light.durationBarPalette[4]);
      expect(decoration.border, isNull);
      expect(selectedBar.child, isNotNull);
      expect(
        find.descendant(
          of: find.byKey(statsSelectedDurationLabelKey),
          matching: find.byType(DecoratedBox),
        ),
        findsNothing,
        reason: '柱顶数值不再使用背景或边框',
      );
      expect(tester.takeException(), isNull, reason: '最右柱的选中态不能溢出或遮挡');
    });

    testWidgets('空库时右上角没有「全部数据」入口', (tester) async {
      await pumpPage(tester, const StatsPage());
      expect(find.text('全部数据'), findsNothing,
          reason: '一条记录都没有时它通向一个只能显示空状态的地方');
    });

    testWidgets('有记录时右上角有「全部数据」入口', (tester) async {
      await pumpPage(tester, const StatsPage(), entries: await demoEntries());
      expect(find.text('全部数据'), findsOneWidget);
    });

    testWidgets('右上角入口进全部睡眠数据页，返回后仍在统计页', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(database),
            settingsProvider.overrideWith((ref) => Stream.value(settings())),
            sleepEntriesProvider.overrideWith((ref) => demoEntries()),
            activeTabProvider.overrideWith((ref) => AppTab.stats),
            activeSessionProvider.overrideWith((ref) => null),
          ],
          child: const NightSleepApp(),
        ),
      );
      await tester.pumpAndSettle();
      // 应用路由是共享实例，前一个路由测试可能仍停在别的页面。
      final router = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig! as GoRouter;
      router.go('/');
      await tester.pumpAndSettle();

      await tester.tap(find.text('全部数据'));
      await tester.pumpAndSettle();

      expect(find.byType(AllSleepDataPage), findsOneWidget);
      expect(find.byType(AppShell), findsNothing, reason: '二级页要盖住标签条');
      // 返回键只有图标，没有文字标签——按控件认，不按文字认。
      await tester.tap(find.byKey(const ValueKey('subpage-back')));
      await tester.pumpAndSettle();
      expect(find.byType(StatsPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('设置页', () {
    testWidgets('天气重试期间用加载状态替换上一次失败', (tester) async {
      final location = _FakeDeviceLocation(const DeviceLocationFix(
        LocationFix(latitude: 31.23, longitude: 121.47),
      ));
      var request = Completer<WeatherSnapshot?>();
      await pumpPage(
        tester,
        const SettingsPage(),
        loadWeather: () => request.future,
        overrides: [deviceLocationProvider.overrideWithValue(location)],
      );

      await tester.tap(find.text('天气定位'));
      await tester.pumpAndSettle();
      expect(find.text('正在加载天气'), findsOneWidget);

      request.completeError(const WeatherServiceException(503));
      await tester.pumpAndSettle();
      expect(find.text('天气不可用'), findsOneWidget);

      request = Completer<WeatherSnapshot?>();
      await tester.tap(find.text('天气不可用'));
      await tester.pumpAndSettle();
      expect(find.text('正在加载天气'), findsOneWidget);
      expect(find.text('天气不可用'), findsNothing);

      request.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('服务未配置'), findsOneWidget);
    });

    testWidgets('天气定位由用户主动授权，永久拒绝后可以打开系统设置', (tester) async {
      final location = _FakeDeviceLocation(
        const DeviceLocationMiss(DeviceLocationFailure.permissionDeniedForever),
      );
      await pumpPage(
        tester,
        const SettingsPage(),
        overrides: [deviceLocationProvider.overrideWithValue(location)],
      );

      final row = find.text('天气定位');
      expect(row, findsOneWidget);
      expect(location.permissionRequests, 0);
      await tester.tap(row);
      await tester.pumpAndSettle();

      expect(location.permissionRequests, 1);
      expect(find.text('权限已关闭'), findsOneWidget);
      expect(location.appSettingsOpens, 0);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(location.appSettingsOpens, 1);
    });

    testWidgets('关于入口打开应用信息页，返回后仍在设置页', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(database),
            settingsProvider.overrideWith((ref) => Stream.value(settings())),
            sleepEntriesProvider.overrideWith((ref) => const []),
            activeTabProvider.overrideWith((ref) => AppTab.settings),
            activeSessionProvider.overrideWith((ref) => null),
          ],
          child: const NightSleepApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig! as GoRouter;
      router.go('/');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('夜深'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('夜深'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('夜深'));
      await tester.pumpAndSettle();
      expect(find.byType(AboutPage), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(find.text('关于夜深'), findsOneWidget);
      expect(find.text('0.1.0'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('subpage-back')));
      await tester.pumpAndSettle();
      expect(find.byType(AboutPage), findsNothing);
      expect(find.byType(SettingsPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('罗盘入口打开二级页，返回后仍在设置页', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(database),
            settingsProvider.overrideWith((ref) => Stream.value(settings())),
            sleepEntriesProvider.overrideWith((ref) => const []),
            activeTabProvider.overrideWith((ref) => AppTab.settings),
            activeSessionProvider.overrideWith((ref) => null),
          ],
          child: const NightSleepApp(),
        ),
      );
      await tester.pumpAndSettle();
      // 应用路由是共享实例，前一个路由测试可能仍停在手动补录页。
      final router = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig! as GoRouter;
      router.go('/');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('罗盘'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('罗盘'));
      await tester.pumpAndSettle();
      expect(find.byType(CompassPage), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(find.text('天池罗盘'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('subpage-back')));
      await tester.pumpAndSettle();
      expect(find.byType(CompassPage), findsNothing);
      expect(find.byType(SettingsPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('根页只剩三段导航行，控件都收进了二级页', (tester) async {
      await pumpPage(tester, const SettingsPage());

      expect(find.text('常用'), findsOneWidget);
      expect(find.text('数据与智能'), findsOneWidget);
      expect(find.text('数据与隐私'), findsOneWidget);
      expect(find.text('关于'), findsOneWidget);

      for (final label in [
        '外观',
        '睡眠设置',
        '罗盘',
        '睡眠数据导入',
        '睡眠洞察',
        '睡眠数据管理',
        '清除缓存',
      ]) {
        expect(find.text(label), findsOneWidget, reason: '根页少了「$label」这一行');
      }

      // 控件**不在**根页上：外观与睡眠目标既然收进了二级页，根页就不该再出现
      // 它们，否则同一条设置在两个层级各有一份可改的入口。
      expect(find.text('外观模式'), findsNothing);
      expect(find.text('睡眠目标'), findsNothing);
      expect(find.text('就寝提醒'), findsNothing);
      expect(find.text('起床提醒'), findsNothing);
      expect(find.text('夜间声音录制'), findsNothing);
      expect(find.text('从备份恢复'), findsNothing);
      expect(find.text('删除全部本地数据'), findsNothing);
      expect(find.text('演示数据'), findsNothing);
      for (final label in [
        '使用手机传感器判断当前方位',
        '小米手环睡眠数据',
        '备份、恢复与本地数据管理',
        '查看与导出埋点数据',
        '睡眠记录与分析',
      ]) {
        expect(find.text(label), findsNothing);
      }
      for (final (label, status) in [
        ('外观', '跟随系统'),
        ('睡眠设置', '8 小时'),
        ('睡眠洞察', '未配置'),
      ]) {
        final labelRect = tester.getRect(find.text(label));
        final statusRect = tester.getRect(find.text(status));
        expect(statusRect.left, greaterThan(labelRect.right));
        expect(statusRect.center.dy, closeTo(labelRect.center.dy, 1));
      }
    });

    testWidgets('窄屏半小时目标与缓存读数完整显示，按压首行不缩放', (tester) async {
      await pumpPage(tester, const SettingsPage(),
          appSettings: settings(goalMinutes: 630),
          overrides: [
            appCacheProvider.overrideWithValue(_FakeAppCache(bytes: 795340))
          ],
          surface: const Size(320, 950));
      for (final label in ['10.5 小时', '777 KB', '未配置']) {
        final text = tester.renderObject<RenderParagraph>(find.text(label));
        expect(text.didExceedMaxLines, isFalse);
      }
      final title = find.text('外观');
      final before = tester.getRect(title);
      final finger = await tester.startGesture(before.center);
      await tester.pump(const Duration(milliseconds: 180));
      expect(tester.getRect(title), before);
      final row =
          find.ancestor(of: title, matching: find.byType(Pressable)).first;
      expect(tester.widget<Pressable>(row).feedbackRadius, BorderRadius.zero);
      await finger.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('窄屏深色大字与宽屏浅色均保留右侧状态', (tester) async {
      for (final (width, theme) in [
        (320.0, AppTheme.dark()),
        (1024.0, AppTheme.light()),
      ]) {
        await pumpPage(
          tester,
          Theme(
            data: theme,
            child: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.5),
                ),
                child: const SettingsPage(),
              ),
            ),
          ),
          surface: Size(width, 844),
        );
        final title = tester.getRect(find.text('外观'));
        final status = tester.getRect(find.text('跟随系统'));
        final row = find
            .ancestor(of: find.text('外观'), matching: find.byType(IosListItem))
            .first;
        final arrow =
            find.descendant(of: row, matching: find.byType(SvgPicture)).last;
        expect(tester.getSize(arrow).height, greaterThanOrEqualTo(22));
        expect(tester.getRect(arrow).left, greaterThan(status.right));
        expect(status.left, greaterThan(title.right));
        expect(status.center.dy, closeTo(title.center.dy, 1));
        expect(status.right, lessThan(width));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('清除缓存显示真实占用，清完变成「暂无缓存」', (tester) async {
      final cache = _FakeAppCache(bytes: 7 * 1024 * 1024);
      await pumpPage(
        tester,
        const SettingsPage(),
        overrides: [appCacheProvider.overrideWithValue(cache)],
      );

      expect(find.text('清除缓存'), findsOneWidget);
      expect(find.textContaining('7 MB'), findsOneWidget);

      await tester.tap(find.text('清除缓存'));
      await tester.pumpAndSettle();

      // **v3.10 起先过二次确认**：没点「清除」之前一个文件都不许删。
      expect(
        find.byKey(const ValueKey('confirm-dialog-surface')),
        findsOneWidget,
        reason: '清除缓存是不可撤销的删除，必须先弹确认',
      );
      expect(cache.cleared, isFalse, reason: '弹窗还没确认，什么都不该删');

      await tester.tap(find.text('清除'));
      await tester.pumpAndSettle();

      expect(cache.cleared, isTrue);
      // 清除结果必须落在这一行上：提示条挂在 AppScaffold，而这里只挂了页面本身，
      // 断言「清完之后这一行不再谎报占用」才是这条用例真正要守的东西。
      expect(find.text('暂无缓存'), findsOneWidget);
      expect(find.textContaining('7 MB'), findsNothing);
    });

    testWidgets('清除缓存：取消（或点蒙层）之后一个文件都不删', (tester) async {
      final cache = _FakeAppCache(bytes: 7 * 1024 * 1024);
      await pumpPage(
        tester,
        const SettingsPage(),
        overrides: [appCacheProvider.overrideWithValue(cache)],
      );

      await tester.tap(find.text('清除缓存'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();

      expect(cache.cleared, isFalse, reason: '点了取消还删，等于没有这道闸');
      expect(
        find.textContaining('7 MB'),
        findsOneWidget,
        reason: '取消之后占用读数必须原样留着',
      );

      // 点蒙层同样算取消（与另外四处确认弹窗一致）。
      await tester.tap(find.text('清除缓存'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(cache.cleared, isFalse);
      expect(
          find.byKey(const ValueKey('confirm-dialog-surface')), findsNothing);
    });

    testWidgets('读不到占用时如实说读不到，不编一个 0 B', (tester) async {
      await pumpPage(
        tester,
        const SettingsPage(),
        overrides: [
          appCacheProvider.overrideWithValue(_FakeAppCache(fails: true)),
        ],
      );

      expect(find.text('暂时读不到占用'), findsOneWidget);
      expect(find.text('暂无缓存'), findsNothing);
    });

    testWidgets('睡眠洞察在右侧显示密钥未填写', (tester) async {
      await pumpPage(tester, const SettingsPage());

      expect(find.text('未配置'), findsOneWidget);
    });

    testWidgets('填好密钥后更新睡眠洞察的状态', (tester) async {
      await pumpPage(
        tester,
        const SettingsPage(),
        overrides: [
          insightApiKeyProvider
              .overrideWith(() => _FrozenInsightKey('sk-test')),
        ],
      );

      expect(find.text('已配置'), findsOneWidget);
      expect(find.text('未配置'), findsNothing);
    });

    testWidgets('版本号取自构建信息而不是写死的常量', (tester) async {
      await pumpPage(tester, const SettingsPage());

      // `setMockInitialValues` 直接填 `PackageInfo` 的静态缓存，测试不必
      // 走平台通道（测试环境里那条通道没有实现）。
      expect(find.text('夜深'), findsOneWidget);
      expect(find.text('0.1.0'), findsOneWidget);
      expect(find.text('v2.0.0'), findsNothing, reason: '版本号又退回写死的常量了');
    });

    testWidgets('删除全部数据前要求二次确认', (tester) async {
      await pumpRoute(tester, const ExportPage());

      await tester.tap(find.text('删除全部本地数据'));
      await tester.pumpAndSettle();

      expect(find.text('删除全部本地数据？'), findsOneWidget);
      // Cancelling must leave the data alone.
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('删除全部本地数据'), findsOneWidget);
    });

    testWidgets('危险操作行用垃圾桶图标并套了 danger 底板', (tester) async {
      await pumpRoute(tester, const ExportPage());

      final row = find.ancestor(
        of: find.text('删除全部本地数据'),
        matching: find.byType(IosListItem),
      );
      expect(row, findsOneWidget, reason: '找不到「删除全部本地数据」那一行');
      // 这一行此前是**裸图标**，而同页其它行都有底板——补底板是本任务的一部分。
      expect(
        find.descendant(of: row, matching: find.byType(ListIconBadge)),
        findsOneWidget,
        reason: '删除行仍然没有图标底板',
      );

      // 图标身份断得到：`SvgPicture.bytesLoader` 是公开字段，`SvgStringLoader`
      // 又实现了值相等（逐字符比 SVG 文本、比 theme 与 colorMapper）。
      // 这一条钉的正是本任务要钉的行为——换回借来的「停止」方块就会红。
      final tokens = AppTokens.of(tester.element(find.byType(ExportPage)));
      final rendered = tester.widget<SvgPicture>(
        find.descendant(of: row, matching: find.byType(SvgPicture)),
      );
      final expected = AppIcons.trash(
        size: 16,
        color: tokens.danger,
        strokeWidth: 1.8,
      );
      expect(
        rendered.bytesLoader,
        (expected as SvgPicture).bytesLoader,
        reason: '这一行画的不是垃圾桶图标',
      );
    });
  });

  group('二级页顶部导航', () {
    for (final width in [430.0, 1024.0]) {
      for (final brightness in Brightness.values) {
        for (final topInset in [0.0, 24.0, 59.0]) {
          testWidgets('导航保留安全区与按钮上下留白：$width / $brightness / $topInset',
              (tester) async {
            tester.view.padding = FakeViewPadding(top: topInset);
            addTearDown(tester.view.resetPadding);

            await pumpWithOverrides(
              tester,
              Theme(
                data: brightness == Brightness.dark
                    ? AppTheme.dark()
                    : AppTheme.light(),
                child: Subpage(
                  title: '测试标题',
                  children: [
                    for (var index = 0; index < 30; index++)
                      SizedBox(height: 80, child: Text('第 $index 行')),
                  ],
                ),
              ),
              surface: Size(width, 800),
            );

            final back = find.byKey(const ValueKey('subpage-back'));
            final band = find.byKey(const ValueKey('subpage-header-band'));
            final initialBack = tester.getRect(back);
            expect(initialBack.top, topInset + kSubpageToolbarPadding);
            expect(initialBack.size, const Size(44, 44));
            final bodyLeft = tester.getTopLeft(find.text('第 0 行')).dx;
            expect(initialBack.left, moreOrLessEquals(bodyLeft - 4));
            const toolbarHeight = 44 + 2 * kSubpageToolbarPadding;
            expect(tester.getRect(band),
                Rect.fromLTWH(0, 0, width, topInset + toolbarHeight));
            expect(tester.getRect(band).bottom - initialBack.bottom,
                kSubpageToolbarPadding);
            expect(tester.getTopLeft(find.text('第 0 行')).dy,
                topInset + toolbarHeight + 14);
            expect(tester.getCenter(find.text('测试标题')).dx, width / 2);
            expect(tester.widget<Opacity>(band).opacity, 0);

            for (var scroll = 0; scroll < 2; scroll++) {
              await tester.drag(
                  find.byType(CustomScrollView), const Offset(0, -400));
              await tester.pumpAndSettle();
              expect(tester.getRect(back), initialBack);
              expect(tester.getRect(band).height, topInset + toolbarHeight);
              expect(tester.widget<Opacity>(band).opacity, 1);
              final mask =
                  find.descendant(of: band, matching: find.byType(ShaderMask));
              expect(
                  tester.widget<ShaderMask>(mask).blendMode, BlendMode.dstIn);
              expect(
                  find.descendant(
                      of: mask, matching: find.byType(BackdropFilter)),
                  findsOneWidget);
              expect(tester.getRect(mask).bottom,
                  greaterThan(tester.getRect(band).bottom));
              expect(tester.takeException(), isNull);
            }
          });
        }
      }
    }

    testWidgets('大字号增高导航行时仍避开系统安全区', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 59);
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpWithOverrides(
        tester,
        const Subpage(title: '测试标题', children: [SizedBox(height: 1200)]),
        surface: const Size(430, 800),
      );

      final title = tester.getRect(find.text('测试标题'));
      final band = tester.getRect(
        find.byKey(const ValueKey('subpage-header-band')),
      );
      expect(title.top, greaterThanOrEqualTo(59));
      expect(title.bottom, lessThanOrEqualTo(band.bottom));
      expect(band.height, greaterThan(59 + 44));
      expect(tester.takeException(), isNull);
    });

    testWidgets('返回键只有图标，没有文字标签；读屏仍然知道它是返回', (tester) async {
      await pumpWithOverrides(
        tester,
        const Subpage(
          title: '测试标题',
          children: [SizedBox(height: 400)],
        ),
        surface: const Size(430, 800),
      );

      final back = find.byKey(const ValueKey('subpage-back'));
      expect(back, findsOneWidget);
      // 删掉文案标签之后，胶囊里不该再有任何文字。
      expect(
        find.descendant(of: back, matching: find.byType(Text)),
        findsNothing,
        reason: '返回键里还剩文字标签',
      );
      // 但无障碍不能跟着一起消失。
      expect(find.bySemanticsLabel('返回'), findsOneWidget);
    });
  });

  group('设置二级页', () {
    // Sub-pages are pushed outside the tab shell, so they must apply the
    // content padding themselves. Before this was fixed they rendered
    // edge-to-edge and looked broken next to the tab pages.
    testWidgets('外观页：行内下拉切换写回数据库', (tester) async {
      await pumpRoute(tester, const AppearanceSettingsPage());

      expectProperlyRendered(tester, '显示模式');
      expect(find.text('随设备外观自动切换'), findsOneWidget);
      expect(find.text('选择「跟随系统」后，外观会随设备的浅色或深色模式自动变化。'), findsOneWidget);

      // 触发器与菜单项的文字相同，先点触发器（第一个）。
      await tester.tap(find.text('跟随系统').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('深色'));
      await tester.pumpAndSettle();

      expect((await database.getSettings()).themeMode, 'dark');
    });

    testWidgets('外观页：下拉的箭头贴在触发器右端', (tester) async {
      await pumpRoute(tester, const AppearanceSettingsPage());

      // 行内版式没有 flex 子项，靠 `minWidth` 撑出来的富余宽度不显式分配的话
      // 会全留在右边，箭头就浮在文字后面。这一条钉住「箭头贴右」。
      final field = find.byType(AppMenuField);
      final chevron =
          find.descendant(of: field, matching: find.byType(SvgPicture));
      expect(field, findsOneWidget);
      expect(chevron, findsOneWidget, reason: '下拉触发器里找不到箭头');

      // 触发器左右各 12px 内边距，箭头右缘因此应当落在距右端 12px 处。
      expect(
        tester.getRect(field).right - tester.getRect(chevron).right,
        moreOrLessEquals(12, epsilon: 1),
        reason: '箭头没有贴住下拉的右端',
      );

      await tester.tap(field);
      await tester.pumpAndSettle();
      final menuSurface = find.ancestor(
        of: find.text('深色'),
        matching: find.byType(LiquidGlass),
      );
      expect(tester.getRect(menuSurface).right,
          closeTo(tester.getRect(field).right, 1));
    });

    testWidgets('睡眠目标：快捷按钮与滑块都写回数据库', (tester) async {
      await pumpRoute(tester, const SleepSettingsPage());

      expectProperlyRendered(tester, '每晚睡眠目标');
      expect(find.text('在成年人推荐的睡眠范围内'), findsOneWidget);

      await tester.tap(find.text('9 小时'));
      await tester.pumpAndSettle();
      expect((await database.getSettings()).sleepGoalMinutes, 540);
    });

    testWidgets('睡眠目标滑块：按 0.5 小时吸附，两端不越界', (tester) async {
      await pumpRoute(tester, const SleepSettingsPage());

      final slider = find.byType(WakeSlider);
      expect(slider, findsOneWidget);
      final rect = tester.getRect(slider);

      // 若干个中间位置：落库的分钟数必须永远是 30 的整数倍（吸附到 0.5 小时）。
      for (final fraction in [0.13, 0.37, 0.61, 0.88]) {
        await tester.tapAt(
          Offset(rect.left + rect.width * fraction, rect.center.dy),
        );
        await tester.pumpAndSettle();
        final minutes = (await database.getSettings()).sleepGoalMinutes;
        expect(minutes % 30, 0,
            reason: '滑块在 $fraction 处落库 $minutes 分钟，没有吸附到 0.5 小时');
        expect(minutes, inInclusiveRange(300, 720));
      }

      // 点击轨道两端时，取值夹在允许范围内。
      // 也停在 5 / 12 小时，不会越界。
      await tester.tapAt(Offset(rect.right - 1, rect.center.dy));
      await tester.pumpAndSettle();
      expect((await database.getSettings()).sleepGoalMinutes, 720);

      await tester.tapAt(Offset(rect.left + 1, rect.center.dy));
      await tester.pumpAndSettle();
      expect((await database.getSettings()).sleepGoalMinutes, 300);
    });

    testWidgets('整点和半点切换时分钟区域逐步展开、收起', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: false);
      final goalMinutes = StateProvider((ref) => 480);
      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(database),
        settingsProvider.overrideWith(
          (ref) => Stream.value(settings(goalMinutes: ref.watch(goalMinutes))),
        ),
        recordingUsageProvider.overrideWith((ref) => 0),
      ]);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SleepSettingsPage(),
        ),
      ));
      await tester.pumpAndSettle();
      final value = find.byKey(const ValueKey('sleep-goal-value'));
      final fullHour = tester.getSize(value).width;

      Future<void> updateGoal(int minutes) async {
        container.read(goalMinutes.notifier).state = minutes;
        for (var frame = 0; frame < 4; frame++) {
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 55));
      }

      await updateGoal(510);
      final opening = tester.getSize(value).width;
      await tester.pumpAndSettle();
      final halfHour = tester.getSize(value).width;
      expect(opening, greaterThan(fullHour));
      expect(opening, lessThan(halfHour));

      await updateGoal(480);
      final closing = tester.getSize(value).width;
      expect(closing, inExclusiveRange(fullHour, halfHour));
      await tester.pumpAndSettle();
      expect(tester.getSize(value).width, fullHour);
    });

    testWidgets('睡眠目标刻度尺：横向拖动到末端并保存', (tester) async {
      await pumpRoute(tester, const SleepSettingsPage());

      final rect = tester.getRect(find.byType(WakeSlider));
      final gesture = await tester.startGesture(rect.center);
      await gesture.moveTo(Offset(rect.right - 1, rect.center.dy));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect((await database.getSettings()).sleepGoalMinutes, 720);
    });

    testWidgets('睡眠目标滑块：读屏的增大 / 减小一步就是 0.5 小时', (tester) async {
      await pumpRoute(tester, const SleepSettingsPage());

      final handle = tester.ensureSemantics();
      final node = tester.getSemantics(find.byType(WakeSlider));
      // `tap` / `scrollLeft` / `scrollRight` 是 `GestureDetector` 自己并上来的动作，
      // 一并写进期望里：这一条要钉的是**滑块语义与步长**，不是「没有别的动作」。
      expect(
          node,
          matchesSemantics(
            isSlider: true,
            label: '每晚睡眠目标',
            value: '8 小时',
            increasedValue: '8 小时 30 分钟',
            decreasedValue: '7 小时 30 分钟',
            hasTapAction: true,
            hasIncreaseAction: true,
            hasDecreaseAction: true,
            hasScrollLeftAction: true,
            hasScrollRightAction: true,
          ));
      handle.dispose();
    });

    testWidgets('睡眠设置页把提醒与声音检测都收在一起，并保留两条红线', (tester) async {
      await pumpRoute(tester, const SleepSettingsPage());

      expectProperlyRendered(tester, '就寝提醒');
      expect(find.text('起床提醒'), findsOneWidget);
      expect(find.text('夜间声音录制'), findsOneWidget);
      expect(find.text('提醒会根据设置的时间在本机发送通知。'), findsOneWidget);

      // 产品红线：副标题不许声称能自动检测打鼾 / 梦话（那是我们没有的能力）。
      // 旧那句「尚未接入录音」在录音接上之后成了假话，也必须消失。
      expect(find.textContaining('尚未接入录音'), findsNothing);
      expect(find.text('仅在本机保存声音片段'), findsOneWidget);
      expect(find.textContaining('检测打鼾、梦话并生成洞察'), findsNothing);
    });

    testWidgets('睡眠目标读数与刻度左侧对齐，推荐范围保持居中', (tester) async {
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      for (final (width, theme, textScale) in [
        (430.0, AppTheme.light(), 1.0),
        (320.0, AppTheme.dark(), 2.0),
        (1024.0, AppTheme.dark(), 1.0),
      ]) {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        await pumpWithOverrides(
          tester,
          Theme(data: theme, child: const SleepSettingsPage()),
          surface: Size(width, 900),
          appSettings: settings(goalMinutes: 690),
          overrides: [recordingUsageProvider.overrideWith((ref) => 0)],
        );

        final slider = find.byType(WakeSlider);
        final card =
            find.ancestor(of: slider, matching: find.byType(HeroSurface));
        final moon =
            find.descendant(of: card, matching: find.byType(SvgPicture));
        final value =
            tester.getRect(find.byKey(const ValueKey('sleep-goal-value')));
        final track = tester.getRect(slider);
        final feedback = tester.getRect(find.text('充足睡眠，也要保持规律作息'));

        expect(value.left, closeTo(track.left, 1));
        expect(feedback.left, closeTo(track.left, 1));
        expect(value.right, lessThan(tester.getRect(moon).left));
        expect(tester.getCenter(find.text('推荐 7–9 小时')).dx,
            closeTo(track.center.dx, 1));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('数据导入页有内边距并说明适配器待接入', (tester) async {
      await pumpRoute(tester, const SleepImportPage());

      expect(find.text('睡眠数据导入'), findsOneWidget);
      expect(find.text('小米手环'), findsOneWidget);
      expect(find.text('仅睡眠阶段'), findsOneWidget);
      expect(find.text('适配器待接入'), findsOneWidget);
      expect(find.text('将导入'), findsOneWidget);
      expect(find.text('深睡眠'), findsOneWidget);
      expect(find.text('快速眼动'), findsOneWidget);
      // Audio events must not be presented as importable from the band.
      expect(find.textContaining('鼾声与梦话不从手环导入'), findsOneWidget);
      // The action exists but is inert while there is no adapter.
      expect(find.text('导入睡眠记录'), findsOneWidget);

      expectProperlyRendered(tester, '睡眠数据导入');
      final left = tester.getRect(find.text('小米手环')).left;
      expect(left, greaterThanOrEqualTo(16), reason: '手机宽度下应有 16px 内边距');
    });

    testWidgets('洞察配置页有内边距并给出实测支持的动作', (tester) async {
      await pumpRoute(tester, const InsightConfigPage());

      expect(find.text('洞察服务配置'), findsWidgets);
      expect(find.text('大模型服务'), findsOneWidget);
      expect(find.text('服务商'), findsOneWidget);
      expect(find.text('模型'), findsOneWidget);
      expect(find.text('API Key'), findsOneWidget);
      expect(find.text('DeepSeek'), findsOneWidget);
      // DeepSeek 的余额与对话接口都在 2026-10-03 用真实 key 实测过，两个按钮
      // 因此是真的可点；而「未接入」只留给没有可调用接口的服务商。
      expect(find.text('查询余额'), findsOneWidget);
      expect(find.text('连通性测试'), findsOneWidget);
      expect(find.text('余额查询未接入'), findsNothing);
      // 密钥进钥匙串，且这句话必须说清去了哪里——「存在内存里、重启即丢」已经
      // 不是事实了，留着它就是撒谎。
      expect(find.textContaining('系统钥匙串'), findsOneWidget);
      expect(find.textContaining('重启即丢失'), findsNothing);
      expect(find.textContaining('安全提示'), findsOneWidget);

      expectProperlyRendered(tester, '洞察服务配置');
      final left = tester.getRect(find.text('大模型服务')).left;
      expect(left, greaterThanOrEqualTo(16), reason: '手机宽度下应有 16px 内边距');
    });

    testWidgets('演示数据已收进二级页，并说明它是什么', (tester) async {
      await DemoSeed.install(database, now: DateTime(2026, 9, 27, 12));
      final entries = await SleepRepository(database).loadAll();
      await pumpWithOverrides(tester, const DemoDataPage(), entries: entries);

      expect(find.text('演示数据'), findsWidgets);
      expect(find.textContaining('5 条演示记录'), findsOneWidget);
      expect(find.textContaining('不是对真人睡眠的测量'), findsOneWidget);
      expect(find.text('重新安装演示数据'), findsOneWidget);
      expect(find.text('清除演示数据'), findsOneWidget);
      expectProperlyRendered(tester, '演示数据');
    });

    testWidgets('导出页自己带背景与 Material 祖先', (tester) async {
      // 推入的二级页什么都继承不到。这一页也必须自己带 `Subpage`——
      // 没有它，文字会落到 Flutter 的错误样式（黄色双下划线），背景会是黑的。
      // 这个 bug 在本项目真出现过一次，所以每个二级页都要接上这条守卫。
      await pumpRoute(tester, const ExportPage());
      expectProperlyRendered(tester, '睡眠数据管理');
      expect(find.text('演示数据'), findsOneWidget);
      expect(find.text('删除全部本地数据'), findsOneWidget);
    });

    testWidgets('导出页的「预览表格」进表格预览页', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(database),
            settingsProvider.overrideWith((ref) => Stream.value(settings())),
            sleepEntriesProvider.overrideWith((ref) => [
                  SleepEntry(
                    id: 'real-1',
                    startAtUtc: DateTime.utc(2026, 9, 26, 23),
                    endAtUtc: DateTime.utc(2026, 9, 27, 7),
                    timeZoneId: 'UTC',
                    quality: SleepQuality.good,
                    createdAtUtc: DateTime.utc(2026, 9, 27, 8),
                    updatedAtUtc: DateTime.utc(2026, 9, 27, 8),
                  ),
                ]),
            activeSessionProvider.overrideWith((ref) => null),
            // 这一页要真外壳，首页会跟着建起来。天气走 provider 覆盖：
            // 真 provider 会去碰定位插件与真实网络，widget 测试里一律隔离。
            weatherProvider.overrideWith((ref) async => null),
          ],
          child: const NightSleepApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .routerConfig! as GoRouter;
      router.go('/settings/export');
      await tester.pumpAndSettle();

      await tester.tap(find.text('预览表格'));
      await tester.pumpAndSettle();

      expect(find.byType(ExportPreviewPage), findsOneWidget);
      expect(find.text('日期'), findsOneWidget, reason: '预览里是记录表的表头');
      await tester.tap(find.byKey(const ValueKey('subpage-back')));
      await tester.pumpAndSettle();
      expect(find.byType(ExportPreviewPage), findsNothing);
      expect(find.byType(ExportPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('清除演示数据只删演示行，保留用户自己的记录', (tester) async {
      await DemoSeed.install(database, now: DateTime(2026, 9, 27, 12));
      final repository = SleepRepository(database);
      await repository.save(
        id: 'manual-1',
        startAtUtc: DateTime(2026, 9, 26, 23, 0).toUtc(),
        endAtUtc: DateTime(2026, 9, 27, 7, 0).toUtc(),
        timeZoneId: 'UTC',
        quality: SleepQuality.good,
        notes: '',
        events: LoggedEvents.none,
      );
      final entries = await repository.loadAll();
      await pumpWithOverrides(tester, const DemoDataPage(), entries: entries);

      expect(find.textContaining('你自己的记录有 1 条'), findsOneWidget);

      await tester.tap(find.text('清除演示数据'));
      await tester.pumpAndSettle();

      // 清除是不可撤销的删除，与另外两处一样要过二次确认。此前它点一下就删。
      expect(find.text('清除演示数据？'), findsOneWidget);
      await tester.tap(find.text('清除'));
      await tester.pumpAndSettle();

      final remaining = await repository.loadAll();
      expect(remaining, hasLength(1), reason: '只应删掉演示行');
      expect(remaining.single.id, 'manual-1');
    });

    testWidgets('取消清除演示数据的确认后，演示行一条都不动', (tester) async {
      await DemoSeed.install(database, now: DateTime(2026, 9, 27, 12));
      final repository = SleepRepository(database);
      final entries = await repository.loadAll();
      await pumpWithOverrides(tester, const DemoDataPage(), entries: entries);

      await tester.tap(find.text('清除演示数据'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();

      expect(find.text('清除演示数据？'), findsNothing, reason: '点取消后弹窗应关闭');
      expect(
        await repository.loadAll(),
        hasLength(entries.length),
        reason: '取消不得删除任何演示行',
      );
    });

    testWidgets('查询余额把读数显示在按钮上', (tester) async {
      await pumpRoute(
        tester,
        const InsightConfigPage(),
        overrides: [
          insightApiKeyProvider
              .overrideWith(() => _FrozenInsightKey('sk-test')),
          insightHttpClientProvider.overrideWithValue(
            MockClient(
              (request) async => http.Response.bytes(
                utf8.encode(jsonEncode({
                  'is_available': true,
                  'balance_infos': [
                    {'currency': 'CNY', 'total_balance': '42.51'},
                  ],
                })),
                200,
              ),
            ),
          ),
        ],
      );

      await tester.tap(find.text('查询余额'));
      await tester.pumpAndSettle();

      expect(find.text('余额 ¥42.51'), findsOneWidget);
      expect(find.text('查询余额'), findsNothing);
    });

    testWidgets('有密钥时才出现「清除密钥」，清了就消失', (tester) async {
      // 密钥一旦能跨重启留存，就必须给得出一个删除入口。
      final store = _FakeInsightKeyStore();
      await pumpRoute(
        tester,
        const InsightConfigPage(),
        overrides: [
          insightKeyStoreProvider.overrideWithValue(store),
        ],
      );
      expect(find.text('清除密钥'), findsNothing, reason: '没密钥就没有可清的');

      await tester.enterText(find.byType(TextField), 'sk-typed');
      // 用 pump 而不是 `pumpEventQueue()`：widget 测试跑在 FakeAsync 里，
      // 真实事件队列永远不会推进，那个调用会直接挂死。
      await tester.pumpAndSettle();
      expect(find.text('清除密钥'), findsOneWidget);
      // 写钥匙串是异步的，但只跨微任务，pump 之后就落定。
      expect(store.value, 'sk-typed');

      await tester.tap(find.text('清除密钥'));
      await tester.pumpAndSettle();

      expect(find.text('清除密钥'), findsNothing);
      expect(find.textContaining('已清除密钥'), findsOneWidget);
      expect(store.value, isNull);
    });

    testWidgets('连通性测试成功后在页内说明结果，并讲清楚空正文也算通', (tester) async {
      http.Request? seen;
      await pumpRoute(
        tester,
        const InsightConfigPage(),
        overrides: [
          insightApiKeyProvider
              .overrideWith(() => _FrozenInsightKey('sk-test')),
          insightHttpClientProvider.overrideWithValue(
            MockClient((request) async {
              seen = request;
              return http.Response.bytes(
                utf8.encode(jsonEncode({
                  'choices': [
                    {
                      'message': {'content': ''},
                    }
                  ],
                })),
                200,
              );
            }),
          ),
        ],
      );

      await tester.tap(find.text('连通性测试'));
      await tester.pumpAndSettle();

      expect(seen!.url.path, endsWith('/chat/completions'));
      expect(find.textContaining('连通正常'), findsOneWidget);
      // 推理模型会只吐推理过程：这条说明必须在，否则用户会以为空回复是失败。
      expect(find.textContaining('正文为空'), findsOneWidget);
    });

    testWidgets('展开下拉菜单不依赖卡片内部裁剪', (tester) async {
      await pumpRoute(tester, const InsightConfigPage());

      await tester.tap(find.text('DeepSeek'));
      await tester.pumpAndSettle();

      // The menu is drawn in the app overlay, so all three options exist and are
      // laid out inside the viewport rather than clipped by the glass card.
      expect(find.text('OpenAI'), findsOneWidget);
      expect(find.text('Claude'), findsOneWidget);
      final menuRect = tester.getRect(find.text('Claude'));
      expect(menuRect.left, greaterThanOrEqualTo(0));
      expect(menuRect.right, lessThanOrEqualTo(430));
    });
  });

  group('应用外壳', () {
    testWidgets('顶部渐变带贴在屏幕物理顶端，不被顶部安全区推下去', (tester) async {
      // 分界线来自「整条带被 SafeArea 一起下移」。把顶部安全区设成非零，
      // 这条断言才看得见东西——pad 为 0 时推不推下去都一样。
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(top: 47);
      addTearDown(tester.view.reset);

      await pumpWithOverrides(tester, const AppScaffold());

      final fade = find.byType(TopFade);
      expect(fade, findsOneWidget, reason: '外壳里没有顶部渐变带');
      expect(
        tester.getTopLeft(fade).dy,
        0,
        reason: '渐变带被顶部安全区推下去了——状态栏那段会完全没有渐变，'
            '而带内第一个停点是满值 alpha，两者形成一条硬分界',
      );
      expect(tester.getSize(fade).height, 144);
    });

    testWidgets('手机横屏时悬浮导航与音效入口不溢出', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final entry in const [
        ('844x390', Size(844, 390), 1.0),
        ('800x360', Size(800, 360), 1.0),
        ('780x360', Size(780, 360), 1.0),
        ('926x428', Size(926, 428), 1.0),
        ('768x360', Size(768, 360), 1.0),
        ('844x390@1.3', Size(844, 390), 1.3),
        ('800x360@1.3', Size(800, 360), 1.3),
      ]) {
        tester.platformDispatcher.textScaleFactorTestValue = entry.$3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpWithOverrides(tester, const AppScaffold(), surface: entry.$2);
        // 溢出以异常形式抛出。
        expect(tester.takeException(), isNull, reason: '${entry.$1} 导航溢出');
      }

      // 四个标签和独立的音效入口都应可点。
      for (final label in ['首页', '回顾', '统计', '设置']) {
        expect(find.text(label), findsWidgets, reason: '少了「$label」');
      }
      final action = find.byKey(const ValueKey('wide-noise-action'));
      expect(action.hitTestable(), findsOneWidget);
      expect(tester.getSize(action), const Size.square(62));
      await tester.tap(action);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('自然'), findsOneWidget);
    });
  });

  group('读取失败的兜底留白', () {
    /// 顶部安全区非零，这样「留白有没有补上」才看得见。数据库读取失败时，
    /// 首页 / 统计页会落到 `EmptyState`（`GlassSurface`）这一支。
    Future<void> pumpError(
      WidgetTester tester,
      Widget page, {
      bool recoverOnRetry = false,
    }) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(top: 47);
      addTearDown(tester.view.reset);

      var reads = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(database),
            sleepEntriesProvider.overrideWith(
              (ref) async {
                if (recoverOnRetry && reads++ > 0) return [];
                throw StateError('数据库打不开');
              },
            ),
            settingsProvider.overrideWith((ref) => Stream.value(settings())),
            // 首页即使走错误分支也会 `ref.watch(activeSessionProvider)`，不覆盖
            // 它会真订阅 drift 的流，在测试拆树时留下 pending timer。
            activeSessionProvider.overrideWith((ref) => null),
            // 同理，`HomePage.build` 在 `entries.when` **之前**就 watch 了天气。
            // 不覆盖的话真 provider 会去调定位插件，而测试里那条通道永远不回复，
            // 于是一个 8 秒的超时定时器会挂到用例结束之后。
            weatherProvider.overrideWith((ref) async => null),
          ],
          child:
              MaterialApp(theme: AppTheme.light(), home: Scaffold(body: page)),
        ),
      );
      await tester.pumpAndSettle();
    }

    void expectInset(WidgetTester tester) {
      final card = find.ancestor(
        of: find.text('无法读取记录'),
        matching: find.byType(GlassSurface),
      );
      expect(card, findsOneWidget, reason: '错误态没有渲染成 GlassSurface 卡片');
      final rect = tester.getRect(card.first);
      // pageTopInset(47 + 24) 与 pageGutter(16) —— 卡片必须落在同一套留白内。
      expect(rect.top, greaterThanOrEqualTo(47),
          reason: '错误卡片顶到了状态栏，说明这一支没补 pageTopInset');
      expect(rect.left, greaterThanOrEqualTo(16),
          reason: '错误卡片没有左侧 pageGutter');
      expect(rect.right, lessThanOrEqualTo(430 - 16),
          reason: '错误卡片没有右侧 pageGutter');
    }

    testWidgets('首页错误分支仍给状态栏留白', (tester) async {
      await pumpError(tester, home());
      expectInset(tester);
    });

    testWidgets('统计页错误分支仍给状态栏留白', (tester) async {
      await pumpError(tester, const StatsPage());
      expectInset(tester);
    });

    testWidgets('记录读取失败时可重试，成功后才进入空状态', (tester) async {
      await pumpError(tester, const StatsPage(), recoverOnRetry: true);

      expect(find.textContaining('数据库打不开'), findsNothing);
      expect(find.text('无法读取记录'), findsOneWidget);
      await tester.tap(find.text('重新读取'));
      await tester.pumpAndSettle();

      expect(find.text('无法读取记录'), findsNothing);
      expect(find.text('暂无统计数据'), findsOneWidget);
    });
  });
}

/// 相当于用户在设置页里已经填好的密钥：会话内存里预置一个值。
class _FrozenInsightKey extends InsightApiKeyNotifier {
  _FrozenInsightKey(this._value);

  final String _value;

  @override
  String build() => _value;
}

/// 应用缓存的内存替身：widget 测试里没有文件系统通道，也不该真去删东西。
class _FakeAppCache implements AppCache {
  _FakeAppCache({this.bytes = 0, this.fails = false});

  int bytes;
  final bool fails;
  bool cleared = false;

  @override
  Future<int> size() async {
    if (fails) throw StateError('no temp directory');
    return cleared ? 0 : bytes;
  }

  @override
  Future<int> clear() async {
    if (fails) throw StateError('no temp directory');
    cleared = true;
    final freed = bytes;
    bytes = 0;
    return freed;
  }
}

/// 钥匙串的内存替身：widget 测试里没有平台通道。
class _FakeInsightKeyStore implements InsightKeyStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> clear() async => value = null;
}
