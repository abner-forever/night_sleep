import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/app/app.dart';
import 'package:night_sleep/app/app_toast.dart';
import 'package:night_sleep/app/noise_session.dart';
import 'package:night_sleep/core/database/app_database.dart';
import 'package:night_sleep/core/platform/reminders.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/widgets/ios_controls.dart';
import 'package:night_sleep/core/widgets/wheel_picker.dart';
import 'package:night_sleep/features/settings/presentation/settings_page.dart';
import 'package:night_sleep/features/settings/presentation/export_page.dart';
import 'package:night_sleep/features/settings/presentation/sleep_settings_page.dart';
import 'package:night_sleep/features/sleep/data/noise_player.dart';
import 'package:night_sleep/features/sleep/data/noise_asset.dart';
import 'package:night_sleep/features/sleep/data/sleep_repository.dart';

/// 只记「有没有被要求停掉」的假播放器。
///
/// 「删除全部本地数据」的收尾要停白噪音；真播放器会碰平台通道，测试里必须换掉。
class _FakeNoisePlayer extends NoisePlayer {
  final List<String> calls = [];

  @override
  Future<void> play(NoiseKind kind, {required double volume}) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> dispose() async {}
}

class _FakeScheduler extends ReminderScheduler {
  _FakeScheduler({
    this.grants = false,
    ReminderPermission current = ReminderPermission.denied,
  }) : _current = current;

  final bool grants;
  ReminderPermission _current;
  int settingsOpened = 0;
  ReminderPlan? lastSynced;

  /// 调度动作的先后序列，形如 `cancel:9002` / `schedule:9001`。
  final calls = <String>[];

