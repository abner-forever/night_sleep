import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/platform/system_bars.dart';
import '../../../core/theme/app_tokens.dart';
import '../../home/presentation/widgets/home_masthead.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    this.waitingForSettings = false,
    this.targets,
  });

  final VoidCallback onFinished;
  final bool waitingForSettings;
  final HomeLaunchTargets? targets;
  static const duration = Duration(milliseconds: 1500);
  static const lake = moonLakePhoto;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: SplashScreen.duration,
  )
    ..addListener(() {
      widget.targets?.cloudDrift.value = _cloudDrift;
    })
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onFinished();
    });

  double get _cloudDrift =>
      LakeClouds.launchDrift(_controller.value, SplashScreen.duration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleStart();
  }

  @override
  void didUpdateWidget(SplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.waitingForSettings != widget.waitingForSettings) {
      _scheduleStart();
    }
  }

  // 等目的页完成布局再开始归位。设置慢时停在湖景，减少动态效果直接交接。
  void _scheduleStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.waitingForSettings || _controller.isCompleted) {
        return;
      }
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else if (!_controller.isAnimating) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Rect? _target(GlobalKey? key) {
    final target = key?.currentContext?.findRenderObject();
    final viewport = context.findRenderObject();
    if (target is! RenderBox ||
        !target.hasSize ||
        viewport is! RenderBox ||
        !viewport.hasSize) {
      return null;
    }
    return viewport.globalToLocal(target.localToGlobal(Offset.zero)) &
        target.size;
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final tokens = AppTokens.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: appSystemUiOverlayStyle(Brightness.dark),
      child: Semantics(
        label: '夜深',
        image: true,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(builder: (context, bounds) {
            final size = bounds.biggest;
            final viewport = Offset.zero & size;
            return AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = _controller.value;
                  final title = _target(widget.targets?.title);
                  final header = _target(widget.targets?.lake);
                  final dock =
                      const Interval(.10, .76, curve: Curves.easeInOutCubic)
                          .transform(t);
                  final reveal = const Interval(.10, 1, curve: Curves.easeInOut)
                      .transform(t);
                  final fallback =
                      Rect.fromLTWH(0, 0, size.width, size.height * .43);
                  final skyFrame =
                      Rect.lerp(viewport, header ?? fallback, dock)!;
                  final edge =
                      math.min(skyFrame.bottom, size.height * (1 - reveal));
                  // 照片收拢与首页揭开的速度不同，羽化始终贴着实际可见的下沿。
                  final feather = math.min(
                      (size.height * .13).clamp(48.0, 112.0),
                      size.height - edge);
                  final openingMoon = LakeMoon.openingRect(size);
                  final moon = _target(widget.targets?.moon);
                  final moonFrame = Rect.lerp(openingMoon,
                      moon ?? LakeMoon.openingRect(fallback.size), dock)!;
                  final start = Offset(padding.left + size.width * .065,
                      padding.top + (size.height - padding.vertical) * .63);
                  final destination = title?.topLeft ??
                      Offset(padding.left + 20, padding.top + 24);
                  final position = Offset.lerp(start, destination, dock)!;
                  final wide = size.width >= kWideLayoutBreakpoint;
                  return Stack(
                      clipBehavior: Clip.hardEdge,
                      fit: StackFit.expand,
                      children: [
                        Positioned.fromRect(
                          rect: skyFrame,
                          child: ShaderMask(
                            blendMode: BlendMode.dstIn,
                            shaderCallback: (rect) {
                              final bottom = edge - skyFrame.top;
                              return const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white,
                                  Color(0xDBFFFFFF),
                                  Color(0x24FFFFFF),
                                  Colors.transparent
                                ],
                                stops: [0, .25, .75, 1],
                              ).createShader(Rect.fromLTWH(
                                0,
                                bottom - feather,
                                rect.width,
                                math.max(1, feather),
                              ));
                            },
                            child: _LakeSky(
                                progress: t, dock: dock, drift: _cloudDrift),
                          ),
                        ),
                        Positioned.fromRect(
                            rect: moonFrame,
                            child: Opacity(
                                opacity: moon == null ? 1 - reveal : 1,
                                child: const LakeMoon())),
                        Positioned(
                            left: position.dx,
                            top: position.dy,
                            child: Opacity(
                                opacity: title == null ? 1 - reveal : 1,
                                child: Transform.scale(
                                    alignment: Alignment.topLeft,
                                    scale: lerpDouble(1.54, 1, dock)!,
                                    child: HomeBrandTitle(
                                        key: const ValueKey('launch-title'),
                                        color: Color.lerp(
                                            DuskColors.cream,
                                            wide
                                                ? tokens.textPrimary
                                                : Colors.white,
                                            dock)!)))),
                      ]);
                });
          }),
        ),
      ),
    );
  }
}

class _LakeSky extends StatelessWidget {
  const _LakeSky(
      {required this.progress, required this.dock, required this.drift});
  final double progress;
  final double dock;
  final double drift;

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      Image(
          image: moonLakePhoto,
          fit: BoxFit.cover,
          alignment: Alignment(0, -.2 * dock)),
      Opacity(
        opacity:
            const Interval(0, .24, curve: Curves.easeOut).transform(progress),
        child: LakeClouds(drift: drift),
      ),
    ]);
  }
}
