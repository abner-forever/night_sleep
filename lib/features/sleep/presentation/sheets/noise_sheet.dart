import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/noise_preview.dart';
import '../../../../core/platform/haptics.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_icons.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/ios_controls.dart';
import '../../../../core/widgets/subpage.dart';
import '../../data/noise_asset.dart';
import '../widgets/noise_controls.dart';
import '../widgets/noise_preview_player.dart';

/// Opens the sleep-sounds sheet.
Future<void> showNoiseSheet(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    expanded: true,
    builder: (context) =>
        MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint
            ? const SizedBox(height: 680, child: NoiseSheet())
            : const NoiseSheet(),
  );
}

/// 助眠音效目录。试听与倒计时由应用层持有，关闭目录时继续播放。
class NoiseSheet extends ConsumerStatefulWidget {
  const NoiseSheet({super.key});

  @override
  ConsumerState<NoiseSheet> createState() => _NoiseSheetState();
}

class _NoiseSheetState extends ConsumerState<NoiseSheet> {
  static const _tabs = ['推荐', '自然', '白噪音'];

  String _category = '推荐';

  Future<void> _openSettings() => showAppSheet<void>(
        context: context,
        builder: (sheetContext) => AppSheet(
          scrollable: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetToolbar(
                title: '播放设置',
                closeLabel: '完成',
                onClose: () => Navigator.of(sheetContext).pop(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Consumer(
                  builder: (_, ref, __) => NoisePreviewSettings(
                    playback: ref.watch(noisePreviewProvider),
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  List<NoiseOption> get _visibleOptions {
    return switch (_category) {
      '推荐' => kNoiseOptions,
      // 自然声按水声、林间与篝火排列，推荐则沿用试听顺序。
      '自然' => [
          for (final id in ['ocean', 'stream', 'forest', 'wind', 'fire'])
            kNoiseOptions.firstWhere((option) => option.id == id),
        ],
      // 没有白/棕/粉噪音录音，不能拿自然声冒充。
      _ => const [],
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final playback = ref.watch(noisePreviewProvider);
    final options = _visibleOptions;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final catalog = AnimatedSwitcher(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 420),
      reverseDuration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 140),
      switchInCurve: const _CatalogEnterCurve(),
      layoutBuilder: (current, previous) => ClipRect(
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            if (previous.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Align(
                        alignment: Alignment.topCenter, child: previous.last),
                  ),
                ),
              ),
            if (current != null) current,
          ],
        ),
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.025), end: Offset.zero)
              .animate(animation),
          child: child,
        ),
      ),
      child: options.isEmpty
          ? Padding(
              key: ValueKey(_category),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 28),
              child: Column(
                children: [
                  AppIcons.wave(size: 26, color: tokens.textSecondary),
                  const SizedBox(height: 10),
                  Text('暂无白噪音录音',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    '可在「自然」试听实景录音。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            )
          : LayoutBuilder(
              key: ValueKey(_category),
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 540 ? 3 : 2;
                const gap = 10.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final option in options)
                      NoiseTile(
                        option: option,
                        active: playback.selection?.id == option.id,
                        playing: playback.isPlaying &&
                            playback.selection?.id == option.id &&
                            playback.loading == null,
                        loading: playback.loading?.id == option.id,
                        enabled: !playback.busy,
                        onTap: () {
                          AppHaptics.select();
                          playback.toggle(NoiseKind.fromId(option.id)!);
                        },
                        photo: true,
                        width: width,
                        photoAspectRatio: columns == 2 ? 1.38 : 1.24,
                      ),
                  ],
                );
              },
            ),
    );

    return AppSheet(
      expanded: true,
      showHandle: false,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SubpageBackButton(
                semanticLabel: '关闭助眠音效',
                onTap: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Text(
                  '助眠音效',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              NoiseControlButton(
                label: '打开播放设置',
                onTap: _openSettings,
                child: AppIcons.gear(size: 21, color: tokens.accent),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedControl<String>(
            expand: true,
            fontSize: 15,
            minSegmentHeight: 38,
            trackColor: tokens.bgMuted,
            segments: [
              for (final name in _tabs) SegmentOption(value: name, label: name),
            ],
            selected: _category,
            onChanged: (value) => setState(() => _category = value),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (playback.failure case final message?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(message,
                            style: TextStyle(color: tokens.danger)),
                      ),
                    ),
                  catalog,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 沿用参考中说明文字的弹簧参数，让实际目录内容轻轻就位。
class _CatalogEnterCurve extends Curve {
  const _CatalogEnterCurve();

  static final _spring = SpringSimulation(
    const SpringDescription(mass: 1, stiffness: 300, damping: 26),
    0,
    1,
    0,
  );

  @override
  double transformInternal(double t) => _spring.x(t * 0.42).clamp(0.0, 1.0);
}
