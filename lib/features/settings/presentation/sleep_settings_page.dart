import 'package:drift/drift.dart' hide Column;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app.dart';
import '../../../app/app_toast.dart';
import '../../../app/night_recording.dart';
import '../../../app/reminder_permission.dart';
import '../../../app/reminder_sync.dart';
import '../../../core/database/app_database.dart';
import '../../../core/platform/app_settings.dart';
import '../../../core/platform/reminders.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_basics.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/hero_surface.dart';
import '../../../core/widgets/ios_controls.dart';
import '../../../core/widgets/rolling_number.dart';
import '../../../core/widgets/subpage.dart';
import '../../../core/widgets/wheel_picker.dart';
import '../../sleep/data/clip_store.dart';
import '../../sleep/data/night_recorder.dart';
import '../../sleep/data/sleep_repository.dart';
import '../data/app_cache.dart';
import 'settings_page.dart';
import 'widgets/wake_slider.dart';
import 'widgets/settings_footnote.dart';

/// 麦克风权限最近一次被拒的观测。
///
/// **不能像 [reminderPermissionProvider] 那样在 build 时查询**：`record` 的
/// `hasPermission()` 在 iOS 上**本身就会弹权限框**，拿它当纯查询用，一进
/// 设置页就会向用户要权限。所以这里没有可读的权限状态，只在用户拨开关被拒之后记
/// 一笔，好把「去系统设置」那一行显示出来。
final microphonePermissionDeniedProvider = StateProvider<bool>((ref) => false);

/// 「声音检测」区块的当前录音占用读数。
///
/// 单独一个 provider 而不是塞进页面 State：读不到占用要如实显示「读不到」
/// （`AsyncError`），删完全部录音之后 `invalidate` 一下就能重新量——加载 / 错误 /
/// 数据三态由 provider 天然表达。`autoDispose` 是为了每次进这一页都重新量一次，
/// 而不是把上次进页面时的读数一直缓存着。
final recordingUsageProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(clipFileStoreProvider).totalBytes();
});

/// 睡眠设置（`/settings/sleep`）。
///
/// v3.5 起从设置根页收进这一页，原型把三块放在一起：**每晚睡眠目标**、
/// **提醒**、**声音检测**。就寝 / 起床提醒的读写与调度逻辑是从设置根页
/// 原样搬过来的，行为一个字没改（含权限被拒时不写偏好、开关回弹）。
class SleepSettingsPage extends ConsumerWidget {
  const SleepSettingsPage({super.key});

  Future<void> _update(WidgetRef ref, AppSettingsCompanion values) {
    return ref.read(databaseProvider).updateSettings(values);
  }

  /// 切换一个提醒开关。
  ///
  /// 开启前先走 [ensureNotificationPermission]：被拒（或平台根本安排不了）时它
  /// **不改动已存的偏好**并返回 false，这里直接返回，让开关自己弹回去——一个写着
  /// 「开」却什么都不会响的偏好，正是规格书要消灭的那类假状态。
  Future<void> _setReminder(
    BuildContext context,
    WidgetRef ref, {
    required bool bedtime,
    required bool value,
  }) async {
    if (value &&
        !await ensureNotificationPermission(context, ref, target: '提醒')) {
      return;
    }

    // **打开时把界面显示的那个时刻一并落库。**
    //
    // `*ReminderMinutes` 是可空列，且全新安装时是 NULL——全项目没有任何地方给它
    // 播种，界面只是用 `?? 默认值` 显示了一个从没存过的时刻。若这里只写 enabled，
    // 计划里就没有这一项：`sync` 只 cancel、不 schedule，开关显示「开」却永远不会响。
    // 那正是规格书要消灭的假状态，而且启动回收也救不了它（回收只在权限为 `denied`
    // 且偏好为真时才动手）。
    final stored = await ref.read(databaseProvider).getSettings();
    final minutes = bedtime
        ? (stored.bedtimeReminderMinutes ?? SettingsPage.defaultBedtimeMinutes)
        : (stored.wakeReminderMinutes ?? SettingsPage.defaultWakeMinutes);

    await _update(
      ref,
      bedtime
          ? AppSettingsCompanion(
              bedtimeReminderEnabled: Value(value),
              bedtimeReminderMinutes: Value(minutes),
            )
          : AppSettingsCompanion(
              wakeReminderEnabled: Value(value),
              wakeReminderMinutes: Value(minutes),
            ),
    );
    ref.invalidate(reminderPermissionProvider);
    await _syncReminders(ref);
  }

