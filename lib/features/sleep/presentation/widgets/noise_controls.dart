import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_basics.dart';
import '../../../../core/widgets/app_icons.dart';
import '../../../../core/widgets/app_loading_indicator.dart';
import '../../../../core/widgets/ios_glass_view.dart';

/// A sleep sound offered by the sheet.
class NoiseOption {
  const NoiseOption({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconBuilder icon;
}

typedef IconBuilder = Widget Function(double size, Color color);

/// 五条助眠音效。**不再是一份等长的原型清单**：原型的八条里，白/棕/粉噪音与雨声、
/// 风扇都没有对应的实景录音，硬套会让标签与内容不符（规格偏差 #3/#7/#33），所以只保留
/// 素材真正覆盖的五类。次序沿用原型中仍然存在者的原有先后，新的两条追加在后。
///
/// [id] 必须与 `NoiseKind` 一一对应——`test/noise_asset_test.dart` 钉着这条。
final List<NoiseOption> kNoiseOptions = [
  NoiseOption(
    id: 'ocean',
    label: '海浪',
    icon: (size, color) =>
        AppIcons.ocean(size: size, color: color, strokeWidth: 1.5),
  ),
  NoiseOption(
    id: 'fire',
    label: '篝火',
    icon: (size, color) =>
        AppIcons.fire(size: size, color: color, strokeWidth: 1.5),
  ),
  NoiseOption(
    id: 'forest',
    label: '森林',
    icon: (size, color) =>
        AppIcons.forest(size: size, color: color, strokeWidth: 1.5),
  ),
  NoiseOption(
    id: 'stream',
    label: '溪流',
    icon: (size, color) =>
        AppIcons.stream(size: size, color: color, strokeWidth: 1.5),
  ),
  NoiseOption(
    id: 'wind',
    label: '风',
    icon: (size, color) =>
        AppIcons.wind(size: size, color: color, strokeWidth: 1.5),
  ),
];

/// One sound in the picker grid.
///
/// 从 `noise_sheet.dart` 提出来成公开组件，供会话页的设定抽屉共用——
/// 复制一份私有副本会让两处的选中态样式慢慢分叉。
class NoiseTile extends StatelessWidget {
  const NoiseTile({
    super.key,
    required this.option,
    required this.active,
    required this.onTap,
    required this.width,
    this.photo = false,
    this.playing = false,
    this.loading = false,
    this.enabled = true,
    this.photoAspectRatio = 1.06,
  });

  final NoiseOption option;
  final bool active;
  final VoidCallback onTap;
  final double width;
  final bool photo;
  final bool playing;
  final bool loading;
  final bool enabled;
  final double photoAspectRatio;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final color = active ? tokens.accent : tokens.textMuted;

    if (photo) {
      final compact = width < 140;
      final duration = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.control;
      final cover = switch (option.id) {
        'ocean' => 'ocean',
        'fire' => 'fire',
        'stream' => 'waterfall',
        'wind' => 'night-lake',
        _ => 'forest',
      };
      final foreground =
          active ? AppTokens.dark.primaryActionFill : Colors.white;
      const shade = DuskColors.canvas;
      return Semantics(
        selected: active,
        child: Pressable(
          haptic: false,
          onTap: enabled ? onTap : null,
          semanticLabel:
              '${option.label}，${loading ? '正在加载' : playing ? '暂停播放' : '播放'}',
          child: ExcludeSemantics(
            child: SizedBox(
              width: width,
              child: AspectRatio(
                aspectRatio: compact ? 1.12 : photoAspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.panel),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset('assets/images/$cover.jpg',
                          fit: BoxFit.cover, excludeFromSemantics: true),
                      AnimatedContainer(
                        duration: duration,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              shade.withValues(
                                  alpha: tokens.isDark ? .52 : .42),
                              shade.withValues(
                                  alpha: tokens.isDark ? .35 : .12),
                              shade.withValues(
                                  alpha: tokens.isDark ? .86 : .74),
                            ],
                            stops: const [0, .4, 1],
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.panel),
                          border: Border.all(
                              color: active
                                  ? tokens.primaryActionFill
                                  : tokens.glassBorder,
                              width: active ? 2 : NativeLayout.rim),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: playing
                            ? NoisePlayingBars(color: foreground)
                            : option.icon(20, foreground),
                      ),
                      Positioned(
                        left: 12,
                        right: compact ? 49 : 56,
                        bottom: compact ? 15 : 18,
                        child: Text(
                          option.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Positioned(
                        right: compact ? 9 : 12,
                        bottom: compact ? 9 : 12,
                        child: NoisePlayGlyph(
                          selected: active,
                          playing: playing,
                          loading: loading,
                          size: compact ? 34 : 38,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Pressable(
      onTap: enabled ? onTap : null,
      selected: active,
      haptic: false,
      child: AnimatedContainer(
        duration: AppDurations.control,
        curve: AppMotion.standardCurve,
        width: width,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color:
              active ? tokens.accent.withValues(alpha: 0.13) : tokens.bgMuted,
          borderRadius: BorderRadius.circular(AppRadii.panel),
          border: Border.all(
            width: 1.5,
            color: active
                ? tokens.accent.withValues(alpha: 0.44)
                : Colors.transparent,
          ),
        ),
        child: Column(
          children: [
            option.icon(22, color),
            const SizedBox(height: 8),
            AnimatedDefaultTextStyle(
              duration: AppDurations.control,
              curve: AppMotion.standardCurve,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
              child: Text(option.label),
            ),
          ],
        ),
      ),
    );
  }
}

/// 播放状态和加载共用同一个按钮图形。
class NoisePlayGlyph extends StatelessWidget {
  const NoisePlayGlyph({
    super.key,
    required this.selected,
    required this.playing,
    this.loading = false,
    this.size = 38,
  });

  final bool selected;
  final bool playing;
  final bool loading;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final ink = selected ? brandActionInk : tokens.textPrimary;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.control,
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? tokens.primaryActionFill : tokens.bgMuted,
      ),
      child: loading
          ? AppLoadingIndicator(size: 17, color: ink)
          : Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 22,
              color: ink,
            ),
    );
  }
}

/// 用循环律动标识播放状态，尊重系统的减弱动态效果设置。
class NoisePlayingBars extends StatefulWidget {
  const NoisePlayingBars({super.key, required this.color});

  final Color color;

  @override
  State<NoisePlayingBars> createState() => _NoisePlayingBarsState();
}

class _NoisePlayingBarsState extends State<NoisePlayingBars>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.stop();
      _animation.value = 0;
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 20,
        height: 20,
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final phase in [0.0, 0.22, 0.45])
                Container(
                  width: 4,
                  height: 5 +
                      13 *
                          (0.5 +
                              0.5 *
                                  math.sin((_animation.value + phase) *
                                      2 *
                                      math.pi)),
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Volume slider shared by the sleep-sounds sheet and the session drawer.
class VolumeSlider extends StatelessWidget {
  const VolumeSlider({
    super.key,
    required this.value,
    required this.color,
    required this.onChanged,
    this.showPercentage = false,
  });

  final double value;
  final Color color;
  final ValueChanged<double> onChanged;
  final bool showPercentage;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);

    final useNative =
        IosGlassScope.of(context) && (ModalRoute.isCurrentOf(context) ?? true);
    final fallback = CupertinoSlider(
      value: value,
      activeColor: color,
      onChanged: onChanged,
    );
    return Row(
      children: [
        AppIcons.volume(size: 18, color: tokens.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 44,
            child: useNative
                ? IosGlassView(
                    control: IosGlassControl.slider,
                    properties: {
                      'value': value,
                      'label': '音效音量',
                      'tint': color.toARGB32(),
                    },
                    onAction: (value) {
                      if (value is num) onChanged(value.toDouble());
                    },
                  )
                : Semantics(label: '音效音量', child: fallback),
          ),
        ),
        const SizedBox(width: 8),
        if (showPercentage)
          Text(
            '${(value * 100).round()}%',
            textAlign: TextAlign.right,
            style: AppTheme.num(
              context,
              size: 12,
              weight: FontWeight.w500,
              color: tokens.textSecondary,
            ),
          )
        else
          AppIcons.volume(size: 22, color: tokens.textSecondary),
      ],
    );
  }
}

