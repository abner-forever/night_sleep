import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/app/noise_preview.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/theme/app_tokens.dart';
import 'package:night_sleep/core/widgets/app_sheet.dart';
import 'package:night_sleep/core/widgets/ios_controls.dart';
import 'package:night_sleep/core/widgets/quiet_surface.dart';
import 'package:night_sleep/features/sleep/data/noise_player.dart';
import 'package:night_sleep/features/sleep/data/noise_asset.dart';
import 'package:night_sleep/features/sleep/presentation/sheets/noise_sheet.dart';
import 'package:night_sleep/features/sleep/presentation/widgets/noise_controls.dart';
import 'package:night_sleep/features/sleep/presentation/widgets/noise_preview_player.dart';

/// The sleep-sounds sheet's control over playback.
///
/// The audio itself cannot be heard here, so what these cover is the part that
/// would otherwise let the UI lie: that a sound is only shown as playing once
/// the platform accepted it, that a refusal is reported instead of leaving a
/// stop button over silence, and that the timer and the volume slider really
/// reach the player.
class _FakePlayer extends NoisePlayer {
  _FakePlayer({this.failWith});

  /// When set, [play] throws this message the way a real failure would.
  final String? failWith;

  final List<String> calls = [];

  @override
  Future<void> play(NoiseKind kind, {required double volume}) async {
    calls.add('play:${kind.id}:${volume.toStringAsFixed(2)}');
    if (failWith != null) {
      throw NoisePlaybackFailure(failWith!);
    }
  }

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume({required double volume}) async => calls.add('resume');

  @override
  Future<void> setVolume(double volume) async {
    calls.add('volume:${volume.toStringAsFixed(2)}');
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
  }

  @override
  Future<void> dispose() async {
    calls.add('dispose');
  }
}

