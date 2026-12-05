import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_basics.dart';
import '../../../../core/widgets/quiet_surface.dart';
import '../../domain/sleep_quality.dart';
import '../../domain/sleep_score.dart';
import 'event_tiles.dart';
import 'quality_rating.dart';

/// 一晚的主观评分与自报事件，共用一张表单卡片。
class SleepFeedbackCard extends StatelessWidget {
  const SleepFeedbackCard({
    super.key,
    required this.quality,
    required this.events,
    required this.onQualityChanged,
    required this.onEventsChanged,
    required this.eventKeyPrefix,
  });

  final SleepQuality? quality;
  final LoggedEvents events;
  final ValueChanged<SleepQuality?> onQualityChanged;
  final ValueChanged<LoggedEvents> onEventsChanged;
  final String eventKeyPrefix;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return QuietSurface(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: appButtonTarget(context)),
            child: Row(
              children: [
                const Expanded(
                  child: SectionHeader(
                    '睡眠质量',
                    padding: EdgeInsets.only(left: 4),
                  ),
                ),
                if (quality != null)
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: AppButton(
                        label: '清除评分',
                        foregroundColor: tokens.textMuted,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        onTap: () => onQualityChanged(null),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          QualityChoice(value: quality, onChanged: onQualityChanged),
          Divider(height: 24, thickness: 0.5, color: tokens.border),
          Row(
            children: [
              const Expanded(
                  child:
                      SectionHeader('睡眠事件', padding: EdgeInsets.only(left: 4))),
              Text('可多选',
                  style: TextStyle(fontSize: 12, color: tokens.textMuted)),
            ],
          ),
          const SizedBox(height: 8),
          SleepEventPicker(
              events: events,
              onChanged: onEventsChanged,
              keyPrefix: eventKeyPrefix),
        ],
      ),
    );
  }
}
