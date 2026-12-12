import 'package:material_ui/material_ui.dart';

import '../../../core/platform/haptics.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_basics.dart';
import '../../../core/widgets/atmosphere.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/quiet_surface.dart';

enum _OnboardingScene { journal, sound, trend }

class _Slide {
  const _Slide({
    required this.scene,
    required this.title,
    required this.body,
  });

  final _OnboardingScene scene;
  final String title;
  final String body;
}

const _slides = [
  _Slide(
    scene: _OnboardingScene.journal,
    title: '记录你的每一夜',
    body: '花一分钟记下入睡与起床时间、感受和梦境，「夜深」就能帮你建立专属的睡眠规律。',
  ),
  _Slide(
    scene: _OnboardingScene.sound,
    title: '聆听夜间的声音',
    body: '开启夜间录音后，自动检测打鼾与梦话，并生成可回放的片段与睡眠洞察。',
  ),
  _Slide(
    scene: _OnboardingScene.trend,
    title: '看见长期的趋势',
    body: '深睡、浅睡、REM 与评分随时间可视化，让你的作息改善有据可依。',
  ),
];

/// First-run introduction. The three scenes mirror the latest design source.
class OnboardingOverlay extends StatefulWidget {
  const OnboardingOverlay({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingOverlay> createState() => _OnboardingOverlayState();
}

class _OnboardingOverlayState extends State<OnboardingOverlay> {
  int _step = 0;

  bool get _isLast => _step == _slides.length - 1;

  void _next() {
    AppHaptics.select();
    if (_isLast) {
      widget.onDone();
    } else {
      setState(() => _step++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final padding = MediaQuery.paddingOf(context);
    final slide = _slides[_step];
    final available = MediaQuery.sizeOf(context).width - padding.horizontal;
    final side = ((available - NativeLayout.panelWidth) / 2)
        .clamp(NativeLayout.heroMargin, double.infinity);

    return Positioned.fill(
      child: Atmosphere(
        scenic: true,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            padding.left + side,
            (padding.top > 24 ? padding.top : 24) + 8,
            padding.right + side,
            padding.bottom + 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: AppButton(
                  label: '跳过',
                  haptic: false,
                  foregroundColor: tokens.textMuted,
                  onTap: () {
                    AppHaptics.select();
                    widget.onDone();
                  },
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: AnimatedSwitcher(
                      duration: AppDurations.selection,
                      switchInCurve: AppMotion.standardCurve,
                      child: Column(
                        key: ValueKey(_step),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 340),
                            child: OnboardingArtwork(scene: slide.scene),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w600,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 352),
                            child: Text(
                              slide.body,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.55,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: i == _step ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _step ? tokens.accent : tokens.borderStrong,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              PrimaryAction(
                label: _isLast ? '开始使用' : '下一步',
                onTap: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OnboardingArtwork extends StatelessWidget {
  const OnboardingArtwork({super.key, required this.scene});

  final Object scene;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final icon = switch (scene) {
      _OnboardingScene.sound => AppIcons.wave(size: 40, color: tokens.accent),
      _OnboardingScene.trend => AppIcons.chart(size: 40, color: tokens.accent),
      _ => AppIcons.reviewJournal(size: 40, color: tokens.accent),
    };
    return Center(
        child: SizedBox.square(
      dimension: 88,
      child: QuietSurface(
        borderRadius: BorderRadius.circular(AppRadii.hero),
        child: Center(child: icon),
      ),
    ));
  }
}