void main() {
  Future<void> pumpSheet(WidgetTester tester, NoisePlayer player,
      {FakeViewPadding padding = const FakeViewPadding(),
      Size surface = const Size(430, 900)}) async {
    tester.view.physicalSize = surface;
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = padding;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [noisePreviewPlayerProvider.overrideWithValue(player)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: NoiseSheet()),
        ),
      ),
    );
    // 显式推两帧即可：播放动效使用显式帧推进。
    await tester.pump();
  }

  /// Lets the async tap handler finish and any animation advance.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  testWidgets('音效卡按压不缩放，横滑不退出，下拉关闭全屏弹窗', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final player = _FakePlayer();
    await tester.pumpWidget(ProviderScope(
      overrides: [noisePreviewPlayerProvider.overrideWithValue(player)],
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(body: SizedBox()),
      ),
    ));
    showNoiseSheet(tester.element(find.byType(Scaffold)));
    await tester.pumpAndSettle();
    final image = find
        .descendant(of: find.byType(NoiseTile), matching: find.byType(Image))
        .first;
    final initial = tester.getRect(image);
    final press = await tester.startGesture(initial.center);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getRect(image), initial);
    await press.cancel();
    await tester.pumpAndSettle();
    await tester.dragFrom(Offset(6, initial.center.dy), const Offset(270, 0));
    await tester.pumpAndSettle();
    expect(find.byType(NoiseSheet), findsOneWidget);
    await tester.dragFrom(initial.center, const Offset(0, 310));
    await tester.pumpAndSettle();
    expect(find.byType(NoiseSheet), findsNothing);
    expect(player.calls, isEmpty);
  });

  testWidgets('全屏音效弹层的关闭与标题位于状态栏下方', (tester) async {
    await pumpSheet(tester, _FakePlayer(),
        padding: const FakeViewPadding(top: 59, bottom: 34));
    expect(tester.getTopLeft(find.text('助眠音效')).dy, greaterThanOrEqualTo(59));
    final close = find.bySemanticsLabel('关闭助眠音效');
    expect(close, findsOneWidget);
    expect(tester.getTopLeft(close).dy, greaterThanOrEqualTo(59));
    expect(close.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('选中一个声音会把它交给播放器', (tester) async {
    final player = _FakePlayer();
    await pumpSheet(tester, player);

    await tester.tap(find.text('溪流'));
    await settle(tester);

    expect(player.calls.first, 'play:stream:0.50', reason: '应把溪流和当前音量交给播放器');
    expect(find.byType(NoisePlayingBars), findsOneWidget);
    expect(find.bySemanticsLabel('溪流，暂停播放'), findsOneWidget);
  });

  testWidgets('393×852 下五条音效一屏内可点，播放设置默认收起', (tester) async {
    await pumpSheet(
      tester,
      _FakePlayer(),
      surface: const Size(393, 852),
      padding: const FakeViewPadding(top: 47, bottom: 34),
    );

    expect(find.text('溪流').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('打开播放设置').hitTestable(), findsOneWidget);
    expect(find.byType(VolumeSlider), findsNothing);
    final covers = find.descendant(
        of: find.byType(NoiseTile), matching: find.byType(Image));
    expect(tester.widgetList<Image>(covers).map((image) => image.image).toSet(),
        hasLength(5));
    final categories = find.byType(SegmentedControl<String>);
    expect(tester.widget<SegmentedControl<String>>(categories).trackColor,
        AppTokens.of(tester.element(categories)).bgMuted);
    expect(
      tester.getRect(find.byType(NoiseTile).first).width,
      greaterThanOrEqualTo(160),
      reason: '手机端应使用两列大卡片',
    );

    final scrollable = find
        .descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    expect(
      tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
      0,
      reason: '默认收起控制时五张照片都应可见',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('再次点击同一个声音会暂停，随后可继续播放', (tester) async {
    final player = _FakePlayer();
    await pumpSheet(tester, player);

    await tester.tap(find.text('溪流'));
    await settle(tester);
    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is NoiseTile && widget.option.id == 'stream',
      ),
    );
    await settle(tester);

    expect(player.calls, contains('pause'));
    expect(find.byType(NoisePlayingBars), findsNothing);
    await tester.tap(find.text('溪流'));
    await settle(tester);
    expect(player.calls, contains('resume'));
    expect(find.byType(NoisePlayingBars), findsOneWidget);
  });

  testWidgets('切换到另一个声音时不会重复 stop', (tester) async {
    final player = _FakePlayer();
    await pumpSheet(tester, player);

    await tester.tap(find.text('溪流'));
    await settle(tester);
    await tester.tap(find.text('篝火'));
    await settle(tester);

    expect(player.calls, contains('play:fire:0.50'));
    expect(player.calls, isNot(contains('stop')), reason: '换声音是替换，不是先停后放');
  });

  testWidgets('播放失败时如实报错，且不显示为正在播放', (tester) async {
    final player = _FakePlayer(failWith: '无法生成音频');
    await pumpSheet(tester, player);

    await tester.tap(find.text('溪流'));
    await settle(tester);

    expect(find.text('无法生成音频'), findsOneWidget);
    expect(
      find.textContaining('正在播放'),
      findsNothing,
      reason: '平台拒绝了就不能显示成正在播放',
    );
    expect(find.textContaining('正在播放「溪流」'), findsNothing);
  });

  testWidgets('底部播放设置调整音量和定时，关闭后目录位置不变', (tester) async {
    final player = _FakePlayer();
    await pumpSheet(tester, player);

    await tester.tap(find.text('溪流'));
    await settle(tester);
    final tilePosition = tester.getTopLeft(find.text('溪流'));
    await tester.tap(find.bySemanticsLabel('打开播放设置'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('播放设置').hitTestable(), findsOneWidget);
    final chips = tester.widgetList<TimerChip>(find.byType(TimerChip));
    expect(chips, hasLength(4));
    for (final chip in chips) {
      final rect = tester.getRect(find.byWidget(chip));
      expect(rect.width, greaterThan(60));
      expect(tester.getCenter(find.text(chip.label)).dy,
          closeTo(rect.center.dy, .5));
    }
    expect(
        tester.getTopLeft(find.text('播放设置')).dy,
        greaterThan(tester.view.physicalSize.height /
            tester.view.devicePixelRatio /
            2));
    expect(tester.getTopLeft(find.text('溪流')), tilePosition);
    player.calls.clear();

    final track = tester.getRect(find.byType(CupertinoSlider));

    await tester.dragFrom(track.center, Offset(-track.width / 4, 0));
    await settle(tester);

    expect(
      player.calls.where((call) => call.startsWith('volume:')),
      isNotEmpty,
      reason: '音量变化必须到达播放器',
    );
    // Dragging left of centre must lower it.
    final last = player.calls.lastWhere((call) => call.startsWith('volume:'));
    expect(
      double.parse(last.split(':')[1]),
      lessThan(0.5),
      reason: '向左拖动应降低音量',
    );
    await tester.tap(find.text('15分'));
    await settle(tester);
    await tester.tap(find.text('完成'));
    await settle(tester);
    expect(find.text('播放设置'), findsNothing);
    expect(find.text('溪流').hitTestable(), findsOneWidget);
    final ref =
        tester.element(find.byType(NoiseSheet)) as ConsumerStatefulElement;
    expect(ref.read(noisePreviewProvider).timerMinutes, 15);
    expect(ref.read(noisePreviewProvider).isPlaying, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏下面板限宽，照片网格保持三列且不溢出', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showNoiseSheet(context),
                  child: const Text('打开'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('打开'));
    // 同样只推进到面板完全展开，避免把图片解码等间接异步算进布局断言。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final panel = tester.getRect(find.byType(AppSheet));
    expect(panel.height, lessThanOrEqualTo(680));
    final tiles = find.byType(NoiseTile);
    expect(tiles, findsNWidgets(kNoiseOptions.length));

    final rects = tester
        .widgetList<NoiseTile>(tiles)
        .map((tile) => tester.getRect(find.byWidget(tile)))
        .toList();
    expect(
      rects.map((rect) => rect.left).toSet().length,
      3,
      reason: '宽屏音效照片应排成三列',
    );
    expect(
      rects.map((rect) => rect.top).toSet().length,
      2,
      reason: '五条音效按三列排成两行',
    );
    for (final rect in rects) {
      expect(rect.left, greaterThanOrEqualTo(panel.left));
      expect(rect.right, lessThanOrEqualTo(panel.right));
      expect(rect.width, lessThanOrEqualTo(panel.width / 3));
    }
  });

  testWidgets('退出目录后继续播放，悬浮播放器可展开、暂停和关闭', (tester) async {
    final player = _FakePlayer();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [noisePreviewPlayerProvider.overrideWithValue(player)],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(builder: (context) {
              void open() => showNoiseSheet(context);
              return Column(
                children: [
                  TextButton(onPressed: open, child: const Text('打开音效')),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
                      child: NoisePreviewPlayer(onOpenCatalog: open),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开音效'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('溪流'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('关闭助眠音效'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(player.calls, ['play:stream:0.50']);
    expect(find.text('正在播放'), findsNothing);
    final compact = find.byKey(const ValueKey('noise-preview-player'));
    final beforeDrag = tester.getRect(compact);
    expect(beforeDrag.right, closeTo(382, 1));
    expect(beforeDrag.width, closeTo(116, 1));
    expect(tester.widget<QuietSurface>(compact).tint,
        DuskColors.panel.withValues(alpha: 0.9));
    await tester.drag(compact, const Offset(-175, -150));
    await settle(tester);
    final dockedLeft = tester.getRect(compact);
    expect(dockedLeft.left, closeTo(8, 1));
    expect(dockedLeft.top, lessThan(beforeDrag.top));
    expect(player.calls, ['play:stream:0.50']);
    tester.view.physicalSize = const Size(360, 844);
    await settle(tester);
    expect(tester.getRect(compact).left, closeTo(8, 1));
    tester.view.physicalSize = const Size(390, 844);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^展开悬浮播放器')));
    await settle(tester);
    expect(find.byType(VolumeSlider), findsOneWidget);
    expect(find.text('正在播放'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^收起悬浮播放器')));
    await settle(tester);
    expect(find.byType(VolumeSlider), findsNothing);
    expect(tester.getRect(compact).left, closeTo(dockedLeft.left, 1));
    await tester.drag(compact, const Offset(175, 500));
    await settle(tester);
    expect(tester.getRect(compact).right, closeTo(382, 1));
    expect(tester.getRect(compact).bottom, closeTo(820, 1));

    await tester.tap(find.bySemanticsLabel('暂停播放'));
    await settle(tester);
    expect(player.calls.last, 'pause');
    expect(find.bySemanticsLabel(RegExp(r'^展开悬浮播放器.*已暂停')), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('继续播放'));
    await settle(tester);
    expect(player.calls.last, 'resume');

    await tester.tap(find.bySemanticsLabel(RegExp(r'^展开悬浮播放器')));
    await settle(tester);
    await tester.tap(find.text('关闭播放器'));
    await settle(tester);
    expect(player.calls.last, 'stop');
    expect(find.byKey(const ValueKey('noise-preview-player')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('定时关闭跨页面生效，到期清除播放状态', (tester) async {
    final player = _FakePlayer();
    await pumpSheet(tester, player);
    final ref =
        tester.element(find.byType(NoiseSheet)) as ConsumerStatefulElement;
    final playback = ref.read(noisePreviewProvider);

    playback.selectTimer(15);
    await tester.tap(find.text('溪流'));
    await settle(tester);
    await tester.pump(const Duration(minutes: 15));
    await tester.pump();

    expect(player.calls.last, 'stop');
    expect(playback.selection, isNull);
    expect(find.byType(NoisePlayingBars), findsNothing);
  });
}
