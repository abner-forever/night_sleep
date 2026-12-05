import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/widgets/app_menu_field.dart';
import 'package:night_sleep/core/widgets/liquid_glass.dart';

void main() {
  testWidgets('下拉弹层适应选项和触发框，并使用统一圆角', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<Rect> openMenu({
      required double screenWidth,
      required List<String> options,
      double? triggerWidth,
      double textScale = 1,
      bool expand = true,
      bool dark = false,
    }) async {
      tester.view.physicalSize = Size(screenWidth, 600);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: triggerWidth ?? screenWidth / 2,
                child: AppMenuField(
                  value: '当前值',
                  options: options,
                  selected: options.first,
                  expand: expand,
                  onPick: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      final trigger = find.ancestor(
        of: find.text('当前值'),
        matching: find.byType(LiquidGlass),
      );
      final triggerRect = tester.getRect(trigger);
      final radius = tester.widget<LiquidGlass>(trigger).borderRadius;
      await tester.tap(find.text('当前值'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final menu = find.ancestor(
        of: find.text(options.last),
        matching: find.byType(LiquidGlass),
      );
      final option = find.widgetWithText(MenuItemButton, options.last);
      final shape =
          tester.widget<MenuItemButton>(option).style?.shape?.resolve({});
      expect(shape, RoundedRectangleBorder(borderRadius: radius!));
      expect(tester.widget<LiquidGlass>(menu).borderRadius, radius);
      final menuRect = tester.getRect(menu);
      if (expand) {
        expect(menuRect.width, closeTo(triggerRect.width, 0.01));
      } else {
        expect(tester.getSize(option).width,
            greaterThanOrEqualTo(triggerRect.width - 0.01));
        expect(menuRect.right, closeTo(triggerRect.right, 1));
      }
      return menuRect;
    }

    const shortOptions = ['A', 'B'];
    const modelOptions = ['A', 'model-v'];
    const longOptions = ['A', 'custom-model-with-a-very-long-identifier'];
    final short = await openMenu(
        screenWidth: 430,
        options: shortOptions,
        triggerWidth: 100,
        expand: false);
    final model = await openMenu(
        screenWidth: 430,
        options: modelOptions,
        triggerWidth: 100,
        expand: false);
    final scaled = await openMenu(
      screenWidth: 430,
      options: modelOptions,
      triggerWidth: 100,
      textScale: 1.5,
      expand: false,
    );
    final wide = await openMenu(
      screenWidth: 1024,
      options: longOptions,
      dark: true,
    );
    final inline = await openMenu(
      screenWidth: 1024,
      options: longOptions,
      triggerWidth: 130,
      expand: false,
      dark: true,
    );
    final narrow = await openMenu(screenWidth: 144, options: longOptions);
    final wideInline = await openMenu(
      screenWidth: 1024,
      options: shortOptions,
      triggerWidth: 200,
      expand: false,
    );
    final fullWidth = await openMenu(
        screenWidth: 320, options: shortOptions, triggerWidth: 320);
    await openMenu(
      screenWidth: 390,
      options: ['deepseek-flash', 'deepseek-v4-pro'],
      triggerWidth: 165,
    );

    expect(short.width, 112);
    expect(model.width, greaterThan(short.width));
    expect(scaled.width, greaterThan(model.width));
    expect(wide.width, 512);
    expect(inline.width, 170);
    expect(wideInline.width, 210);
    expect(narrow.width, 72);
    expect(narrow.left, greaterThanOrEqualTo(0));
    expect(narrow.right, lessThanOrEqualTo(144));
    expect(fullWidth.width, 320);
  });
}