  /// 把已调度的通知重排成与数据库里的偏好一致。
  ///
  /// 走 [syncAllReminders] 而不是直接调 [ReminderScheduler.sync]：日常提醒与会话闹钟
  /// 必须成对推导。只调 `sync` 会把会话闹钟开着时本该让位的 9002 排回来（同一分钟
  /// 响两条）；只调 `syncSessionAlarm` 又会让 9002 再也不回来。
  ///
  /// 刻意**不复用** `reconcileReminders`：那条启动路径带着「权限为 `denied` 就回收
  /// 偏好」的分支，会在这里把用户刚改的开关写回 false，还会用 try/catch 吞掉异常；
  /// 这一页有自己的权限处理（开启前先申请、失败就弹回开关），不该被启动路径的回收
  /// 策略覆盖。
  Future<void> _syncReminders(WidgetRef ref) async {
    await syncAllReminders(
      ref.read(databaseProvider),
      ref.read(reminderSchedulerProvider),
    );
  }

  /// 切换夜间声音录制开关。
  ///
  /// 与提醒开关同一套结构（开启前先申请、被拒则不落库、让开关自己弹回去），但走的
  /// 是**另一条权限链**：录音的闸口是麦克风，不是通知。被拒时把
  /// [microphonePermissionDeniedProvider] 置真，下面据此显示「去系统设置」那一行。
  ///
  /// **不复用 `reminders.dart` 的 `openSystemSettings()`**：那个跳的是通知设置页，
  /// 到不了麦克风。
  Future<void> _setSoundRecording(
    BuildContext context,
    WidgetRef ref, {
    required bool value,
  }) async {
    if (value) {
      final granted = await ref.read(nightRecorderProvider).ensurePermission();
      if (!granted) {
        if (!context.mounted) return;
        ref.read(microphonePermissionDeniedProvider.notifier).state = true;
        ref.read(toastProvider.notifier).show(
              '没有获得麦克风权限，夜间声音录制未开启。可在系统设置中允许「夜深」使用麦克风。',
              type: ToastType.warning,
            );
        return;
      }
      // 拿到权限了就把上一次的拒绝提示撤掉。
      ref.read(microphonePermissionDeniedProvider.notifier).state = false;
    }

    await _update(
      ref,
      AppSettingsCompanion(soundRecordingEnabled: Value(value)),
    );
    // **写完必须让录音重新对齐。** 用户完全可能在会话进行中（收起会话页）跑到这里
    // 把开关关掉；不叫这一声，麦克风会一直录到这一晚结束——一个「已经关掉却还在录」
    // 的麦克风，是这一整块最不能有的状态。打开同理，否则要等到下一次白噪音变化或
    // 重启才生效。
    await ref.read(nightRecordingControllerProvider.notifier).refresh();
  }

