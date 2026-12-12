import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_icons.dart';
import '../../../../core/widgets/quiet_surface.dart';
import '../../domain/sleep_entry.dart';
import '../../domain/sleep_stage.dart';
import 'stage_style.dart';

class SleepDuration extends StatelessWidget {
  const SleepDuration(
      {super.key,
      required this.hours,
      this.size = 38,
      this.compactChinese = false});

  final double hours;
  final bool compactChinese;
  final double size;

  @override
  Widget build(BuildContext context) {
    final minutes = (hours * 60).round();
    final style = AppTheme.num(context,
        sleepMetric: true, size: size, weight: FontWeight.w500);
    final unit = style.copyWith(
        fontSize: size * (compactChinese ? .25 : .4),
        letterSpacing: 0,
        color: AppTokens.of(context).textSecondary);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: MediaQuery.withNoTextScaling(
          child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          if (!compactChinese || minutes >= 60) ...[
            Text('${minutes ~/ 60}', style: style),
            const SizedBox(width: 3),
            Text(compactChinese ? '小时' : 'h', style: unit),
          ],
          if (!compactChinese || minutes % 60 != 0 || minutes == 0) ...[
            if (!compactChinese || minutes >= 60) SizedBox(width: size * .13),
            Text('${minutes % 60}', style: style),
            const SizedBox(width: 3),
            Text(compactChinese ? '分钟' : 'm', style: unit),
          ],
        ],
      )),
    );
  }
}

class SleepTimes extends StatelessWidget {
  const SleepTimes({super.key, required this.entry, this.size = 10});

  final SleepEntry entry;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final bedtime in [true, false])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              bedtime
                  ? AppIcons.bed(size: 12, color: tokens.textSecondary)
                  : AppIcons.sun(size: 12, color: tokens.textSecondary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '${bedtime ? entry.bedtimeLabel : entry.wakeLabel} ${bedtime ? '入睡' : '起床'}',
                  style: AppTheme.num(context,
                      sleepMetric: true,
                      size: size,
                      weight: FontWeight.w400,
                      color: tokens.textSecondary),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// 所选周期的睡眠评分与三项核心读数。
class SleepSummary extends StatelessWidget {
  const SleepSummary({
    super.key,
    required this.records,
    this.periodLabel = '本周',
  });

  final List<SleepEntry> records;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final scored = records.where((entry) => entry.score != null).toList();
    final score = scored.isEmpty
        ? null
        : (scored.fold<int>(0, (sum, entry) => sum + entry.score!) /
                scored.length)
            .round();
    final average = records.isEmpty
        ? null
        : records.fold<double>(
              0,
              (sum, entry) => sum + entry.durationHours,
            ) /
            records.length;
    final good = records.where((entry) => entry.durationHours >= 7).length;
    final label = score == null
        ? '暂无评分'
        : score >= 85
            ? '优秀'
            : score >= 70
                ? '良好'
                : '待改善';

    return QuietSurface(
      borderRadius: BorderRadius.circular(AppRadii.panel),
      padding: const EdgeInsets.fromLTRB(20, 19, 20, 19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$periodLabel睡眠评分',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                score?.toString() ?? '—',
                textScaler: TextScaler.noScaling,
                style: AppTheme.num(
                  context,
                  sleepMetric: true,
                  size: 64,
                  weight: FontWeight.w500,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '/100',
                textScaler: TextScaler.noScaling,
                style: AppTheme.num(context,
                    sleepMetric: true, size: 23, color: tokens.textSecondary),
              ),
              const SizedBox(width: 18),
              Flexible(
                  child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: tokens.textSecondary,
                ),
              )),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: '平均时长',
                  value: average?.toStringAsFixed(1) ?? '—',
                  unit: average == null ? '' : 'h',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryMetric(
                  label: '达标天数',
                  value: '$good',
                  unit: '/${records.length}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryMetric(
                  label: '记录夜数',
                  value: '${records.length}',
                  unit: '',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: tokens.textSecondary),
        ),
        const SizedBox(height: 7),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: value,
                style: AppTheme.num(
                  context,
                  sleepMetric: unit == 'h',
                  size: 23,
                  weight: FontWeight.w600,
                  letterSpacing: -0.46,
                  color: tokens.textPrimary,
                ),
              ),
              if (unit.isNotEmpty)
                TextSpan(
                  text: unit,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: tokens.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class SleepStageSummary extends StatelessWidget {
  const SleepStageSummary({
    super.key,
    required this.entry,
    this.horizontal = false,
    this.highContrastText = false,
  });

  final SleepEntry entry;
  final bool horizontal;
  final bool highContrastText;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final captionColor =
        highContrastText ? tokens.textSecondary : tokens.textMuted;
    final total =
        entry.stages.fold<int>(0, (sum, segment) => sum + segment.minutes);
    final stages = [
      ...SleepStageType.charted,
      if (entry.minutesFor(SleepStageType.awake) > 0) SleepStageType.awake,
    ];
    Widget stageRow(SleepStageType stage) {
      final minutes = entry.minutesFor(stage);
      final label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: stageColor(tokens, stage),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(stage.label,
                style: TextStyle(fontSize: 15, color: tokens.textSecondary)),
          ),
        ],
      );
      final duration = Text(
        total > 0 ? formatStageMinutes(minutes) : '—',
        style: AppTheme.num(context,
            sleepMetric: true,
            size: horizontal ? 17 : 15,
            weight: FontWeight.w500,
            color: total > 0 ? tokens.textPrimary : captionColor),
      );
      final percent = Text(
        total > 0 ? '${(minutes / total * 100).round()}%' : '未测量',
        style: AppTheme.num(context,
            size: 13, weight: FontWeight.w400, color: captionColor),
      );
      return horizontal
          ? Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label,
                  const SizedBox(height: 7),
                  duration,
                  const SizedBox(height: 7),
                  percent
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                Expanded(flex: 5, child: label),
                Expanded(flex: 4, child: duration),
                Expanded(
                    flex: 3,
                    child: Align(
                        alignment: Alignment.centerRight, child: percent)),
              ]),
            );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (total > 0)
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 15),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.ribbon),
              child: SizedBox(
                height: 16,
                child: Row(children: [
                  for (final stage in stages)
                    if (entry.minutesFor(stage) > 0)
                      Expanded(
                        flex: entry.minutesFor(stage),
                        child: ColoredBox(
                          color: stageColor(tokens, stage),
                          child: const SizedBox.expand(),
                        ),
                      ),
                ]),
              ),
            ),
          )
        else
          const SizedBox(height: 16),
        if (horizontal)
          Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: stages.map(stageRow).toList())
        else
          ...stages.map(stageRow),
        if (total == 0)
          Text(
            '这一晚没有睡眠阶段数据。手写记录只有起止时间和主观质量；深睡、浅睡、REM 要等设备测量或导入之后才会显示。',
            style: TextStyle(fontSize: 11, height: 1.6, color: captionColor),
          ),
      ],
    );
  }
}
