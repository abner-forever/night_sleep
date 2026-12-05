import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/reminder_sync.dart';
import 'core/config/app_config.dart';
import 'core/database/app_database.dart';
import 'core/platform/reminders.dart';
import 'features/onboarding/presentation/splash_screen.dart';
import 'features/sleep/data/demo_seed.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase.open();
  final scheduler = LocalReminderScheduler();

  // 开屏上屏后再查库。调试构建先准备好演示数据，首页读取时就不会闪出空态。
  final databaseReady = binding.waitUntilFirstFrameRasterized.then(
    (_) =>
        installDemoSeedIfNeeded(database, enabled: AppConfig.demoDataEnabled),
  );

  // 原生窗口保留到首帧照片解码完成，避免 Flutter 接管时闪出一帧空底色。
  binding.deferFirstFrame();
  binding.addPostFrameCallback((_) async {
    try {
      await precacheImage(SplashScreen.lake, binding.rootElement!);
    } finally {
      binding.allowFirstFrame();
    }
  });

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        databaseStartupProvider.overrideWith((ref) => databaseReady),
        reminderSchedulerProvider.overrideWithValue(scheduler),
      ],
      child: const NightSleepApp(),
    ),
  );

  unawaited(databaseReady
      .then((_) => _reconcileRemindersWhenReady(database, scheduler)));
}

Future<void> _reconcileRemindersWhenReady(
  AppDatabase database,
  ReminderScheduler scheduler,
) async {
  // 通知初始化解析同步时区表，留出开屏和首页的渲染时间。
  await Future<void>.delayed(const Duration(milliseconds: 1800));
  await scheduler.initialize();
  await reconcileReminders(database, scheduler);
}
