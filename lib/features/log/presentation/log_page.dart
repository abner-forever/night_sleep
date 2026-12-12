import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_toast.dart';
import '../../../core/platform/haptics.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_basics.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/ios_controls.dart';
import '../../../core/widgets/rolling_number.dart';
import '../../../core/widgets/quiet_surface.dart';
import '../../../core/widgets/subpage.dart';
import '../../../core/widgets/wheel_picker.dart';
import '../../sleep/data/sleep_repository.dart';
import '../../sleep/domain/sleep_entry.dart';
import '../../sleep/domain/sleep_quality.dart';
import '../../sleep/domain/sleep_score.dart';
import '../../sleep/domain/sleep_window.dart';
import '../../sleep/presentation/widgets/sleep_summary.dart';
import '../../sleep/presentation/widgets/sleep_feedback_card.dart';
import '../../sleep/presentation/widgets/stage_style.dart';
import 'review_duration_hero.dart';

/// 手动补录 / 编辑记录表单。
///
/// Duration is never typed: it is derived from the two times, and the form
/// validates that the window is physically plausible before saving.
///
/// The same form serves both jobs. With [editing] set it comes up pre-filled and
/// saves back onto that record's id. Either way it is now **only** ever reached
/// as a pushed route — the 「记录」tab that used to host the blank form is gone,
/// replaced by the 回顾 tab — so it always brings its own chrome via [Subpage].
class LogPage extends ConsumerStatefulWidget {
  const LogPage({super.key, this.editing});

  /// The night being corrected, or `null` when logging a new one.
  final SleepEntry? editing;

  @override
  ConsumerState<LogPage> createState() => _LogPageState();
}

class _LogPageState extends ConsumerState<LogPage> {
  late String _date;
  String _bedtime = '23:00';
  String _wakeTime = '07:00';

  /// 未评分为 `null`，且**表单初始就是无选中**。
  ///
  /// 原来是 `SleepQuality.good`，那等于应用替用户说了一句他没说过的话，
  /// 并让评分凭空带上 17.5 分的质量分。现在不选就不写。
  SleepQuality? _quality;
  LoggedEvents _events = LoggedEvents.none;
  final _notesController = TextEditingController();
  bool _saving = false;

