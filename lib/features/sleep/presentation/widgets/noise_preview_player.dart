import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/noise_preview.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_basics.dart';
import '../../../../core/widgets/app_icons.dart';
import '../../../../core/widgets/quiet_surface.dart';
import 'noise_controls.dart';

class NoisePreviewPlayer extends ConsumerStatefulWidget {
  const NoisePreviewPlayer({super.key, required this.onOpenCatalog});

  static const compactInset = 64.0;

  final VoidCallback onOpenCatalog;

  @override
  ConsumerState<NoisePreviewPlayer> createState() => _NoisePreviewPlayerState();
}

class _NoisePreviewPlayerState extends ConsumerState<NoisePreviewPlayer>
    with SingleTickerProviderStateMixin {
  static const _compactWidth = 116.0;
  static const _compactHeight = 56.0;

  late final _snap = AnimationController(
    vsync: this,
    duration: AppDurations.control,
  );
  Alignment _position = Alignment.bottomRight;
  AlignmentTween? _snapPath;
  bool _expanded = false;

  Alignment get _alignment =>
      _snapPath?.transform(AppMotion.standardCurve.transform(_snap.value)) ??
      _position;

  @override
  void dispose() {
    _snap.dispose();
    super.dispose();
  }

  void _drag(Offset delta, BoxConstraints bounds) {
    final alignment = _alignment;
    final width = bounds.maxWidth - _compactWidth;
    final height = bounds.maxHeight - _compactHeight;
    _snap.stop();
    setState(() {
      _snapPath = null;
      _position = Alignment(
        width > 0
            ? (alignment.x + 2 * delta.dx / width).clamp(-1, 1)
            : alignment.x,
        height > 0
            ? (alignment.y + 2 * delta.dy / height).clamp(-1, 1)
            : alignment.y,
      );
    });
  }

  void _dock() {
    final from = _alignment;
    final target = Alignment(from.x < 0 ? -1 : 1, from.y);
    final animate = !MediaQuery.disableAnimationsOf(context) && from != target;
    setState(() {
      _position = target;
      _snapPath = animate ? AlignmentTween(begin: from, end: target) : null;
    });
    if (animate) _snap.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final playback = ref.watch(noisePreviewProvider);
    final selection = playback.selection;
    if (selection == null) return const SizedBox.shrink();
    final option =
        kNoiseOptions.firstWhere((option) => option.id == selection.id);
    final tokens = AppTokens.of(context);
    final compactBackground = Theme.of(context).brightness == Brightness.dark
        ? DuskColors.panel
        : DuskColors.canvas;
    final remaining = playback.remainingLabel;
    final status = playback.failure ??
        (playback.isPlaying
            ? (remaining == null ? '正在播放' : '$remaining 后停止')
            : '已暂停');
    final title = Text(
      option.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: _expanded ? tokens.textPrimary : DuskColors.cream,
          ),
    );

    final player = AnimatedSize(
      alignment: _position,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.control,
      curve: AppMotion.standardCurve,
      child: SizedBox(
        width: _expanded ? 324 : _compactWidth,
        height: _expanded ? null : _compactHeight,
        child: QuietSurface(
          key: const ValueKey('noise-preview-player'),
          padding: EdgeInsets.all(_expanded ? 6 : 4),
          tint: _expanded
              ? tokens.bgCardSolid
              : compactBackground.withValues(
                  alpha: MediaQuery.highContrastOf(context) ? 1 : 0.9,
                ),
          borderColor:
              _expanded ? null : DuskColors.cream.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadii.panel),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Pressable(
                      semanticLabel:
                          '${_expanded ? '收起' : '展开'}悬浮播放器，${option.label}，$status',
                      onTap: () => setState(() => _expanded = !_expanded),
                      feedbackColor: _expanded ? null : DuskColors.cream,
                      child: ExcludeSemantics(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: _expanded ? 6 : 2),
                            child: Row(
                              children: [
                                if (playback.failure != null)
                                  Icon(Icons.error_outline,
                                      size: 18,
                                      color: _expanded
                                          ? tokens.danger
                                          : AppTokens.dark.danger)
                                else if (playback.isPlaying)
                                  NoisePlayingBars(
                                      color: _expanded
                                          ? tokens.accent
                                          : DuskColors.sage)
                                else
                                  option.icon(
                                      18,
                                      _expanded
                                          ? tokens.textSecondary
                                          : DuskColors.muted),
                                SizedBox(width: _expanded ? 6 : 4),
                                Expanded(
                                  child: _expanded
                                      ? Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            title,
                                            Text(
                                              status,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: playback.failure ==
                                                            null
                                                        ? tokens.textSecondary
                                                        : tokens.danger,
                                                  ),
                                            ),
                                          ],
                                        )
                                      : title,
                                ),
                                if (_expanded)
                                  AppIcons.chevronDown(
                                      size: 16, color: tokens.textSecondary),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  AppIconButton(
                    label: playback.isPlaying ? '暂停播放' : '继续播放',
                    feedbackColor: _expanded ? null : DuskColors.cream,
                    onTap:
                        playback.busy ? null : () => playback.toggle(selection),
                    child: NoisePlayGlyph(
                      selected: true,
                      playing: playback.isPlaying,
                      loading: playback.loading != null,
                      size: _expanded ? 38 : 32,
                    ),
                  ),
                ],
              ),
              if (_expanded)
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      children: [
                        NoisePreviewSettings(playback: playback),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            AppButton(
                              label: '选择音效',
                              onTap: widget.onOpenCatalog,
                            ),
                            AppButton(
                              label: '关闭播放器',
                              onTap: playback.busy
                                  ? null
                                  : () {
                                      setState(() => _expanded = false);
                                      playback.stop();
                                    },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, bounds) => AnimatedBuilder(
        animation: _snap,
        builder: (_, child) => Align(alignment: _alignment, child: child),
        child: GestureDetector(
          onPanUpdate:
              _expanded ? null : (details) => _drag(details.delta, bounds),
          onPanEnd: _expanded ? null : (_) => _dock(),
          onPanCancel: _expanded ? null : _dock,
          child: player,
        ),
      ),
    );
  }
}

class NoisePreviewSettings extends StatelessWidget {
  const NoisePreviewSettings({super.key, required this.playback});

  final NoisePreviewController playback;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final text = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        VolumeSlider(
          value: playback.volume,
          color: tokens.accent,
          onChanged: playback.changeVolume,
          showPercentage: true,
        ),
        Text('定时关闭', style: text),
        Wrap(
          spacing: 4,
          children: [
            for (final minutes in NoisePreviewController.timerChoices)
              AppButton(
                label: minutes == null ? '不限' : '$minutes分',
                selected: playback.timerMinutes == minutes,
                variant: playback.timerMinutes == minutes
                    ? AppButtonVariant.tonal
                    : AppButtonVariant.text,
                foregroundColor: playback.timerMinutes == minutes
                    ? tokens.accent
                    : tokens.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                onTap: () => playback.selectTimer(minutes),
              ),
          ],
        ),
      ],
    );
  }
}

class NoiseControlButton extends StatelessWidget {
  const NoiseControlButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
  });

  final String label;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppIconButton(label: label, onTap: onTap, child: child);
  }
}
