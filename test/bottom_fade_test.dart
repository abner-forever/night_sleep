import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/app/app_shell.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/theme/app_tokens.dart';
import 'package:night_sleep/core/widgets/app_sheet.dart';
import 'package:night_sleep/core/widgets/bottom_fade.dart';
import 'package:night_sleep/core/widgets/top_fade.dart';

void main() {
  Future<BottomFade> pumpBand(WidgetTester tester,
      {double height = 121}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: BottomFade(height: height),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<BottomFade>(find.byType(BottomFade));
  }

  LinearGradient fillGradient(WidgetTester tester) {
    final boxes = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(BottomFade),
        matching: find.byType(DecoratedBox),
      ),
    );
    return boxes
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .map((decoration) => decoration.gradient)
        .whereType<LinearGradient>()
        .single;
  }

  testWidgets('渐隐带不再重复模糊整屏背景', (tester) async {
    await pumpBand(tester);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('底栏上沿透明，手势区不透出列表内容', (tester) async {
    await pumpBand(tester);

    final gradient = fillGradient(tester);
    final colors = gradient.colors;
    expect(colors.length, 4);
    expect(colors.first.a, 0, reason: '带子顶边必须完全透明，否则会切出一条横线');
    expect(colors[2].a, closeTo(.48, .01));
    expect(colors.last.a, 1);
    // 透明度单调递增：上轻下重。抄顶部带时不反向就会在这里变红。
    for (var i = 1; i < colors.length; i++) {
      expect(colors[i].a, greaterThan(colors[i - 1].a));
    }
    expect(gradient.stops, [0.0, .38, .70, 1.0]);
  });

  testWidgets('高度由调用方决定，带子自己撑满宽度', (tester) async {
    await pumpBand(tester, height: 77);

    final rect = tester.getRect(find.byType(BottomFade));
    expect(rect.height, 77);
    expect(rect.width, tester.getRect(find.byType(Scaffold)).width);
  });

  testWidgets('整条带不拦手势', (tester) async {
    await pumpBand(tester);

    expect(
      find.descendant(
        of: find.byType(BottomFade),
        matching: find.byType(IgnorePointer),
      ),
      findsOneWidget,
    );
  });

  // ---- 接入外壳 ----
  //
  // 与 `test/tab_bar_inset_test.dart` 同构：`Scaffold` → `SafeArea(top: false,
  // bottom: false)` → `AppShell`。底部安全区不会被 `SafeArea` 摘掉，外壳因此
  // 读得到 34px，与真机一致。
  Widget shell({required double safeBottom, required Size size}) => MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: EdgeInsets.only(bottom: safeBottom),
          ),
          child: Scaffold(
            body: SafeArea(
              top: false,
              bottom: false,
              child: AppShell(
                current: AppTab.home,
                onSelect: (_) {},
                child: Builder(
                  builder: (context) => ListView(
                    padding: EdgeInsets.only(bottom: pageBottomInset(context)),
                    children: const [SizedBox(height: 2000)],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Future<void> pumpShell(
    WidgetTester tester, {
    double safeBottom = 34,
    Size size = const Size(402, 874),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(shell(safeBottom: safeBottom, size: size));
    await tester.pumpAndSettle();
  }

  testWidgets('非原生底栏仅在胶囊内使用磨砂模糊', (tester) async {
    await pumpShell(tester);
    final nav = find.byKey(const ValueKey('app-bottom-navigation'));
    final filter =
        find.descendant(of: nav, matching: find.byType(BackdropFilter));
    expect(
        tester.widget<BackdropFilter>(filter).filter,
        ui.ImageFilter.blur(
            sigmaX: NativeLayout.blur, sigmaY: NativeLayout.blur));
    expect(find.ancestor(of: filter, matching: find.byType(ClipRRect)),
        findsWidgets);
  },
      variant: const TargetPlatformVariant(<TargetPlatform>{
        TargetPlatform.iOS,
        TargetPlatform.android,
      }));

  testWidgets('手机底部渐隐从悬浮栏上沿开始', (tester) async {
    await pumpShell(tester);
    expect(
        tester.getRect(find.byType(BottomFade)).top,
        tester
            .getRect(find.byKey(const ValueKey('app-bottom-navigation')))
            .top);
    expect(find.byKey(const ValueKey('app-bottom-navigation')), findsOneWidget);
  });

  testWidgets('宽屏使用悬浮底栏', (tester) async {
    await pumpShell(tester, size: const Size(1024, 900));
    expect(
        tester.getRect(find.byType(BottomFade)).top,
        tester
            .getRect(find.byKey(const ValueKey('app-bottom-navigation')))
            .top);
    expect(find.byKey(const ValueKey('app-bottom-navigation')), findsOneWidget);
  });

  testWidgets('弹层只收起顶部渐隐，底栏保留原实例并暂停点击', (tester) async {
    await pumpShell(tester);

    // 先把页面滚起来，让顶部带处于「该显示」的状态。否则拿 `TopFade` 当对照组时
    // 它本来就是收起的，证明不了 `openSheetCount` 真的接进了外壳。
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.widget<TopFade>(find.byType(TopFade)).visible, isTrue);

    final bar = find.byKey(const ValueKey('app-bottom-navigation'));
    final original = tester.element(bar);
    expect(bar.hitTestable(), findsOneWidget);
    addTearDown(() => openSheetCount.value = 0);
    openSheetCount.value = 1;
    await tester.pumpAndSettle();

    expect(
      tester.widget<TopFade>(find.byType(TopFade)).visible,
      isFalse,
      reason: '对照组：顶部带确实响应了 openSheetCount',
    );
    expect(find.byType(BottomFade), findsOneWidget);
    expect(tester.element(bar), same(original));
    expect(bar.hitTestable(), findsNothing);
    openSheetCount.value = 0;
    await tester.pumpAndSettle();
    expect(tester.element(bar), same(original));
    expect(bar.hitTestable(), findsOneWidget);
  });

  testWidgets('浅色首页顶部渐隐使用轻量蓝色柔化', (tester) async {
    await pumpShell(tester);

    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();

    final fade = tester.widget<TopFade>(find.byType(TopFade));
    expect(fade.visible, isTrue);
    expect(
      fade.tint!.a,
      closeTo(0.22, 0.01),
      reason: '首页顶部不能再用接近不透明的白底或深黑阴影',
    );
    expect(fade.blurSigma, 8, reason: '首页模糊应比通用页面更轻');
  });

  // 同样按 iPhone 的几何来量（底栏贴齐 34pt 安全区），所以钉住 iOS。
  testWidgets(
    '底栏上方的内容仍可点击',
    (tester) async {
      var taps = 0;
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(402, 874),
              padding: EdgeInsets.only(bottom: 34),
            ),
            child: Scaffold(
              body: SafeArea(
                top: false,
                bottom: false,
                child: AppShell(
                  current: AppTab.home,
                  onSelect: (_) {},
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => taps++,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bar =
          tester.getRect(find.byKey(const ValueKey('app-bottom-navigation')));
      await tester.tapAt(bar.topCenter - const Offset(0, 4));
      expect(taps, 1);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
