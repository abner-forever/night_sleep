import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/haptics.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_basics.dart';
import '../../../../core/widgets/app_icons.dart';
import '../../../../core/widgets/quiet_surface.dart';
import '../../domain/sleep_score.dart';

/// 单个睡眠事件格子（打鼾 / 说梦话 / 辗转难眠 / 噩梦）。
///
/// 表单与回顾页共用同一套图标与语义色，所以它从 `log_page.dart` 的私有类提成
/// 公开组件——两处各画一份时，任何一处改色都会让另一处悄悄脱节。
class EventTile extends StatelessWidget {
  const EventTile({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;

  /// 在这里现场构建，而不是外面造好再传进来。颜色是在构造 `SvgPicture.string`
  /// 的那一刻就被烤进 SVG 文本的，事后再套一层 `IconTheme` 改不动它——这就是
  /// 原先那次尝试毫无作用、每个 tile 在深色模式下都是黑色的原因。
  final Widget Function(Color color) icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final selectedColor = tokens.accent;

    // 选中态统一为品牌蓝，事件数据与回调保持原样。
    return QuietSurface(
      borderRadius: BorderRadius.circular(14),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      // 选中态是「整张换底换边」：补一帧过渡，按下才像按了一下，
      // 而不是像在两张卡之间瞬切。
      animateChanges: true,
      tint: selected ? tokens.accentSoft : null,
      borderColor: selected ? selectedColor.withValues(alpha: 0.38) : null,
      borderWidth: 1,
      onTap: () {
        AppHaptics.select();
        onTap();
      },
      child: Row(
        children: [
          icon(selected ? selectedColor : tokens.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: selected ? selectedColor : tokens.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: selected ? selectedColor : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                  color: selected ? selectedColor : tokens.borderStrong),
            ),
            child:
                selected ? AppIcons.check(size: 12, color: Colors.white) : null,
          ),
        ],
      ),
    );
  }
}

/// 四类事件的 2×2 网格，表单与回顾页共用。
///
/// 图标与语义色固定在这里，调用方只传当前勾选状态与变更回调，避免两处各写一份
/// 图标映射后悄悄分叉。
class EventTileGrid extends StatelessWidget {
  const EventTileGrid({
    super.key,
    required this.events,
    required this.onChanged,
  });

  final LoggedEvents events;
  final ValueChanged<LoggedEvents> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: EventTile(
                label: '打鼾',
                icon: (color) =>
                    AppIcons.snore(size: 18, color: color, strokeWidth: 1.5),
                color: tokens.accentBlue,
                selected: events.snore,
                onTap: () => onChanged(events.copyWith(snore: !events.snore)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: EventTile(
                label: '说梦话',
                icon: (color) =>
                    AppIcons.bubble(size: 18, color: color, strokeWidth: 1.5),
                color: tokens.accentViolet,
                selected: events.talk,
                onTap: () => onChanged(events.copyWith(talk: !events.talk)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: EventTile(
                label: '辗转难眠',
                icon: (color) =>
                    AppIcons.sparkle(size: 18, color: color, strokeWidth: 1.5),
                color: tokens.caution,
                selected: events.restless,
                onTap: () =>
                    onChanged(events.copyWith(restless: !events.restless)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: EventTile(
                label: '噩梦',
                icon: (color) =>
                    AppIcons.moon(size: 18, color: color, strokeWidth: 1.5),
                color: tokens.danger,
                selected: events.nightmare,
                onTap: () =>
                    onChanged(events.copyWith(nightmare: !events.nightmare)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 回顾页与手动补录共用的睡眠事件胶囊组。
class SleepEventPicker extends StatelessWidget {
  const SleepEventPicker({
    super.key,
    required this.events,
    required this.onChanged,
    this.keyPrefix = 'sleep-event',
  });

  final LoggedEvents events;
  final ValueChanged<LoggedEvents> onChanged;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final hasEvents =
        events.snore || events.talk || events.restless || events.nightmare;

    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        _SleepEventChip(
          key: ValueKey('$keyPrefix-calm'),
          calm: true,
          label: '一切安稳',
          selected: !hasEvents,
          color: tokens.good,
          icon: (color) => AppIcons.moon(
            size: 18,
            color: color,
            strokeWidth: 1.6,
          ),
          onTap: () {
            AppHaptics.select();
            onChanged(LoggedEvents.none);
          },
        ),
        _SleepEventChip(
          key: ValueKey('$keyPrefix-打鼾'),
          label: '打鼾',
          selected: events.snore,
          color: tokens.warn,
          icon: (color) => AppIcons.snore(
            size: 18,
            color: color,
            strokeWidth: 1.6,
          ),
          onTap: () {
            AppHaptics.select();
            onChanged(events.copyWith(snore: !events.snore));
          },
        ),
        _SleepEventChip(
          key: ValueKey('$keyPrefix-说梦话'),
          label: '说梦话',
          selected: events.talk,
          color: tokens.accentBlue,
          icon: (color) => AppIcons.bubble(
            size: 18,
            color: color,
            strokeWidth: 1.6,
          ),
          onTap: () {
            AppHaptics.select();
            onChanged(events.copyWith(talk: !events.talk));
          },
        ),
        _SleepEventChip(
          key: ValueKey('$keyPrefix-辗转难眠'),
          label: '辗转难眠',
          selected: events.restless,
          color: tokens.accentViolet,
          icon: (color) => AppIcons.sparkle(
            size: 18,
            color: color,
            strokeWidth: 1.6,
          ),
          onTap: () {
            AppHaptics.select();
            onChanged(events.copyWith(restless: !events.restless));
          },
        ),
        _SleepEventChip(
          key: ValueKey('$keyPrefix-噩梦'),
          label: '噩梦',
          selected: events.nightmare,
          color: tokens.danger,
          icon: (color) => AppIcons.moon(
            size: 18,
            color: color,
            strokeWidth: 1.6,
          ),
          onTap: () {
            AppHaptics.select();
            onChanged(events.copyWith(nightmare: !events.nightmare));
          },
        ),
      ],
    );
  }
}

class _SleepEventChip extends StatelessWidget {
  const _SleepEventChip({
    super.key,
    required this.label,
    required this.selected,
    required this.color,
    required this.icon,
    required this.onTap,
    this.calm = false,
  });

  final String label;
  final bool selected;
  final Color color;
  final Widget Function(Color) icon;
  final VoidCallback onTap;
  final bool calm;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        haptic: false,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.control,
          curve: AppMotion.standardCurve,
          constraints: const BoxConstraints(minHeight: 42),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? colorMix(
                    color,
                    calm ? 0.18 : 0.14,
                    tokens.bgCard,
                  )
                : tokens.bgCard,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: selected
                  ? colorMix(
                      color,
                      calm ? 0.28 : 0.38,
                      tokens.border,
                    )
                  : tokens.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon(selected ? color : tokens.textMuted),
              const SizedBox(width: 7),
              AnimatedDefaultTextStyle(
                duration: AppDurations.control,
                curve: AppMotion.standardCurve,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? color : tokens.textSecondary,
                ),
                child: Text(label),
              ),
              if (selected && !calm) ...[
                const SizedBox(width: 5),
                AppIcons.check(
                  size: 13,
                  color: color,
                  strokeWidth: 2.4,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
