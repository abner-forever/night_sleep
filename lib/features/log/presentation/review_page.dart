import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_shell.dart';
import '../../../app/app_toast.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_loading_indicator.dart';
import '../../../core/widgets/app_basics.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/feature_icon.dart';
import '../../../core/widgets/ios_controls.dart';
import '../../../core/widgets/quiet_surface.dart';
import '../../../core/widgets/rolling_number.dart';
import '../../../core/widgets/wheel_picker.dart';
import '../../sleep/data/sleep_repository.dart';
import '../../sleep/presentation/widgets/sleep_records_error.dart';
import '../../sleep/domain/sleep_entry.dart';
import '../../sleep/domain/sleep_math.dart';
import '../../sleep/domain/sleep_quality.dart';
import '../../sleep/domain/sleep_score.dart';
import '../../sleep/domain/sleep_window.dart';
import '../../sleep/presentation/widgets/sleep_feedback_card.dart';
import 'review_night_picker.dart';

/// 回顾 Tab：给已经存在的一晚补充时间、感受、事件和备注。
///
/// 页面默认指向最近一条真实记录。演示数据不会被当作用户记录改写；需要补录时
/// 走 `/log/new`。
class ReviewPage extends ConsumerStatefulWidget {
  const ReviewPage({super.key});

  @override
  ConsumerState<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends ConsumerState<ReviewPage> {
  /// 只存 id，不存记录对象；刷新后仍能回到最新版本。
  String? _selectedId;

  SleepEntry? _resolve(List<SleepEntry> entries) {
    final id = _selectedId;
    if (id != null) {
      for (final entry in entries) {
        if (entry.id == id) return entry;
      }
    }
    return entries.isEmpty ? null : entries.first;
  }

  Future<void> _pickNight(List<SleepEntry> entries, SleepEntry current) async {
    final picked = await showReviewNightPicker(
      context,
      entries: entries,
      currentId: current.id,
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedId = picked.id);
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(sleepEntriesProvider);
    final inset = EdgeInsets.only(
      top: pageTopInset(context),
      bottom: pageBottomInset(context),
      left: pageGutter(context),
      right: pageGutter(context),
    );

    return entries.when(
      loading: () => Padding(
        padding: inset,
        child: const Center(
            child: AppLoadingIndicator(semanticsLabel: '正在读取睡眠记录')),
      ),
      error: (_, __) => ListView(
        padding: inset,
        children: [
          SleepRecordsError(
            icon: AppIcons.moon(
              size: 30,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ),
      data: (records) => _content(context, records, inset),
    );
  }

  Widget _content(
    BuildContext context,
    List<SleepEntry> records,
    EdgeInsets inset,
  ) {
    final real =
        records.where((entry) => entry.source != AppConfig.demoSource).toList();
    final selected = _resolve(real);
    if (selected == null) {
      return _NoNightState(hasDemoData: records.isNotEmpty, inset: inset);
    }

    return ListView(
      padding: inset,
      children: [
        const PageHeading(title: '睡眠回顾'),
        const SizedBox(height: 14),
        _ReviewEditor(
          key: ValueKey(selected.id),
          entry: selected,
          onPickNight: () => _pickNight(real, selected),
        ),
      ],
    );
  }
}

/// 空状态：没有可回顾的真实记录。
class _NoNightState extends StatelessWidget {
  const _NoNightState({required this.hasDemoData, required this.inset});

  final bool hasDemoData;
  final EdgeInsets inset;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final theme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideBySide = constraints.maxWidth - inset.horizontal >= 500 &&
            MediaQuery.textScalerOf(context).scale(16) <= 21;
        final alignment = sideBySide ? TextAlign.start : TextAlign.center;
        final illustration = Container(
          width: 124,
          height: 124,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tokens.accentSoft,
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          child: AppIcons.reviewJournal(size: 92, color: tokens.accent),
        );
        final details = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
              sideBySide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                '还没有可回顾的记录',
                textAlign: alignment,
                style: theme.headlineSmall,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasDemoData ? '目前只有演示数据。补录一晚后，就能在这里回顾。' : '记录一晚睡眠后，就能在这里回顾。',
              textAlign: alignment,
              style: theme.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: 22),
            AppButton(
              label: '手动补录某一晚',
              onTap: () => context.push('/log/new'),
              variant: AppButtonVariant.filled,
              leading: AppIcons.pen(size: 16, color: brandActionInk),
            ),
          ],
        );

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding:
                  EdgeInsets.fromLTRB(inset.left, inset.top, inset.right, 0),
              sliver:
                  const SliverToBoxAdapter(child: PageHeading(title: '睡眠回顾')),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(inset.left, 24, inset.right, 0),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.only(bottom: inset.bottom),
                  child: Align(
                    alignment: const Alignment(0, -0.32),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: QuietSurface(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 32),
                        tint: tokens.bgCardSolid,
                        child: sideBySide
                            ? Row(
                                children: [
                                  illustration,
                                  const SizedBox(width: 28),
                                  Expanded(child: details),
                                ],
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  illustration,
                                  const SizedBox(height: 22),
                                  details
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReviewEditor extends ConsumerStatefulWidget {
  const _ReviewEditor({
    super.key,
    required this.entry,
    required this.onPickNight,
  });

  final SleepEntry entry;
  final VoidCallback onPickNight;

  @override
  ConsumerState<_ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends ConsumerState<_ReviewEditor> {
  late SleepQuality? _quality;
  late LoggedEvents _events;
  late final TextEditingController _notesController;
  late final String _originalDate;
  late final String _originalBedtime;
  late final String _originalWakeTime;
  late String _date;
  late String _bedtime;
  late String _wakeTime;
  bool _saving = false;

  SleepEntry get _entry => widget.entry;

  SleepWindow get _window => buildSleepWindow(
        wakeDate: parseIsoDate(_date, _entry.wakeLocal),
        bedtime: _bedtime,
        wakeTime: _wakeTime,
      );

  bool get _timingChanged =>
      _date != _originalDate ||
      _bedtime != _originalBedtime ||
      _wakeTime != _originalWakeTime;

  @override
  void initState() {
    super.initState();
    _quality = _entry.quality;
    _events = _entry.loggedEvents;
    _notesController = TextEditingController(text: _entry.notes);
    _originalDate = formatIsoDate(_entry.wakeLocal);
    _originalBedtime = formatClock(_entry.bedtimeLocal);
    _originalWakeTime = formatClock(_entry.wakeLocal);
    _date = _originalDate;
    _bedtime = _originalBedtime;
    _wakeTime = _originalWakeTime;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePickerSheet(
      context: context,
      title: '选择日期',
      value: _date,
    );
    if (!mounted || date == null) return;
    setState(() => _date = date);
  }

  Future<void> _pickTime({required bool bedtime}) async {
    final minutes = await showTimePickerSheet(
      context: context,
      title: bedtime ? '入睡时间' : '起床时间',
      minutes: clockToMinutes(bedtime ? _bedtime : _wakeTime),
    );
    if (!mounted || minutes == null) return;
    final time = minutesToClock(minutes);
    setState(() {
      if (bedtime) {
        _bedtime = time;
      } else {
        _wakeTime = time;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final window = _window;
    if (_timingChanged && !window.isPlausible) {
      ref
          .read(toastProvider.notifier)
          .show('睡眠时长需要在 0 到 24 小时之间。', type: ToastType.warning);
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(sleepRepositoryProvider).save(
            id: _entry.id,
            startAtUtc: _timingChanged ? window.startAtUtc : _entry.startAtUtc,
            endAtUtc: _timingChanged ? window.endAtUtc : _entry.endAtUtc,
            timeZoneId: _timingChanged ? window.timeZoneId : _entry.timeZoneId,
            quality: _quality,
            notes: _notesController.text.trim(),
            events: _events,
            source: _entry.source,
            // 留空 = 保持已有阶段不变。补感受或改时间都不能抹掉设备测量。
          );
      if (!mounted) return;
      setState(() => _saving = false);
      ref
          .read(toastProvider.notifier)
          .show('已更新这一晚的感受。', type: ToastType.success);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ref
          .read(toastProvider.notifier)
          .show('保存失败：$error', type: ToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final window = _window;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 720;
            final available = constraints.maxWidth - (wide ? 28 : 0);
            final left = SizedBox(
              width: wide ? available / 2.2 : available,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ReviewNightSummary(
                    date: formatDate(_entry.wakeLocal),
                    source: _entry.source,
                    minutes: (window.durationHours * 60).round(),
                    onTap: widget.onPickNight,
                  ),
                  const SizedBox(height: 18),
                  const SectionHeader('睡眠时间'),
                  IosListGroup(
                    quiet: true,
                    children: [
                      _FieldRow(
                        label: '日期',
                        value: _date,
                        onTap: _pickDate,
                      ),
                      _FieldRow(
                        label: '入睡时间',
                        value: _bedtime,
                        onTap: () => _pickTime(bedtime: true),
                      ),
                      _FieldRow(
                        label: '起床时间',
                        value: _wakeTime,
                        onTap: () => _pickTime(bedtime: false),
                      ),
                    ],
                  ),
                ],
              ),
            );
            final right = SizedBox(
              width: wide ? available / 2.2 * 1.2 : available,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SleepFeedbackCard(
                    quality: _quality,
                    events: _events,
                    onQualityChanged: (quality) =>
                        setState(() => _quality = quality),
                    onEventsChanged: (events) =>
                        setState(() => _events = events),
                    eventKeyPrefix: 'review-event',
                  ),
                  const SizedBox(height: 20),
                  const _ReviewSectionHeading(title: '备注', hint: '选填'),
                  QuietSurface(
                    borderRadius: BorderRadius.circular(AppRadii.panel),
                    child: TextField(
                      controller: _notesController,
                      maxLines: 3,
                      style: TextStyle(
                        fontSize: 14,
                        color: tokens.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: '记下昨晚的感受',
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: tokens.textMuted,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );

            return Flex(
              direction: wide ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                left,
                SizedBox(width: wide ? 28 : 0, height: wide ? 0 : 24),
                right,
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _ReviewSaveAction(
          saving: _saving,
          onTap: _saving ? null : _save,
        ),
        const SizedBox(height: 8),
        const _ManualEntryLink(),
      ],
    );
  }
}

class _ReviewNightSummary extends StatelessWidget {
  const _ReviewNightSummary({
    required this.date,
    required this.source,
    required this.minutes,
    required this.onTap,
  });

  final String date;
  final String source;
  final int minutes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final (sourceLabel, sourceIcon, sourceColor) = switch (source) {
      'session' => ('睡眠会话', FeatureIcon.sleep, tokens.accentViolet),
      'import' => ('导入', FeatureIcon.importedRecord, tokens.accentBlue),
      _ => ('手动记录', FeatureIcon.manualRecord, tokens.good),
    };
    final number = AppTheme.num(context, size: 35, weight: FontWeight.w600);
    final unit = TextStyle(fontSize: 14, color: tokens.textSecondary);
    return QuietSurface(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('睡眠时长',
                        style: TextStyle(
                            fontSize: 13, color: tokens.textSecondary)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        sourceIcon.build(size: 16, color: sourceColor),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text('来自：$sourceLabel',
                              style: TextStyle(
                                  fontSize: 12, color: tokens.textSecondary)),
                        ),
                      ],
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    for (final (value, suffix) in [
                      if (minutes >= 60) (minutes ~/ 60, '小时'),
                      if (minutes < 60 || minutes % 60 != 0)
                        (minutes % 60, '分钟'),
                    ])
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          RollingNumber('$value', style: number),
                          const SizedBox(width: 3),
                          Text(suffix, style: unit),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 2,
            child: AppButton(
              key: const ValueKey('review-night-selector'),
              label: date,
              variant: AppButtonVariant.tonal,
              semanticLabel: '换一晚回顾',
              onTap: onTap,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              textStyle: Theme.of(context).textTheme.titleMedium,
              trailing: AppIcons.chevronDown(
                  size: 20, color: tokens.accent, strokeWidth: 2),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewSaveAction extends StatelessWidget {
  const _ReviewSaveAction({required this.saving, required this.onTap});

  final bool saving;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      key: const ValueKey('review-save'),
      label: saving ? '保存中…' : '保存补充',
      onTap: onTap,
      loading: saving,
      variant: AppButtonVariant.filled,
      minHeight: 54,
    );
  }
}

class _ReviewSectionHeading extends StatelessWidget {
  const _ReviewSectionHeading({
    required this.title,
    this.hint,
  });

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
          ),
          if (hint != null)
            Text(
              hint!,
              style: TextStyle(fontSize: 12, color: tokens.textSecondary),
            ),
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return IosListItem(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            key: ValueKey('review-time-label-cell-$label'),
            child: Text(
              key: ValueKey('review-time-label-$label'),
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: tokens.textPrimary,
              ),
            ),
          ),
          Expanded(
            key: ValueKey('review-time-value-cell-$label'),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: RollingNumber(
                    value,
                    alignment: Alignment.centerRight,
                    style: AppTheme.num(
                      context,
                      size: 14,
                      weight: FontWeight.w600,
                      color: tokens.accent,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                AppIcons.chevronRight(
                  size: 16,
                  color: tokens.borderStrong,
                  strokeWidth: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualEntryLink extends StatelessWidget {
  const _ManualEntryLink();

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Center(
      child: AppButton(
        label: '手动补录某一晚',
        onTap: () => context.push('/log/new'),
        trailing: AppIcons.chevronRight(size: 14, color: tokens.accent),
      ),
    );
  }
}
