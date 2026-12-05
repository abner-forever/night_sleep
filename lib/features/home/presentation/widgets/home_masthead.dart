import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 开屏只在归位时读取真实布局框，宽屏侧栏、安全区和大字号都参与定位。
class HomeLaunchTargets {
  final title = GlobalKey();
  final lake = GlobalKey();
  final moon = GlobalKey();
  final cloudDrift = ValueNotifier<double>(LakeClouds.openingDrift);
}

class HomeLaunchScope extends InheritedWidget {
  const HomeLaunchScope(
      {super.key, required this.targets, required super.child});

  final HomeLaunchTargets? targets;

  static HomeLaunchTargets? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeLaunchScope>()?.targets;

  @override
  bool updateShouldNotify(HomeLaunchScope oldWidget) =>
      oldWidget.targets != targets;
}

class HomeBrandTitle extends StatelessWidget {
  const HomeBrandTitle({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Text('夜深',
      style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w600,
          color: color,
          letterSpacing: -.84));
}

/// 开屏与首页共用的月湖底图、月面颜色和照片坐标。
const moonLakePhoto = AssetImage('assets/images/launch-lake.jpg');

/// 云的水平位移按当前天空宽度计算，归位时接入首页的慢速漂移。
class LakeClouds extends StatelessWidget {
  const LakeClouds({super.key, required this.drift});
  final double drift;

  static const openingDrift = -.24;
  static const _cycleMs = 60000;

  static double ambientDrift(double elapsedMs) =>
      .14 * math.sin(2 * math.pi * elapsedMs / _cycleMs);

  static double launchDrift(double progress, Duration duration) {
    final remaining = 1 - progress;
    final ms = duration.inMilliseconds.toDouble();
    // 额外的入场位移在交接点速度为零，保留下层云原有的速度。
    return ambientDrift(-ms * remaining) +
        (openingDrift - ambientDrift(-ms)) * remaining * remaining;
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ClipRect(
          child: LayoutBuilder(builder: (context, bounds) {
            final width = bounds.maxWidth;
            final height = bounds.maxHeight;
            return Stack(children: [
              Positioned(
                left: width * .03,
                top: math.min(height * .055, 38),
                width: width * .94,
                height: math.min(width * .26, height * .68),
                child: Transform.translate(
                  offset: Offset(width * drift, 0),
                  child: const RepaintBoundary(
                    child: ColorFiltered(
                      // 保留薄云的纹理，提高云丝的不透明度，让蓝灰天空上也看得到漂移。
                      colorFilter: ColorFilter.matrix([
                        0,
                        0,
                        0,
                        0,
                        195,
                        0,
                        0,
                        0,
                        0,
                        211,
                        0,
                        0,
                        0,
                        0,
                        230,
                        0,
                        0,
                        0,
                        3,
                        0,
                      ]),
                      child: Image(
                          image: AssetImage('assets/images/launch-clouds.png'),
                          fit: BoxFit.fill,
                          excludeFromSemantics: true),
                    ),
                  ),
                ),
              ),
            ]);
          }),
        ),
      );
}

class HomeCloudDrift extends StatefulWidget {
  const HomeCloudDrift({super.key});

  @override
  State<HomeCloudDrift> createState() => _HomeCloudDriftState();
}

class _HomeCloudDriftState extends State<HomeCloudDrift>
    with WidgetsBindingObserver {
  // 慢移时只更新云层的平移，后台或路由不可见时停表。
  static const _step = Duration(milliseconds: 32);
  Timer? _timer;
  int _elapsedMs = 0;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = HomeLaunchScope.of(context) == null &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _syncTimer(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncTimer(state);

  void _syncTimer(AppLifecycleState? state) {
    if (_visible && (state == null || state == AppLifecycleState.resumed)) {
      if (_timer != null) return;
      final startMs = _elapsedMs;
      _timer = Timer.periodic(
          _step,
          (timer) => setState(() {
                _elapsedMs = startMs + timer.tick * _step.inMilliseconds;
              }));
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final targets = HomeLaunchScope.of(context);
    if (targets != null) {
      return ValueListenableBuilder<double>(
        valueListenable: targets.cloudDrift,
        builder: (_, drift, __) => LakeClouds(drift: drift),
      );
    }
    return LakeClouds(drift: LakeClouds.ambientDrift(_elapsedMs.toDouble()));
  }
}

class LakeMoon extends StatelessWidget {
  const LakeMoon({super.key});

  static const color = Color(0xFFF1E6C8);

  // 1200 × 800 原图中的月心和直径，与 iOS 原生启动图的位置一致。
  static Rect openingRect(Size viewport) {
    // Android 首帧可能先以 0×0 viewport 布局，避免下面的缩放计算产生 NaN。
    if (viewport.isEmpty) return Rect.zero;
    const photo = Size(1200, 800);
    final fit = applyBoxFit(BoxFit.cover, photo, viewport);
    final crop = Alignment.center.inscribe(fit.source, Offset.zero & photo);
    final scale = viewport.width / crop.width;
    return Rect.fromCircle(
      center: (const Offset(535, 222) - crop.topLeft) * scale,
      radius: 16 * scale,
    );
  }

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.fromBorderSide(
              BorderSide(color: Color(0x807F704F), width: .6)),
          boxShadow: [BoxShadow(color: Color(0x26F1E6C8), blurRadius: 9)],
        ),
      );
}

class HomeLakeBackground extends StatelessWidget {
  const HomeLakeBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final targets = HomeLaunchScope.of(context);
    final inset = MediaQuery.paddingOf(context).top;
    return Stack(fit: StackFit.expand, children: [
      ShaderMask(
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0, .64, 1],
        ).createShader(rect),
        blendMode: BlendMode.dstIn,
        child: const Stack(fit: StackFit.expand, children: [
          Image(
            key: ValueKey('home-header-background'),
            image: moonLakePhoto,
            fit: BoxFit.cover,
            alignment: Alignment(0, -.2),
          ),
          HomeCloudDrift(),
        ]),
      ),
      Positioned(
        top: inset + 8,
        left: 0,
        right: 0,
        child: Align(
            alignment: const Alignment(.16, 0),
            child: SizedBox.square(
                key: targets?.moon,
                dimension: 22,
                child: Opacity(
                    opacity: targets == null ? 1 : 0,
                    child: const LakeMoon()))),
      ),
    ]);
  }
}
