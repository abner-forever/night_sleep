import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_basics.dart';
import '../../../sleep/domain/sleep_entry.dart';
import '../../../sleep/domain/sleep_math.dart';
import '../../../sleep/presentation/sheets/detail_sheet.dart';
import '../../../sleep/presentation/widgets/score_ring.dart';
import '../../../sleep/presentation/widgets/sleep_summary.dart';

class SleepHeroCard extends StatelessWidget {
  const SleepHeroCard({
    super.key,
    required this.entry,
    required this.now,
    required this.animateRing,
    required this.largeText,
    this.weather,
  });

  final SleepEntry entry;
  final DateTime now;
  final bool animateRing;
  final bool largeText;
  final Widget? weather;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Pressable(
      onTap: () => showSleepDetailSheet(context, entry),
      semanticLabel: '查看 ${entry.dateLabel} 的睡眠详情',
      showFeedbackFill: false,
      child: _summary(context, tokens),
    );
  }

  Widget _summary(BuildContext context, AppTokens tokens) {
    final score = entry.score;
    final duration = Semantics(
      label: '睡眠时长 ${formatDuration(entry.duration)}',
      excludeSemantics: true,
      child: SleepDuration(
        hours: entry.durationHours,
        compactChinese: true,
        size: MediaQuery.sizeOf(context).width <= 375 ? 64 : 76,
      ),
    );
    final inline =
        !largeText && MediaQuery.textScalerOf(context).scale(14) <= 17;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('最近一次睡眠',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary)),
            if (!DateUtils.isSameDay(entry.wakeLocal, now))
              Text(
                  entry.wakeLocal.year == now.year
                      ? entry.shortDateLabel
                      : entry.dateLabel,
                  style: TextStyle(fontSize: 14, color: tokens.textSecondary)),
          ],
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: duration),
          if (inline && weather != null) ...[
            const SizedBox(width: 8),
            SizedBox(width: 112, child: weather),
          ],
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: SleepTimes(entry: entry, size: 15)),
          if (inline && score != null) ...[
            const SizedBox(width: 8),
            Text(entry.isEstimated ? '估算评分' : '睡眠评分',
                style: TextStyle(fontSize: 13, color: tokens.textSecondary)),
            const SizedBox(width: 6),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: animateRing ? 0 : 1, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 400),
              child: ScoreRing(
                score: score,
                size: 42,
              ),
              builder: (context, value, child) =>
                  Opacity(opacity: value, child: child),
            ),
          ],
        ]),
        if (score != null && !inline)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text("${entry.isEstimated ? '估算评分' : '睡眠评分'} $score",
                style: TextStyle(
                    fontFamily: AppTheme.sleepDigits,
                    fontSize: 16,
                    color: tokens.textPrimary)),
          ),
        if (!inline && weather != null)
          Padding(padding: const EdgeInsets.only(top: 12), child: weather),
      ],
    );
  }
}
