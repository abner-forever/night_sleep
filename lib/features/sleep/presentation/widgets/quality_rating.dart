import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/haptics.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_basics.dart';
import '../../../../core/widgets/feature_icon.dart';
import '../../domain/sleep_quality.dart';

/// 五档单选评分，未评分时不预选。
class QualityChoice extends StatelessWidget {
  const QualityChoice({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final SleepQuality? value;
  final ValueChanged<SleepQuality> onChanged;

  @override
  Widget build(BuildContext context) {
    const spacing = 6.0;
    final labelWidth = MediaQuery.textScalerOf(context).scale(13) * 2 + 12;
    final minWidth = math.max(appButtonTarget(context), labelWidth);
    return LayoutBuilder(
      builder: (context, constraints) {
        // 两字标签随系统字号放大，紧凑宽度下把选项分到下一行。
        final fittingColumns =
            ((constraints.maxWidth + spacing) / (minWidth + spacing))
                .floor()
                .clamp(1, SleepQuality.values.length);
        final columns = fittingColumns == 4 ? 3 : fittingColumns;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final quality in SleepQuality.values)
              SizedBox(
                width: width,
                child: _QualityOption(
                  quality: quality,
                  selected: quality == value,
                  onTap: () {
                    if (quality == value) return;
                    AppHaptics.select();
                    onChanged(quality);
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QualityOption extends StatelessWidget {
  const _QualityOption({
    required this.quality,
    required this.selected,
    required this.onTap,
  });

  final SleepQuality quality;
  final bool selected;
  final VoidCallback onTap;
  static const _radius = BorderRadius.all(Radius.circular(AppRadii.panel));

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final (accent, icon) = switch (quality) {
      SleepQuality.veryPoor => (tokens.danger, FeatureIcon.qualityVeryPoor),
      SleepQuality.poor => (tokens.warn, FeatureIcon.qualityPoor),
      SleepQuality.fair => (tokens.caution, FeatureIcon.qualityFair),
      SleepQuality.good => (tokens.accent, FeatureIcon.qualityGood),
      SleepQuality.excellent => (tokens.good, FeatureIcon.qualityExcellent),
    };
    final foreground = selected ? accent : tokens.textMuted;

    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      child: Pressable(
        onTap: onTap,
        haptic: false,
        showFeedbackFill: false,
        isButton: false,
        semanticLabel: '睡眠质量 ${quality.label}',
        feedbackRadius: _radius,
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : AppDurations.control,
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? accent : tokens.bgMuted,
                  ),
                  child: icon.build(
                    size: 34,
                    color: selected ? tokens.bgCardSolid : tokens.textMuted,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  quality.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