  /// 收尾时还活着（已排且没被取消）的通知 id。
  ///
  /// 只记「排过什么」是不够的：让位场景里 9002 会**先被排上、再被取消**，
  /// 真正要断言的既不是「排过」也不是「取消过」，而是**最后还活着的是谁**。
  Set<int> get liveIds {
    final live = <int>{};
    for (final call in calls) {
      final parts = call.split(':');
      final id = int.parse(parts[1]);
      if (parts.first == 'cancel') {
        live.remove(id);
      } else {
        live.add(id);
      }
    }
    return live;
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<ReminderPermission> permission() async => _current;

  @override
  Future<ReminderPermission> requestPermission() async {
    // 只在授予时改状态，否则保留构造时给的初值。
    //
    // 写成 `_current = grants ? granted : denied` 会让 `unsupported` **不可达**：
    // 传 `current: unsupported, grants: false` 会被改写成 denied，于是「平台不支持」
    // 那条用例永远拿不到它要断言的提示——一个在任何实现下都过不了的用例。
    if (grants) _current = ReminderPermission.granted;
    return _current;
  }

  @override
  Future<void> openSystemSettings() async => settingsOpened++;

  @override
  Future<void> cancel(int id) async => calls.add('cancel:$id');

  @override
  Future<void> schedule(ReminderRequest request) async =>
      calls.add('schedule:${request.id}');

  @override
  Future<void> scheduleOnce(ReminderRequest request) async =>
      calls.add('scheduleOnce:${request.id}');

  /// 记录之外**还走一遍基类**，这样 `liveIds` 反映的是真实的重排次序。
  @override
  Future<void> sync(ReminderPlan plan) async {
    lastSynced = plan;
    await super.sync(plan);
  }
}

void main() {
  late AppDatabase database;
  late StreamController<AppSetting> settingsStream;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    settingsStream = StreamController<AppSetting>.broadcast();
  });
  tearDown(() async {
    await settingsStream.close();
    await database.close();
  });

  /// 夹具里的时刻也用 `SettingsPage` 的常量，不重抄字面量：
  /// 整条用例的前提就是「界面显示的默认值」，抄一遍就等于把断言和被断言的对象分开维护。
  AppSetting settings() => const AppSetting(
        id: 'default',
        themeMode: 'system',
        sleepGoalMinutes: 480,
        bedtimeReminderEnabled: false,
        bedtimeReminderMinutes: SettingsPage.defaultBedtimeMinutes,
        wakeReminderEnabled: false,
        wakeReminderMinutes: SettingsPage.defaultWakeMinutes,
        soundRecordingEnabled: false,
        onboarded: true,
        insightProvider: null,
        insightModel: null,
      );

  /// 挂载一个设置页面。
  ///
  /// **提醒与声音检测在 v3.5 已搬进 `/settings/sleep`**，所以提醒相关的用例挂
  /// [SleepSettingsPage]；「删除全部本地数据」位于数据管理页，它单独挂
  /// [ExportPage]。两页都是推入式页面，各自带 `Subpage`（有 `Scaffold` 与
  /// `Material` 祖先），这里再套一层只为贴近真机（标签页确实活在壳的 Scaffold 里）。
  Future<void> pumpPage(
    WidgetTester tester,
    Widget page,
    ReminderScheduler scheduler, {
    NoisePlayer? player,
  }) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          sleepEntriesProvider.overrideWith((ref) => const []),
          settingsProvider.overrideWith((ref) => settingsStream.stream),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          if (player != null) noisePlayerProvider.overrideWithValue(player),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: page),
        ),
      ),
    );
    // 首帧之后再投初值：broadcast 流不重放，订阅是在 pumpWidget 的第一帧建立的。
    settingsStream.add(settings());
    await tester.pumpAndSettle();
  }

  Future<void> pumpSettings(
    WidgetTester tester,
    ReminderScheduler scheduler, {
    NoisePlayer? player,
  }) =>
      pumpPage(tester, const SleepSettingsPage(), scheduler, player: player);

  Future<void> pumpDataManagement(
    WidgetTester tester,
    ReminderScheduler scheduler, {
    NoisePlayer? player,
  }) =>
      pumpPage(tester, const ExportPage(), scheduler, player: player);

  /// 把某一项的新值回投给界面，**模拟写库回流**。
  ///
  /// 生产里 `settingsProvider` 就是 `database.watchSettings()`，写库会自己流回界面；
  /// 测试不能用那个（widget 测试订阅 drift 的 `watch*` 流会因假时钟不推进而留下
  /// pending timer），所以用一个手动回投的流保持同构。
  ///
  /// 这不是装饰：`IosToggle` 的 onTap 是 `onChanged!(!value)`，**它读的是界面上的值**。
  /// 界面若不回流，开关永远显示为关，于是每次点击都只送出 `true`——「再点一次关掉它」
  /// 这类用例根本走不到，而且没有任何报错提示你。
  void echoSettings({bool? bedtimeEnabled, bool? wakeEnabled}) {
    settingsStream.add(
      settings().copyWith(
        bedtimeReminderEnabled: bedtimeEnabled,
        wakeReminderEnabled: wakeEnabled,
      ),
    );
  }

  /// 设置页里前两个开关依次是就寝提醒与起床提醒，第三个是夜间声音录制。
  Finder reminderToggle(int index) => find.byType(IosToggle).at(index);

  /// 提示条的文字。
  ///
  /// 单独挂载的设置页通过 provider 检查反馈。
  ///
  /// 从 `Scaffold` 取容器即可，不必知道挂的是哪一页（提醒页与根页都套了它）。
  String? toastOf(WidgetTester tester) => ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      ).read(toastProvider)?.message;

  testWidgets('权限被拒时开关回弹且不写库', (tester) async {
    final scheduler = _FakeScheduler(grants: false);
    await pumpSettings(tester, scheduler);

    await tester.tap(reminderToggle(0));
    await tester.pumpAndSettle();

    final row = await database.getSettings();
    expect(row.bedtimeReminderEnabled, isFalse, reason: '被拒时不得写入一个开了却不会响的偏好');
    expect(scheduler.lastSynced, isNull, reason: '没开成就不必重排');
    expect(toastOf(tester), contains('没有获得通知权限'));
  });

  testWidgets('权限被授予时写入偏好并按计划重排', (tester) async {
    final scheduler = _FakeScheduler(grants: true);
    await pumpSettings(tester, scheduler);

    await tester.tap(reminderToggle(0));
    await tester.pumpAndSettle();

    final row = await database.getSettings();
    expect(row.bedtimeReminderEnabled, isTrue);
    // 绑常量而不是重写一遍字面量：断言的正是「存下来的就是界面显示的那个默认值」，
    // 常量改了字号也不会让这条断言悄悄失去意义。
    expect(row.bedtimeReminderMinutes, SettingsPage.defaultBedtimeMinutes,
        reason: '全新安装时该列是 NULL，打开开关必须把界面显示的时刻一并落库——'
            '否则计划里没有这一项，sync 只 cancel 不 schedule，开关开着却不会响');
    expect(scheduler.lastSynced?.bedtimeMinutes,
        SettingsPage.defaultBedtimeMinutes);
    expect(scheduler.lastSynced?.wakeMinutes, isNull, reason: '起床提醒还关着');
  });

  testWidgets('提醒时间与标题同行，并提供至少 44px 的点击区域', (tester) async {
    final scheduler = _FakeScheduler(grants: true);
    await pumpSettings(tester, scheduler);

    await tester.tap(reminderToggle(0));
    await tester.pumpAndSettle();
    echoSettings(bedtimeEnabled: true, wakeEnabled: true);
    await tester.pumpAndSettle();

    for (final width in [390.0, 1024.0]) {
      tester.view.physicalSize = Size(width, 1800);
      await tester.pumpAndSettle();
      for (final (title, minutes, toggleIndex) in [
        ('就寝提醒', SettingsPage.defaultBedtimeMinutes, 0),
        ('起床提醒', SettingsPage.defaultWakeMinutes, 1),
      ]) {
        final titleRect = tester.getRect(find.text(title));
        final timeRect = tester.getRect(find.text(minutesToClock(minutes)));
        final toggleRect = tester.getRect(reminderToggle(toggleIndex));
        expect(timeRect.left, greaterThan(titleRect.right));
        expect(timeRect.center.dy, closeTo(titleRect.center.dy, 1));
        expect(timeRect.center.dy, closeTo(toggleRect.center.dy, 1));
        expect(timeRect.right, lessThan(toggleRect.left));
      }
      expect(tester.takeException(), isNull);
    }

    final target = find.byKey(const ValueKey('bedtime-reminder-time'));
    expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
    expect(
      find.bySemanticsLabel(RegExp('修改就寝提醒时间')),
      findsOneWidget,
    );

    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(find.text('就寝提醒时间'), findsOneWidget);
    expect(find.byType(AppTimePicker), findsOneWidget);
  });

  testWidgets('关掉提醒时写回 false 且计划里那一项变成 null', (tester) async {
    // 先开再关。这一条同时覆盖两处**此前零覆盖**的路径：
    // ① `_syncReminders` 把关掉的那一项传 `null`（只测「从未开启」走不到）；
    // ② 关掉时把 `enabled` 写回 `false`（写不回去的话，关掉的提醒还会照响）。
    final scheduler = _FakeScheduler(grants: true);
    await pumpSettings(tester, scheduler);

    await tester.tap(reminderToggle(0));
    await tester.pumpAndSettle();
    // 必须回投：不回投的话界面上的开关永远显示「关」，第二次点击还会送出 `true`。
    echoSettings(bedtimeEnabled: true);
    await tester.pumpAndSettle();

    await tester.tap(reminderToggle(0));
    await tester.pumpAndSettle();

    final row = await database.getSettings();
    expect(row.bedtimeReminderEnabled, isFalse, reason: '关掉必须写回 false');
    expect(scheduler.lastSynced?.bedtimeMinutes, isNull,
        reason: '关掉的提醒不能再进计划，否则它还会照响');
  });

  testWidgets('权限被拒时给出可点的「去系统设置」入口', (tester) async {
    final scheduler = _FakeScheduler(current: ReminderPermission.denied);
    await pumpSettings(tester, scheduler);

    expect(find.textContaining('要使用睡眠提醒'), findsOneWidget);

    await tester.tap(find.textContaining('要使用睡眠提醒'));
    await tester.pumpAndSettle();
    expect(scheduler.settingsOpened, 1);
  });

  testWidgets('权限已授予时不显示「去系统设置」入口', (tester) async {
    final scheduler = _FakeScheduler(current: ReminderPermission.granted);
    await pumpSettings(tester, scheduler);

    expect(find.textContaining('要使用睡眠提醒'), findsNothing);
  });

  testWidgets('首次请求通知权限前不显示拒绝提示', (tester) async {
    final scheduler = _FakeScheduler(
      current: ReminderPermission.notDetermined,
      grants: true,
    );
    await pumpSettings(tester, scheduler);

    expect(find.textContaining('要使用睡眠提醒'), findsNothing);
    await tester.tap(reminderToggle(0));
    await tester.pumpAndSettle();
    expect((await database.getSettings()).bedtimeReminderEnabled, isTrue);
  });

  testWidgets('平台不支持时如实说明，不假装已开启', (tester) async {
    final scheduler = _FakeScheduler(current: ReminderPermission.unsupported);
    await pumpSettings(tester, scheduler);

    // 这一行**只在 denied 时出现**：unsupported 的成因可能是本设备取不到时区，
    // 与授权无关，说「未获得通知权限」是假话，而那个按钮点了也不会有反应。
    expect(find.textContaining('要使用睡眠提醒'), findsNothing);

    await tester.tap(reminderToggle(0));
    await tester.pumpAndSettle();

    final row = await database.getSettings();
    expect(row.bedtimeReminderEnabled, isFalse);
    expect(toastOf(tester), contains('无法安排本地通知'));
  });

  testWidgets('会话闹钟开着时，在设置页开提醒不会把 9002 排回来', (tester) async {
    // 前提：夜里会话在跑、闹钟开着，于是 9003 已排、日常起床提醒 9002 已被让位
    // （让位由启动路径 `reconcileReminders` 完成，这里只把状态摆好）。
    await database.saveActiveSession(
      ActiveSessionsCompanion.insert(
        id: 'active',
        startAtUtc: DateTime.utc(2026, 8, 30, 15, 14),
        wakeMinutes: SettingsPage.defaultWakeMinutes,
        alarmEnabled: const Value(true),
        createdAt: DateTime.utc(2026, 8, 30, 15, 14),
      ),
    );

    final scheduler = _FakeScheduler(grants: true);
    await pumpSettings(tester, scheduler);

    // 用户在设置页把起床提醒打开——`sync` 会把它排上，这正是被让位的那一项。
    await tester.tap(reminderToggle(1));
    await tester.pumpAndSettle();

    expect(scheduler.lastSynced?.wakeMinutes, SettingsPage.defaultWakeMinutes,
        reason: '偏好确实写进去并按计划重排了');
    expect(
      scheduler.liveIds,
      isNot(contains(ReminderScheduler.wakeId)),
      reason: '会话闹钟占着同一个钟点，9002 必须保持让位，否则同一分钟响两条',
    );
    expect(scheduler.liveIds, contains(ReminderScheduler.wakeAlarmId),
        reason: '让位之后会话闹钟本身要还在');
  });

  testWidgets('滚了轮再点「取消」，库里与计划都不变', (tester) async {
    final scheduler = _FakeScheduler(grants: true);
    await pumpSettings(tester, scheduler);

    // 先打开就寝提醒：时间那一行只在开关开着时出现。
    await tester.tap(reminderToggle(0));
    await tester.pumpAndSettle();
    echoSettings(bedtimeEnabled: true);
    await tester.pumpAndSettle();

    final before = await database.getSettings();
    final planBefore = scheduler.lastSynced;

    // 从常量算出界面上那行时钟，不重抄字面量——线上面板上的 22:30 若改了默认值，
    // 抄死的那一份只会让这条用例在找不到文字时失败，而失败原因与草稿无关。
    final defaultClock =
        '${(SettingsPage.defaultBedtimeMinutes ~/ 60).toString().padLeft(2, '0')}:'
        '${(SettingsPage.defaultBedtimeMinutes % 60).toString().padLeft(2, '0')}';

    await tester.tap(find.text(defaultClock));
    await tester.pumpAndSettle();

    // 滚轮。弹层里的滚动会立刻改写草稿，这正是这条用例要覆盖的那个草稿。
    await tester.drag(
      find.byType(WheelColumn).first,
      const Offset(0, -WheelColumn.itemExtent * 2),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    final after = await database.getSettings();
    expect(after.bedtimeReminderMinutes, before.bedtimeReminderMinutes,
        reason: '「取消」必须整条丢弃草稿：滚了轮再取消也不得落库');
    expect(scheduler.lastSynced?.bedtimeMinutes, planBefore?.bedtimeMinutes,
        reason: '没确认就不该重排，否则用户放弃的那个时刻照样会响');
  });

  /// 「删除全部本地数据」必须与结束/丢弃会话**共用同一套收尾**。
  ///
  /// 少了它，可达路径是：开始会话 → 开起床闹钟 → 收起会话页 → 设置里删除全部
  /// 本地数据。`active_sessions` 行被删了，但系统里的 9003 没人撤、被压着的
  /// 9002 也没人排回来——第二天早上 07:00 仍会弹「该起床了」，日常起床提醒要等到
  /// 下次冷启动才恢复。把 `_confirmDeleteAll` 里那次 `teardownSession` 删掉，
  /// 这条必须变红。
  testWidgets('删除全部本地数据：残留会话被清、闹钟与白噪音一并收尾', (tester) async {
    await database.saveActiveSession(
      ActiveSessionsCompanion.insert(
        id: 'active',
        startAtUtc: DateTime.utc(2026, 8, 30, 15, 14),
        wakeMinutes: SettingsPage.defaultWakeMinutes,
        alarmEnabled: const Value(true),
        createdAt: DateTime.utc(2026, 8, 30, 15, 14),
      ),
    );

    final scheduler = _FakeScheduler(grants: true);
    final player = _FakeNoisePlayer();
    await pumpDataManagement(tester, scheduler, player: player);

    await tester.scrollUntilVisible(find.text('删除全部本地数据'), 300);
    await tester.tap(find.text('删除全部本地数据'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();

    expect(await database.activeSession(), isNull, reason: '前提：会话行确实被清掉了');
    // 少了收尾，这两个 cancel 一个都不会发生：库里已经没有会话，9003 却仍排在
    // 系统里，第二天早上照样弹「该起床了」；9002 也继续被压着。
    expect(scheduler.calls, contains('cancel:9003'),
        reason: '残留的会话闹钟必须被撤掉，否则第二天早上仍会响');
    expect(scheduler.calls, contains('cancel:9002'),
        reason: '日常起床提醒必须重新推导排回，不能继续被残留会话压着');
    expect(player.calls, contains('stop'), reason: '会话没了白噪音不该还在响');
  });
}