/// 四个定时选项平分可用宽度，窄屏或大字号时按整行换列。
class TimerOptions extends StatelessWidget {
  const TimerOptions({super.key, required this.children});
  final List<TimerChip> children;

  @override
  Widget build(BuildContext context) {
    const gap = 8.0;
    final minWidth = MediaQuery.textScalerOf(context).scale(14) * 3 + 16;
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final columns = width >= minWidth * 4 + gap * 3
          ? 4
          : width >= minWidth * 2 + gap
              ? 2
              : 1;
      return Wrap(
        spacing: gap,
        runSpacing: 4,
        children: [
          for (final child in children)
            SizedBox(
                width: (width - gap * (columns - 1)) / columns, child: child),
        ],
      );
    });
  }
}

class TimerChip extends StatelessWidget {
  const TimerChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Pressable(
      onTap: onTap,
      selected: selected,
      showFeedbackFill: false,
      feedbackRadius: appButtonRadius,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: appButtonTarget(context)),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? tokens.primaryActionFill : tokens.bgMuted,
              borderRadius: appButtonRadius,
            ),
            child: Align(
              heightFactor: 1,
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: AppTheme.num(
                    context,
                    size: 14,
                    weight: FontWeight.w600,
                    color: selected ? brandActionInk : tokens.textPrimary,
                  ).copyWith(
                      leadingDistribution: TextLeadingDistribution.even)),
            ),
          ),
        ),
      ),
    );
  }
}
