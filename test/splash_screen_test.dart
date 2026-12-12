import 'dart:async';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/app/app.dart';
import 'package:night_sleep/app/app_shell.dart';
import 'package:night_sleep/core/database/app_database.dart';
import 'package:night_sleep/features/home/presentation/widgets/home_masthead.dart';
import 'package:night_sleep/core/widgets/app_loading_indicator.dart';
import 'package:night_sleep/features/home/presentation/home_page.dart';
import 'package:night_sleep/features/onboarding/presentation/onboarding_overlay.dart';
import 'package:night_sleep/features/onboarding/presentation/splash_screen.dart';
import 'package:night_sleep/features/home/data/weather_service.dart';
import 'package:night_sleep/features/sleep/data/session_repository.dart';
import 'package:night_sleep/features/sleep/data/sleep_repository.dart';
import 'package:night_sleep/features/sleep/domain/sleep_entry.dart';

class _StartupDatabase extends AppDatabase {
  _StartupDatabase() : super(NativeDatabase.memory());

  late Stream<AppSetting> settings;
  int settingsReads = 0;

  @override
  Stream<AppSetting> watchSettings() {
    settingsReads++;
    return settings;
  }
}

void main() {
  late _StartupDatabase database;

  setUp(() => database = _StartupDatabase());
  tearDown(() => database.close());

  AppSetting settings({bool onboarded = true}) => AppSetting(
        id: 'default',
        themeMode: 'system',
        sleepGoalMinutes: 480,
        bedtimeReminderEnabled: false,
        bedtimeReminderMinutes: null,
        wakeReminderEnabled: false,
        wakeReminderMinutes: null,
        soundRecordingEnabled: false,
        onboarded: onboarded,
        insightProvider: null,
        insightModel: null,
      );

  Future<void> pumpSplash(
    WidgetTester tester, {
    required VoidCallback onFinished,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          onFinished: onFinished,
        ),
      ),
    );
    // **`pumpWidget` 那一帧只是把 ticker 排上**：`AnimationController` 的起点是
    // ticker **第一次 tick** 的时刻，也就是下一帧。少了这一下，接着的
    // `pump(duration)` 会把起点定在那一帧上，动画其实一步都没走。
    await tester.pump();
  }

  /// 播完整条时间轴（多给一点余量，免得恰好在终点上差一个浮点位）。
  Future<void> settleSplash(WidgetTester tester) async {
    // 设置流送达后，先布局目的页，再让归位动画收到第一个 tick。
    await tester.pump();
    await tester.pump();
    await tester.pump(SplashScreen.duration + const Duration(milliseconds: 50));
    // 状态监听里的 `setState` 要下一帧才重建。
    await tester.pump();
  }

  /// 挂真外壳，设置由 [stream] 供给。
  Future<void> pumpApp(
    WidgetTester tester,
    Stream<AppSetting> stream, {
    Size size = const Size(430, 2600),
    Future<void>? databaseReady,
    Future<List<SleepEntry>>? recordsReady,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    database.settings = stream;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          sleepEntriesProvider
              .overrideWith((ref) async => await recordsReady ?? const []),
          if (databaseReady != null)
            databaseStartupProvider.overrideWith((ref) => databaseReady),
          activeSessionProvider.overrideWith((ref) => null),
          weatherProvider.overrideWith((ref) async => null),
        ],
        child: const NightSleepApp(),
      ),
    );
    // 同上：起表 + 让设置流的第一帧落地。
    await tester.pump();
  }

  final lake =
      find.byWidgetPredicate((w) => w is Image && w.image == SplashScreen.lake);
  final launchTitle = find.byKey(const ValueKey('launch-title'));

  testWidgets('月湖开屏向上归位并只完成一次', (tester) async {
    var finished = 0;
    await pumpSplash(tester, onFinished: () => finished++);
    expect(lake, findsOneWidget);
    final start = tester.getTopLeft(launchTitle);
    await tester.pump(const Duration(milliseconds: 680));
    expect(tester.getTopLeft(launchTitle).dy, lessThan(start.dy));
    expect(finished, 0);
    await settleSplash(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(finished, 1);
  });

  testWidgets('上推中途露出的内容保持目的页原色', (tester) async {
    const surface = Color(0xFF315478);
    final key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
        home: RepaintBoundary(
      key: key,
      child: Stack(fit: StackFit.expand, children: [
        const ColoredBox(color: surface),
        SplashScreen(onFinished: () {}),
      ]),
    )));
    await tester
        .runAsync(() => precacheImage(moonLakePhoto, tester.element(lake)));
    await tester.pump();
    Future<int?> sample() => tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          try {
            final bytes =
                await image.toByteData(format: ui.ImageByteFormat.rawRgba);
            final index = ((image.height * .91).floor() * image.width +
                    (image.width * .74).floor()) *
                4;
            return bytes!.getUint32(index);
          } finally {
            image.dispose();
          }
        });
    const unmasked = 0x315478FF;
    expect(await sample(), isNot(unmasked));
    await tester.pump(SplashScreen.duration ~/ 2);
    expect(await sample(), unmasked);
    expect(find.byType(SplashScreen), findsOneWidget);
  });

  testWidgets('山景上推时仅下沿渐变为透明', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      home: RepaintBoundary(key: key, child: SplashScreen(onFinished: () {})),
    ));
    await tester
        .runAsync(() => precacheImage(moonLakePhoto, tester.element(lake)));
    await tester.pump();
    await tester.pump(SplashScreen.duration ~/ 2);

    final alpha = (await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      try {
        final bytes =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        final x = (image.width * .9).floor();
        return [
          for (var y = 0; y < image.height; y++)
            bytes.getUint8((y * image.width + x) * 4 + 3)
        ];
      } finally {
        image.dispose();
      }
    }))!;
    expect(alpha.first, 255);
    expect(alpha.last, 0);
    expect(alpha.where((a) => a > 0 && a < 255).length,
        closeTo(alpha.length * .13, 2));
    expect(
        alpha, orderedEquals(alpha.toList()..sort((a, b) => b.compareTo(a))));
  });

  for (final (name, size, brightness, textScale) in [
    ('手机浅色', const Size(390, 844), Brightness.light, 1.0),
    ('宽屏深色', const Size(1024, 768), Brightness.dark, 1.0),
    ('横屏大字号', const Size(844, 390), Brightness.dark, 2.0),
  ]) {
    testWidgets('$name开屏状态可见', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(top: 20, bottom: 24);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpSplash(tester, onFinished: () {});

      await tester.pump(const Duration(milliseconds: 1250));
      expect(lake, findsOneWidget);
      expect(tester.getTopLeft(launchTitle).dy, greaterThanOrEqualTo(20));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('开启「减弱动态效果」时立即播完，不会把应用卡在开屏', (tester) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );

    var finished = 0;
    await pumpSplash(tester, onFinished: () => finished++);
    await tester.pump(const Duration(milliseconds: 120));
    expect(finished, 1, reason: '减弱动态效果下开屏没有尽快播完');
    expect(tester.binding.hasScheduledFrame, isFalse,
        reason: '减弱动态效果下还有排帧，说明时间轴没停表');
  });

  testWidgets('开屏排在引导页之前，播完才轮到引导页', (tester) async {
    await pumpApp(tester, Stream.value(settings(onboarded: false)));

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('跳过').hitTestable(), findsNothing);

    await settleSplash(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingOverlay), findsOneWidget);
  });

  testWidgets('设置还没读到第一帧时，开屏不会先收起', (tester) async {
    // 只看计时器的话，外壳会先露出来、引导页随后再盖上去——用户看到的是
    // 「闪一下主界面再跳出引导」。所以收起条件还要求设置已经有结论。
    final stream = StreamController<AppSetting>.broadcast();
    addTearDown(stream.close);

    final databaseReady = Completer<void>();
    await pumpApp(tester, stream.stream, databaseReady: databaseReady.future);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
    expect(database.settingsReads, 0);

    await settleSplash(tester);
    await tester.pump(const Duration(seconds: 3));

    expect(
      find.byType(SplashScreen),
      findsOneWidget,
      reason: '设置还没读到就先把开屏收了',
    );
    expect(lake, findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.byType(AppShell), findsNothing);
    expect(database.settingsReads, 0);

    databaseReady.complete();
    await tester.pump();
    expect(database.settingsReads, 1);
    expect(find.byType(SplashScreen), findsOneWidget);

    stream.add(settings(onboarded: true));
    await tester.pump();
    await tester.pump();

    await settleSplash(tester);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(AppShell), findsOneWidget);
  });

  for (final size in [const Size(390, 844), const Size(1024, 768)]) {
    testWidgets('$size 启动标题归位到真实首页标题，完成后保留同一首页', (tester) async {
      await pumpApp(tester, Stream.value(settings()), size: size);
      await tester.pump();
      await tester.pump();
      final home = tester.element(find.byType(HomePage));
      final title = find.descendant(
          of: find.byType(HomePage), matching: find.byType(HomeBrandTitle));
      expect(title, findsOneWidget);
      final target = tester.getTopLeft(title);
      final homeMoon = find.descendant(
          of: find.byType(HomePage), matching: find.byType(LakeMoon));
      final movingMoon = find.descendant(
          of: find.byType(SplashScreen), matching: find.byType(LakeMoon));
      final homeClouds = find.descendant(
          of: find.byType(HomePage), matching: find.byType(LakeClouds));
      final movingClouds = find.descendant(
          of: find.byType(SplashScreen), matching: find.byType(LakeClouds));
      double cloudX(Finder clouds) => tester
          .getTopLeft(
              find.descendant(of: clouds, matching: find.byType(DecoratedBox)))
          .dx;
      final landedMoon = tester.getRect(homeMoon);
      await tester.pump(const Duration(milliseconds: 1170));
      expect((tester.getTopLeft(launchTitle) - target).distance, lessThan(1));
      expect(tester.getRect(movingMoon), landedMoon);
      expect(cloudX(homeClouds), closeTo(cloudX(movingClouds), .01));
      const sample = Duration(milliseconds: 32);
      await tester.pump(
          SplashScreen.duration - const Duration(milliseconds: 1170) - sample);
      final before = cloudX(movingClouds);
      expect(cloudX(homeClouds), closeTo(before, .01));
      await tester.pump(sample + const Duration(microseconds: 1));
      expect(find.byType(LakeMoon), findsOneWidget);
      expect(tester.getRect(homeMoon), landedMoon);
      expect(tester.element(find.byType(HomePage)), same(home));
      expect(tester.getTopLeft(title), target);
      final landed = cloudX(homeClouds);
      await tester.pump(sample);
      final step = cloudX(homeClouds) - landed;
      expect(step, greaterThan(0));
      expect(landed - before, closeTo(step, step * .25));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.widget<LakeClouds>(homeClouds).drift, greaterThan(.025));
      expect(tester.getRect(homeMoon), landedMoon);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pump();
      final paused = tester.widget<LakeClouds>(homeClouds).drift;
      await tester.pump(const Duration(seconds: 3));
      expect(tester.widget<LakeClouds>(homeClouds).drift, paused);
    });
  }

  testWidgets('首页记录仍在读取时结束开屏，返回时不重播', (tester) async {
    final recordsReady = Completer<List<SleepEntry>>();
    await pumpApp(tester, Stream.value(settings()),
        recordsReady: recordsReady.future);
    await settleSplash(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(AppLoadingIndicator), findsOneWidget);

    recordsReady.complete(const []);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(AppLoadingIndicator), findsNothing);

    final router = GoRouter.of(tester.element(find.byType(HomePage)));
    unawaited(router.push<void>('/calendar'));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pump();
    expect(find.byType(SplashScreen), findsNothing);
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('读取设置失败时仍会离开开屏', (tester) async {
    await pumpApp(tester, Stream.error(StateError('模拟设置读取失败')));
    await settleSplash(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(AppShell), findsOneWidget);
  });

  testWidgets('已引导过的用户：开屏之后直接进外壳，没有引导页', (tester) async {
    await pumpApp(tester, Stream.value(settings(onboarded: true)));
    await settleSplash(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingOverlay), findsNothing);
  });
}
