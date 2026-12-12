import '../../../app/app_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/platform/haptics.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_loading_indicator.dart';
import '../../../core/widgets/app_basics.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/feature_icon.dart';
import '../../../core/widgets/ios_controls.dart';
import '../../../core/widgets/quiet_surface.dart';
import '../../sleep/data/sleep_repository.dart';
import '../../sleep/presentation/widgets/sleep_records_error.dart';
import '../../sleep/domain/sleep_entry.dart';
import '../../sleep/domain/sleep_statistics.dart';
import '../../sleep/domain/sound_event.dart';
import '../../sleep/presentation/sheets/detail_sheet.dart';
import '../../sleep/presentation/widgets/sleep_summary.dart';
import '../../sleep/presentation/widgets/stage_style.dart';

/// 统计页柱状图的稳定标识，供无障碍与布局测试定位到具体一晚。
Key statsDurationBarKey(String entryId) =>
    ValueKey<String>('stats-duration-bar-$entryId');

/// 当前选中柱顶的数值徽标。
const Key statsSelectedDurationLabelKey = Key('stats-selected-duration-label');

/// 每日时长柱状图的绘图区。
const Key statsDurationChartKey = Key('stats-duration-chart');

/// 统计页——所选周期内的时长趋势、评分与声音汇总。
class StatsPage extends ConsumerStatefulWidget {
  const StatsPage({super.key});

  @override
  ConsumerState<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends ConsumerState<StatsPage> {
  StatsPeriod _period = StatsPeriod.week;
  SleepEntry? _selected;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final entries = ref.watch(sleepEntriesProvider);

    // 外壳不再兜底留白，状态栏留白由页面自己补（见 [pageTopInset]），
    // 所以加载与错误分支也要和数据分支的 ListView 用同一套顶部与横向留白。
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
            icon: FeatureIcon.statistics.build(size: 30, color: tokens.danger),
          ),
        ],
      ),
      data: (records) {
        final stats = SleepStatistics.from(
          allEntries: records,
          period: _period,
        );

        return ListView(
          padding: EdgeInsets.fromLTRB(
            pageGutter(context),
            pageTopInset(context),
            pageGutter(context),
            pageBottomInset(context),
          ),
          children: [
            // 右上角是「看全部」的入口（v3.31）：这一页只看最近 7 / 14 / 30 条，
            // 想翻更早的记录得有个去处。库里一条记录都没有时不显示它——
            // 那一刻它通向一个只能显示空状态的地方，而下面的空状态已经把话说完了。
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: PageHeading(title: '统计'),
                ),
                if (records.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Flexible(
                    flex: 2,
                    child: AppButton(
                      label: '全部数据',
                      semanticLabel: '查看全部数据',
                      onTap: () => context.push('/stats/all'),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      trailing: AppIcons.disclosure(tokens.accent),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: NativeLayout.gap),
            if (stats.isEmpty)
              EmptyState(
                icon: FeatureIcon.statistics
                    .build(size: 30, color: tokens.accent),
                title: '暂无统计数据',
                body: '记录几晚睡眠后，这里会显示时长趋势、评分与声音分析。',
              )
            else ...[
              Align(
                alignment: Alignment.centerLeft,
                child: SegmentedControl<StatsPeriod>(
                  segments: [
                    for (final period in StatsPeriod.values)
                      SegmentOption(value: period, label: period.label),
                  ],
                  expand: true,
                  selected: _period,
                  onChanged: (period) => setState(() {
                    _period = period;
                    _selected = null;
                  }),
                ),
              ),
              const SizedBox(height: NativeLayout.gap),
              _DurationChartCard(
                stats: stats,
                selected: _selected,
                onSelect: (entry) => setState(() => _selected = entry),
                onOpenDetail: (entry) => showSleepDetailSheet(context, entry),
              ),
              const SizedBox(height: NativeLayout.gap),
              SleepSummary(
                records: stats.entries,
                periodLabel:
                    _period == StatsPeriod.week ? '本周' : '近 ${_period.days} 天',
              ),
              const SizedBox(height: NativeLayout.gap),
              _SoundSummary(stats: stats),
              if (_transcripts(stats).isNotEmpty) ...[
                const SizedBox(height: NativeLayout.gap),
                _TranscriptCard(items: _transcripts(stats)),
              ],
            ],
          ],
        );
      },
    );
  }

  static List<({SleepEntry entry, SoundClip clip})> _transcripts(
    SleepStatistics stats,
  ) {
    return [
      for (final entry in stats.entries.reversed)
        for (final clip in entry.soundClips)
          if (clip.kind == SoundEventKind.talk &&
              (clip.transcript?.trim().isNotEmpty ?? false))
            (entry: entry, clip: clip),
    ];
  }
}