  /// 「删除全部录音」：二次确认后删文件、删片段行，并让界面重读。
  ///
  /// 只删 `source = 'recording'` 的片段行（演示片段随演示数据走），睡眠记录本身
  /// 不受影响。删完 `invalidate` 两处：占用读数要重新量，详情页读的
  /// `sleepEntriesProvider` 要重新拉——片段表与记录表是两张表，不失效的话删完还挂着
  /// 旧片段。
  Future<void> _deleteAllRecordings(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '删除全部录音？',
      message: '已录到的声音片段文件会被永久删除，此操作无法撤销；睡眠记录与睡眠阶段不受影响。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (confirmed != true) return;

    try {
      await ref.read(clipFileStoreProvider).deleteAll();
      await ref.read(databaseProvider).deleteAllRecordingClips();
      // **当前会话还没入库的那几条也要一起清指针。** 它们的文件刚被删掉，但
      // `deleteAllRecordingClips()` 只动库里的行——会话行里那份清单还指着已经不存在
      // 的文件。不清的话，这一晚结束时写进的片段行会声称音频还在，用户点回放才发现
      // 文件没了。
      await ref
          .read(nightRecordingControllerProvider.notifier)
          .forgetRecordings();
      ref.invalidate(recordingUsageProvider);
      ref.invalidate(sleepEntriesProvider);
      if (!context.mounted) return;
      ref
          .read(toastProvider.notifier)
          .show('已删除全部录音片段。', type: ToastType.success);
    } on Object {
      if (!context.mounted) return;
      ref
          .read(toastProvider.notifier)
          .show('删除失败，请稍后再试。', type: ToastType.error);
    }
  }

  Future<void> _pickReminderTime(
    BuildContext context,
    WidgetRef ref, {
    required bool bedtime,
    required int currentMinutes,
  }) async {
    final minutes = await showTimePickerSheet(
      context: context,
      title: bedtime ? '就寝提醒时间' : '起床提醒时间',
      minutes: currentMinutes,
    );
    if (minutes == null || !context.mounted) return;

    await _update(
      ref,
      bedtime
          ? AppSettingsCompanion(bedtimeReminderMinutes: Value(minutes))
          : AppSettingsCompanion(wakeReminderMinutes: Value(minutes)),
    );
    await _syncReminders(ref);
  }

  /// 把小时数写成界面与读屏共用的文字：「8 小时」「8 小时 30 分钟」。
  static String formatGoal(double hours) {
    final whole = hours.floor();
    final minutes = ((hours - whole) * 60).round();
    return minutes == 0 ? '$whole 小时' : '$whole 小时 $minutes 分钟';
  }