  /// True for the whole life of the widget: an edit never turns into a new
  /// record, and a new record never turns into an edit.
  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing == null) {
      _date = formatIsoDate(DateTime.now());
      return;
    }
    // The form's date field is the *wake* date — the day the night is archived
    // under — so it is seeded from the wake side, not the bedtime.
    _date = formatIsoDate(editing.wakeLocal);
    _bedtime = formatClock(editing.bedtimeLocal);
    _wakeTime = formatClock(editing.wakeLocal);
    _quality = editing.quality;
    _events = editing.loggedEvents;
    _notesController.text = editing.notes;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  SleepWindow get _window => buildSleepWindow(
        wakeDate: parseIsoDate(_date, DateTime.now()),
        bedtime: _bedtime,
        wakeTime: _wakeTime,
      );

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
    final window = _window;
    if (!window.isPlausible) {
      ref
          .read(toastProvider.notifier)
          .show('睡眠时长需要在 0 到 24 小时之间。', type: ToastType.warning);
      return;
    }

    setState(() => _saving = true);
    final editing = widget.editing;
    try {
      // `stages` is left unset: this form has no stage fields, so re-saving a
      // night must not throw away a hypnogram that a real measurement put
      // there. Only an importer or a recorder may replace stages.
      await ref.read(sleepRepositoryProvider).save(
            id: editing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
            startAtUtc: window.startAtUtc,
            endAtUtc: window.endAtUtc,
            // The window is rebuilt from the wall clock the user just confirmed,
            // so it is anchored to the zone the device is in now rather than to
            // whichever zone the record was first written in.
            timeZoneId: window.timeZoneId,
            quality: _quality,
            notes: _notesController.text.trim(),
            events: _events,
            source: editing?.source ?? 'manual',
          );
      // Deliberately not awaited, matching every other haptic call in the app.
      // The night is already committed by this point, and tactile feedback is
      // decoration: a haptic engine that is slow, absent, or never answers must
      // not leave the button stuck on「保存中…」.
      unawaited(AppHaptics.success());
      if (!mounted) return;
      setState(() => _saving = false);

      // 手动补录与编辑都只会以推入路由的形式出现，所以「保存完成」就是把这一页
      // pop 掉：外壳还停在打开它的那个 Tab 上。`canPop` 的兜底覆盖了被当成根路由
      // 直接挂载的情况（没有可 pop 的东西）。
      ref.read(toastProvider.notifier).show(
            editing != null ? '记录已更新。' : '睡眠记录已保存。',
            type: ToastType.success,
          );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        context.go('/');
      }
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
    final hours = window.durationHours;

    final items = <Widget>[
      ReviewDurationHero(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text('睡眠时长',
                        style: TextStyle(
                            fontSize: 15, color: tokens.textSecondary))),
                AppIcons.moon(size: 22, color: tokens.accent),
              ],
            ),
            const SizedBox(height: 12),
            SleepDuration(hours: hours, size: 64),
            const SizedBox(height: 15),
            Row(
              children: [
                if (hours >= 7 || hours < 6) ...[
                  if (hours >= 7)
                    AppIcons.check(
                        size: 14, color: durationBandColor(tokens, hours))
                  else
                    AppIcons.about(
                        size: 14, color: durationBandColor(tokens, hours)),
                  const SizedBox(width: 4),
                ],
                Text(
                  hours >= 7
                      ? '睡眠充足'
                      : hours >= 6
                          ? '略显不足'
                          : '睡眠不足',
                  style: TextStyle(fontSize: 15, color: tokens.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),

      // ── Time fields ────────────────────────────────────────────────────
      const SectionHeader('时间'),
      // 三行是表单控件，不是浮在氛围上的面：走安静实体（`QuietSurface`）。
      IosListGroup(
        quiet: true,
        children: [
          _FieldRow(label: '日期', value: _date, onTap: _pickDate),
          _FieldRow(
              label: '入睡时间',
              isTime: true,
              value: _bedtime,
              onTap: () => _pickTime(bedtime: true)),
          _FieldRow(
              label: '起床时间',
              isTime: true,
              value: _wakeTime,
              onTap: () => _pickTime(bedtime: false)),
        ],
      ),
      const SizedBox(height: 18),

      // ── Quality ────────────────────────────────────────────────────────
      SleepFeedbackCard(
        quality: _quality,
        events: _events,
        onQualityChanged: (quality) => setState(() => _quality = quality),
        onEventsChanged: (events) => setState(() => _events = events),
        eventKeyPrefix: 'log-event',
      ),
      const SizedBox(height: 18),

      // ── Notes ──────────────────────────────────────────────────────────
      const SectionHeader('备注'),
      QuietSurface(
        borderRadius: BorderRadius.circular(AppRadii.panel),
        child: TextField(
          controller: _notesController,
          maxLines: 3,
          style: TextStyle(fontSize: 14, color: tokens.textPrimary),
          decoration: InputDecoration(
            hintText: '梦境、感受、特殊情况……',
            hintStyle: TextStyle(fontSize: 14, color: tokens.textMuted),
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
      const SizedBox(height: 18),

      AppButton(
        label: _saving
            ? '保存中…'
            : _isEditing
                ? '保存修改'
                : '保存记录',
        onTap: _saving ? null : _save,
        loading: _saving,
        variant: AppButtonVariant.filled,
        minHeight: NativeLayout.saveButton,
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ];

    // 手动补录与编辑现在**只会**以推入路由的形式出现（回顾 Tab 取代了原来的
    // 「记录」Tab），所以永远自带外框。Tab 分支随之删除，附带的两个跨页副作用
    // 也一起消失：不再需要「保存后切回首页」，也不再需要「2 秒后重置已保存态」
    // —— 推入页 pop 掉就没了，不存在需要重置的下一次。
    return Subpage(
      title: _isEditing ? '编辑记录' : '手动补录',
      maxContentWidth: 1080,
      children: [
        LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 720;
          final available = constraints.maxWidth - (wide ? 28 : 0);
          return Flex(
            direction: wide ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: wide ? available / 2.2 : available,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: items.take(5).toList(),
                ),
              ),
              SizedBox(width: wide ? 28 : 0, height: wide ? 0 : 6),
              SizedBox(
                width: wide ? available / 2.2 * 1.2 : available,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: items.skip(5).toList(),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow(
      {this.isTime = false,
      required this.label,
      required this.value,
      required this.onTap});

  final bool isTime;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final useStackedLayout = MediaQuery.textScalerOf(context).scale(14) > 21;
    final fieldLabel = Text(
      label,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w400,
        color: tokens.textPrimary,
      ),
    );
    final valueAndDisclosure = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: RollingNumber(
            value,
            alignment: Alignment.centerRight,
            style: AppTheme.num(
              context,
              sleepMetric: isTime,
              size: 17,
              weight: FontWeight.w400,
              color: tokens.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 6),
        AppIcons.disclosure(tokens.textMuted),
      ],
    );
    return IosListItem(
      onTap: onTap,
      child: useStackedLayout
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fieldLabel,
                const SizedBox(height: 4),
                valueAndDisclosure,
              ],
            )
          : Row(
              children: [
                Expanded(child: fieldLabel),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: valueAndDisclosure,
                  ),
                ),
              ],
            ),
    );
  }
}