/// 每日时长柱状图与 7 小时目标线——这一页的 hero 卡（规格 §2.3「冷净」）。
class _DurationChartCard extends StatelessWidget {
  const _DurationChartCard({
    required this.stats,
    required this.selected,
    required this.onSelect,
    required this.onOpenDetail,
  });

  final SleepStatistics stats;
  final SleepEntry? selected;
  final ValueChanged<SleepEntry> onSelect;
  final ValueChanged<SleepEntry> onOpenDetail;

  static const _chartHeight = 160.0;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);

    final axisScale =
        (MediaQuery.textScalerOf(context).scale(12) / 12).clamp(1.0, 1.5);
    final barGap = stats.period.days > 14 ? 3.0 : 8.0;

    return QuietSurface(
      borderRadius: BorderRadius.circular(AppRadii.hero),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            overflowSpacing: 4,
            children: [
              Text('每日睡眠时长',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary)),
              Text(
                '平均 ${stats.averageHours!.toStringAsFixed(1)}h',
                style: AppTheme.num(
                  context,
                  sleepMetric: true,
                  size: 15,
                  weight: FontWeight.w400,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 36),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Y axis: ceiling, the 7h target, and the floor.
              SizedBox(
                width: 44 * axisScale,
                height: _chartHeight,
                child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.5,
                    child: Stack(
                      children: [
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Text(
                            '${stats.chartCeiling.toStringAsFixed(0)}h',
                            style: AppTheme.num(context,
                                sleepMetric: true,
                                size: 12,
                                color: tokens.textMuted),
                          ),
                        ),
                        Positioned(
                          bottom:
                              _chartHeight * stats.targetHeightPercent / 100 -
                                  7 * axisScale,
                          right: 0,
                          child: Text(
                            '目标 7h',
                            style: AppTheme.num(
                              context,
                              sleepMetric: true,
                              size: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Text(
                            '${stats.chartFloor.toStringAsFixed(0)}h',
                            style: AppTheme.num(context,
                                sleepMetric: true,
                                size: 12,
                                color: tokens.textMuted),
                          ),
                        ),
                      ],
                    )),
              ),
              const SizedBox(width: 8),
              Expanded(
                // 柱位宽度决定柱子下面那行事件图标放不放得下。宽度只能在这里量——
                // 它取决于条数、柱间距与视口宽三者，任何一处写死都会在别的机型上错。
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // 柱间留白也属于对应日期的点击范围。
                    final slot = constraints.maxWidth / stats.entries.length;
                    final scaler = MediaQuery.textScalerOf(context);
                    final showEventIcons = slot >= 30;
                    final showDayLabels = slot >= scaler.scale(12) * 1.7;
                    final showValues = slot >= scaler.scale(12) * 3.5;
                    final selectedIndex = selected == null
                        ? -1
                        : stats.entries
                            .indexWhere((entry) => entry.id == selected!.id);
                    final selectedEntry =
                        selectedIndex < 0 ? null : stats.entries[selectedIndex];

                    return Column(
                      children: [
                        SizedBox(
                          height: _chartHeight,
                          child: Stack(
                            key: statsDurationChartKey,
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: _chartHeight *
                                    stats.targetHeightPercent /
                                    100,
                                child: Container(
                                  height: 1,
                                  color: tokens.border,
                                ),
                              ),
                              Positioned.fill(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    for (final entry in stats.entries)
                                      Expanded(
                                          child: _Bar(
                                        entry: entry,
                                        percent: stats.barPercentFor(entry),
                                        selected:
                                            (selected ?? stats.entries.last)
                                                    .id ==
                                                entry.id,
                                        gap: barGap.clamp(0.0, slot * .4),
                                        showLabel: showValues &&
                                            selected?.id != entry.id,
                                        onTap: () {
                                          AppHaptics.select();
                                          onSelect(entry);
                                        },
                                      )),
                                  ],
                                ),
                              ),
                              if (selectedEntry != null)
                                _SelectedDurationLabel(
                                  key: statsSelectedDurationLabelKey,
                                  entry: selectedEntry,
                                  percent: stats.barPercentFor(selectedEntry),
                                  index: selectedIndex,
                                  slotWidth: slot,
                                  dense: !showValues,
                                  chartWidth: constraints.maxWidth,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (final entry in stats.entries)
                              Expanded(
                                child: Column(
                                  children: [
                                    if (showDayLabels)
                                      Text(
                                        entry.dayLabel,
                                        style: AppTheme.num(
                                          context,
                                          size: 12,
                                          color: tokens.textMuted,
                                        ),
                                      ),
                                    // **再挤下去这一行就是溢出**（实测：390 宽的屏上 14 天
                                    // 溢出 7.4px，30 天更长）。两只 10px 的图标要塞进
                                    // 12.6px 的柱位，`Row` 只能是「放不下」。
                                    //
                                    // 柱位放不下两只图标时整行不画，而不是缩小或裁一半：
                                    // 裁一半会让人以为那晚只打鼾没说梦话（那是**假读数**），
                                    // 缩到 3px 则谁也看不清。事件计数在下方的「打鼾夜数 /
                                    // 梦话夜数」里一直有，信息没有丢。
                                    if (showEventIcons)
                                      SizedBox(
                                        height: 16,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            if (entry.hasSnore)
                                              FeatureIcon.snore.build(
                                                  size: 12,
                                                  color: tokens.textSecondary),
                                            if (entry.hasTalk)
                                              FeatureIcon.talk.build(
                                                  size: 12,
                                                  color: tokens.accentBlue),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          if (selected case final entry?) ...[
            const SizedBox(height: 14),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              overflowAlignment: OverflowBarAlignment.end,
              overflowSpacing: 4,
              children: [
                Text(
                  [
                    '质量${entry.quality?.label ?? '未评'}',
                    if (entry.hasSnore) '打鼾',
                    if (entry.hasTalk) '梦话',
                    if (entry.soundClips.isEmpty)
                      '无声音记录'
                    else if (!entry.hasSnore && !entry.hasTalk)
                      '${entry.soundClips.length} 段声音记录',
                  ].join(' · '),
                  style: TextStyle(fontSize: 14, color: tokens.textSecondary),
                ),
                AppButton(
                  label: '查看 ${entry.dateLabel.substring(5)} 详情',
                  onTap: () => onOpenDetail(entry),
                  variant: AppButtonVariant.tonal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.entry,
    required this.percent,
    required this.selected,
    required this.showLabel,
    required this.gap,
    required this.onTap,
  });

  final SleepEntry entry;
  final double percent;
  final bool selected;
  final bool showLabel;
  final double gap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final color = durationBarColor(tokens, entry.durationHours);
    final height = percent / 100 * _DurationChartCard._chartHeight;

    return Pressable(
      key: statsDurationBarKey(entry.id),
      selected: selected,
      haptic: false,
      semanticLabel:
          '选择 ${entry.dateLabel}，睡眠 ${entry.durationHours.toStringAsFixed(1)} 小时',
      onTap: onTap,
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (showLabel)
              Positioned(
                left: -12,
                right: -12,
                bottom: height + 6,
                child: Text(
                  '${entry.durationHours.toStringAsFixed(1)}h',
                  textAlign: TextAlign.center,
                  style: AppTheme.num(
                    context,
                    sleepMetric: true,
                    size: 12,
                    weight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? tokens.textPrimary : tokens.textSecondary,
                  ),
                ),
              ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: gap / 2),
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : AppDurations.control,
                  curve: AppMotion.standardCurve,
                  width: 38,
                  height: height,
                  decoration: BoxDecoration(
                    color: selected
                        ? color
                        : Color.lerp(color, tokens.bgCardSolid, .22),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                  child: selected
                      ? Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: SizedBox.square(
                              dimension: 4,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: tokens.bgCardSolid,
                                ),
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 选中柱子的时长数值。
///
/// 数值不跟随柱子的窄槽位布局，而是在整张图表的坐标系里夹到左右边界内：
/// 30 天视图里最右一根柱子的槽位可能只有 7px，直接向两侧扩标签会被卡片圆角裁掉。
class _SelectedDurationLabel extends StatelessWidget {
  const _SelectedDurationLabel({
    super.key,
    required this.entry,
    required this.percent,
    required this.index,
    required this.slotWidth,
    required this.dense,
    required this.chartWidth,
  });

  static const _width = 48.0;
  static const _height = 22.0;

  final SleepEntry entry;
  final double percent;
  final int index;
  final double slotWidth;
  final bool dense;
  final double chartWidth;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final center = (index + 0.5) * slotWidth;
    final maxLeft = chartWidth > _width ? chartWidth - _width : 0.0;
    final left = (center - _width / 2).clamp(0.0, maxLeft).toDouble();
    // 密集视图让读数停在图表顶部，避开紧邻的更高柱子。
    const height = _DurationChartCard._chartHeight;
    return AnimatedPositioned(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.control,
      curve: AppMotion.standardCurve,
      left: left,
      bottom: (dense ? height : percent / 100 * height) + 6,
      width: _width,
      height: _height,
      child: IgnorePointer(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${entry.durationHours.toStringAsFixed(1)}h',
              maxLines: 1,
              style: AppTheme.num(context,
                  sleepMetric: true,
                  size: 13,
                  weight: FontWeight.w700,
                  color: tokens.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

class _SoundSummary extends StatelessWidget {
  const _SoundSummary({required this.stats});

  final SleepStatistics stats;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return QuietSurface(
      borderRadius: BorderRadius.circular(AppRadii.panel),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      child: Row(
        children: [
          Expanded(
            child: _SoundSummaryItem(
              icon: FeatureIcon.snore
                  .build(size: 19, color: tokens.textSecondary),
              label: '打鼾夜数',
              value: '${stats.snoreNights}',
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: _SoundSummaryItem(
              icon: FeatureIcon.talk.build(size: 19, color: tokens.accentBlue),
              label: '梦话夜数',
              value: '${stats.talkNights}',
            ),
          ),
        ],
      ),
    );
  }
}

class _SoundSummaryItem extends StatelessWidget {
  const _SoundSummaryItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final Widget icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Row(
      children: [
        icon,
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 13, color: tokens.textMuted),
              ),
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: value,
                      style: AppTheme.num(
                        context,
                        size: 20,
                        weight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    TextSpan(
                      text: ' 晚',
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 已保存的梦话转录。只展示录音分析实际产出的文本。
class _TranscriptCard extends StatelessWidget {
  const _TranscriptCard({required this.items});

  final List<({SleepEntry entry, SoundClip clip})> items;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return QuietSurface(
      borderRadius: BorderRadius.circular(AppRadii.panel),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '梦话记录',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (final item in items) _TranscriptRow(item: item),
          const SizedBox(height: 8),
          Text(
            '转录内容来自夜间录音，仅供参考，不构成医疗建议。',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: tokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _TranscriptRow extends StatelessWidget {
  const _TranscriptRow({required this.item});

  final ({SleepEntry entry, SoundClip clip}) item;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final local = item.clip.startedAtUtc.toLocal();
    final date = '${local.year}-${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
    final raw = item.clip.transcript!.trim();
    final transcript = raw.startsWith('「') ? raw : '「$raw」';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$date · ${item.clip.timeLabel}',
            style: AppTheme.num(
              context,
              size: 12,
              weight: FontWeight.w400,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            transcript,
            style: TextStyle(
              fontSize: 12,
              height: 1.65,
              color: tokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