  /// 目标落在推荐区间内的一句反馈。
  static String goalFeedback(double hours) {
    if (hours >= 7 && hours <= 9) return '在成年人推荐的睡眠范围内';
    return hours < 7 ? '再多睡一会儿会更有利于恢复' : '充足睡眠，也要保持规律作息';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final settings = ref.watch(settingsProvider).valueOrNull;

    final goalHours = (settings?.sleepGoalMinutes ?? 480) / 60;
    final bedtimeEnabled = settings?.bedtimeReminderEnabled ?? false;
    final wakeEnabled = settings?.wakeReminderEnabled ?? false;
    final bedtimeMinutes =
        settings?.bedtimeReminderMinutes ?? SettingsPage.defaultBedtimeMinutes;
    final wakeMinutes =
        settings?.wakeReminderMinutes ?? SettingsPage.defaultWakeMinutes;
    final soundEnabled = settings?.soundRecordingEnabled ?? false;
    final permission = ref.watch(reminderPermissionProvider).valueOrNull;
    final micDenied = ref.watch(microphonePermissionDeniedProvider);
    final usage = ref.watch(recordingUsageProvider);

    return Subpage(
      title: '睡眠设置',
      children: [
        // ── 每晚睡眠目标 ─────────────────────────────────────────────────────
        const SectionHeader('每晚睡眠目标'),
        HeroSurface(
          borderRadius: BorderRadius.circular(AppRadii.panel),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          borderColor: tokens.cardEdge,
          gradient: LinearGradient(colors: [tokens.bgCard, tokens.bgCard]),
          shadow: tokens.quietShadow,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _GoalValue(hours: goalHours)),
                  const SizedBox(width: 12),
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.accentSoft,
                    ),
                    child: AppIcons.moon(size: 30, color: tokens.accent),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                goalFeedback(goalHours),
                style: TextStyle(fontSize: 13, color: tokens.textSecondary),
              ),
              const SizedBox(height: 8),
              WakeSlider(
                value: goalHours,
                format: formatGoal,
                onChanged: (hours) => _update(
                  ref,
                  AppSettingsCompanion(
                    sleepGoalMinutes: Value((hours * 60).round()),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              const Row(
                children: [
                  Expanded(
                    child: _GoalScaleLabel('5 小时'),
                  ),
                  Expanded(
                    flex: 2,
                    child: _GoalScaleLabel(
                      '推荐 7–9 小时',
                      accent: true,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(
                    child: _GoalScaleLabel('12 小时', textAlign: TextAlign.end),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final hours in const [7, 8, 9]) ...[
                    if (hours != 7) const SizedBox(width: 8),
                    Expanded(
                      child: _GoalPreset(
                        hours: hours,
                        selected: goalHours == hours,
                        onTap: () => _update(
                          ref,
                          AppSettingsCompanion(
                            sleepGoalMinutes: Value(hours * 60),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // ── 提醒 ────────────────────────────────────────────────────────────
        const SectionHeader('提醒'),
        IosListGroup(
          quiet: true,
          children: [
            IosListItem(
              child: Row(
                children: [
                  ListIconBadge(
                    background: tokens.accentSoft,
                    size: 36,
                    child: AppIcons.bed(
                        size: 17, color: tokens.accent, strokeWidth: 1.8),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ReminderLabel(
                      key: const ValueKey('bedtime-reminder-time'),
                      title: '就寝提醒',
                      enabled: bedtimeEnabled,
                      time: minutesToClock(bedtimeMinutes),
                      color: tokens.accent,
                      semanticLabel:
                          '修改就寝提醒时间 ${minutesToClock(bedtimeMinutes)}',
                      onTap: () => _pickReminderTime(
                        context,
                        ref,
                        bedtime: true,
                        currentMinutes: bedtimeMinutes,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IosToggle(
                    value: bedtimeEnabled,
                    semanticLabel: '就寝提醒',
                    onChanged: (value) => _setReminder(
                      context,
                      ref,
                      bedtime: true,
                      value: value,
                    ),
                  ),
                ],
              ),
            ),
            IosListItem(
              child: Row(
                children: [
                  ListIconBadge(
                    background: tokens.accentViolet.withValues(alpha: 0.13),
                    size: 36,
                    child: AppIcons.sun(
                        size: 17, color: tokens.accentViolet, strokeWidth: 1.8),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ReminderLabel(
                      key: const ValueKey('wake-reminder-time'),
                      title: '起床提醒',
                      enabled: wakeEnabled,
                      time: minutesToClock(wakeMinutes),
                      color: tokens.accentViolet,
                      semanticLabel: '修改起床提醒时间 ${minutesToClock(wakeMinutes)}',
                      onTap: () => _pickReminderTime(
                        context,
                        ref,
                        bedtime: false,
                        currentMinutes: wakeMinutes,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IosToggle(
                    value: wakeEnabled,
                    semanticLabel: '起床提醒',
                    onChanged: (value) => _setReminder(
                      context,
                      ref,
                      bedtime: false,
                      value: value,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        // **只在 `denied` 时显示这一行。**
        //
        // 不看「不是 granted」：`unsupported` 时这行文案（「未获得通知权限」）是**假话**
        // ——那台设备上取不到可用时区，是应用侧的问题，跟权限无关；而且那个按钮点了也
        // 不会有任何反应（`openSystemSettings()` 在 `!_ready` 时直接返回）。一行假话
        // 加一个无效按钮，比不给提示更糟。
        //
        if (permission == ReminderPermission.denied) ...[
          const SizedBox(height: 10),
          IosListGroup(
            quiet: true,
            onTap: () =>
                ref.read(reminderSchedulerProvider).openSystemSettings(),
            semanticLabel: '去系统设置开启通知权限',
            children: [
              IosListItem(
                haptic: false,
                child: Row(
                  children: [
                    AppIcons.bed(
                        size: 16, color: tokens.textMuted, strokeWidth: 1.8),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '要使用睡眠提醒，请在系统设置中允许「夜深」发送通知。',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                    AppIcons.chevronRight(
                        size: 16, color: tokens.borderStrong, strokeWidth: 2),
                  ],
                ),
              ),
            ],
          ),
        ],
        const SettingsFootnote('提醒会根据设置的时间在本机发送通知。'),
        const SizedBox(height: 22),

        // ── 声音检测 ────────────────────────────────────────────────────────
        const SectionHeader('声音检测'),
        IosListGroup(
          quiet: true,
          children: [
            IosListItem(
              child: Row(
                children: [
                  ListIconBadge(
                    background: tokens.accentViolet.withValues(alpha: 0.13),
                    size: 36,
                    child: AppIcons.snore(
                      size: 17,
                      color: tokens.accentViolet,
                      strokeWidth: 1.8,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '夜间声音录制',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        // 与真实能力一致：录到的是「有声响的片段」，**不做任何自动
                        // 识别**，标注由用户听完之后自己做。新版原型那句「检测打鼾、
                        // 梦话并生成洞察」是我们没有的能力，照抄就是让应用当场说谎
                        // （产品红线，规格 §三 / §九）。
                        Text(
                          '有声响的片段仅存本机，可在睡眠记录中试听和标注',
                          style:
                              TextStyle(fontSize: 12, color: tokens.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IosToggle(
                    value: soundEnabled,
                    semanticLabel: '夜间声音录制',
                    onChanged: (value) =>
                        _setSoundRecording(context, ref, value: value),
                  ),
                ],
              ),
            ),
            // 占用读数：读不到就如实说读不到，不显示一个编出来的「0 B」。
            IosListItem(
              haptic: false,
              child: Row(
                children: [
                  ListIconBadge(
                    background: tokens.bgMuted,
                    size: 36,
                    child: AppIcons.wave(
                        size: 17, color: tokens.textMuted, strokeWidth: 1.7),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '当前录音占用',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _usageSubtitle(usage),
                          style:
                              TextStyle(fontSize: 12, color: tokens.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            IosListItem(
              onTap: () => _deleteAllRecordings(context, ref),
              child: Row(
                children: [
                  ListIconBadge(
                    // 令牌里只有 danger、没有 dangerSoft，低透明度底色按既有做法现算。
                    background: tokens.danger.withValues(alpha: 0.12),
                    size: 36,
                    child: AppIcons.trash(
                        size: 17, color: tokens.danger, strokeWidth: 1.8),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '删除全部录音',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: tokens.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        // **只在真的被拒过之后显示。** `record` 的 `hasPermission()` 本身会弹权限框，
        // 没法当纯查询用，所以这里没有可读的权限状态，只有用户拨开关被拒这一条触发点。
        if (micDenied) ...[
          const SizedBox(height: 10),
          IosListGroup(
            quiet: true,
            onTap: () => ref.read(appSettingsLauncherProvider).open(),
            semanticLabel: '去系统设置开启麦克风权限',
            children: [
              IosListItem(
                haptic: false,
                child: Row(
                  children: [
                    AppIcons.snore(
                        size: 16, color: tokens.textMuted, strokeWidth: 1.8),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '未获得麦克风权限。夜间声音录制需要麦克风才能录下声响，'
                        '请到这里允许「夜深」使用麦克风。',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                    AppIcons.chevronRight(
                        size: 16, color: tokens.borderStrong, strokeWidth: 2),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// 占用读数的那行副标题。
  ///
  /// 三态都必须来自真实的读取结果：加载中说「正在计算」，**读不到就说读不到**，
  /// 绝不用一个编出来的「0 B」把失败伪装成「已经清干净了」（与「清除缓存」同一条规则）。
  static String _usageSubtitle(AsyncValue<int> usage) {
    return usage.when(
      loading: () => '正在计算占用…',
      error: (_, __) => '暂时读不到占用',
      data: (bytes) =>
          bytes == 0 ? '还没有录到片段' : '已录片段占用的空间 · ${formatCacheSize(bytes)}',
    );
  }
}

class _ReminderLabel extends StatelessWidget {
  const _ReminderLabel({
    super.key,
    required this.title,
    required this.enabled,
    required this.time,
    required this.color,
    required this.semanticLabel,
    required this.onTap,
  });

  final String title;
  final bool enabled;
  final String time;
  final Color color;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runAlignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: tokens.textPrimary,
            ),
          ),
          if (enabled)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcons.clock(
                  size: 13,
                  color: color,
                  strokeWidth: 1.8,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: RollingNumber(
                    time,
                    style: AppTheme.num(
                      context,
                      size: 12,
                      weight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                AppIcons.chevronRight(
                  size: 12,
                  color: color,
                  strokeWidth: 2,
                ),
              ],
            ),
        ],
      ),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: enabled
          ? Pressable(
              haptic: false,
              semanticLabel: semanticLabel,
              onTap: onTap,
              child: content,
            )
          : content,
    );
  }
}

/// 睡眠目标的数字和单位分别对齐。
class _GoalValue extends StatelessWidget {
  const _GoalValue({required this.hours});

  final double hours;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final whole = hours.floor();
    final minutes = ((hours - whole) * 60).round();

    final unit = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: tokens.textSecondary,
    );

    final number = AppTheme.num(
      context,
      size: 58,
      weight: FontWeight.w700,
      letterSpacing: -1,
    );
    final minutePart = minutes == 0
        ? const SizedBox.shrink(key: ValueKey(false))
        : Row(
            key: const ValueKey(true),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const SizedBox(width: 4),
              RollingNumber('$minutes', style: number),
              const SizedBox(width: 3),
              Text('分钟', style: unit),
            ],
          );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: SleepSettingsPage.formatGoal(hours),
      excludeSemantics: true,
      child: FittedBox(
        alignment: AlignmentDirectional.centerStart,
        fit: BoxFit.scaleDown,
        child: Row(
          key: const ValueKey('sleep-goal-value'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            RollingNumber('$whole', style: number),
            const SizedBox(width: 3),
            Text('小时', style: unit),
            if (reduceMotion)
              minutePart
            else
              AnimatedSwitcher(
                duration: AppDurations.control,
                switchInCurve: AppMotion.standardCurve,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SizeTransition(
                    axis: Axis.horizontal,
                    alignment: AlignmentDirectional.centerStart,
                    sizeFactor: animation,
                    child: child,
                  ),
                ),
                child: minutePart,
              ),
          ],
        ),
      ),
    );
  }
}

/// 滑块刻度和推荐范围。
class _GoalScaleLabel extends StatelessWidget {
  const _GoalScaleLabel(
    this.text, {
    this.accent = false,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final bool accent;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Text(
      text,
      textAlign: textAlign,
      style: TextStyle(
        fontSize: 12,
        fontWeight: accent ? FontWeight.w600 : FontWeight.w400,
        color: accent ? tokens.accent : tokens.textMuted,
      ),
    );
  }
}

/// 7 / 8 / 9 小时的快捷按钮。
class _GoalPreset extends StatelessWidget {
  const _GoalPreset({
    required this.hours,
    required this.selected,
    required this.onTap,
  });

  final int hours;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return AppButton(
      label: '$hours 小时',
      selected: selected,
      onTap: onTap,
      variant: selected ? AppButtonVariant.tonal : AppButtonVariant.text,
      foregroundColor: selected ? tokens.accent : tokens.textSecondary,
      backgroundColor: selected ? tokens.accentSoft : tokens.bgInput,
      textStyle: const TextStyle(fontSize: 14),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    );
  }
}
