import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/widgets/ios_controls.dart';

void main() {
  testWidgets('拖动松手后，等待异步确认期间滑块不反向', (tester) async {
    final saved = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) => IosToggle(
              value: saved.isCompleted,
              onChanged: (_) async {
                await saved.future;
                setState(() {});
              },
            ),
          ),
        ),
      ),
    );
    final toggle = find.byType(IosToggle);
    final thumb =
        find.descendant(of: toggle, matching: find.byType(Positioned)).last;
    final gesture = await tester.startGesture(tester.getCenter(toggle));
    await gesture.moveBy(const Offset(22, 0));
    await gesture.moveBy(const Offset(14, 0));
    await tester.pump();
    final dragged = tester.getCenter(thumb).dx;
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getCenter(thumb).dx, greaterThanOrEqualTo(dragged));
    saved.complete();
    await tester.pumpAndSettle();
    expect(tester.getCenter(thumb).dx, tester.getCenter(toggle).dx + 10);
  });

  testWidgets('拖到中线一侧后停住，滑块中心不随拉伸偏移', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Center(child: IosToggle(value: false, onChanged: (_) {})),
      ),
    );
    final toggle = find.byType(IosToggle);
    final thumb =
        find.descendant(of: toggle, matching: find.byType(Positioned)).last;
    final gesture = await tester.startGesture(tester.getCenter(toggle));
    await gesture.moveBy(const Offset(22, 0));
    await gesture.moveBy(const Offset(14, 0));
    await tester.pump();
    final before = tester.getCenter(thumb).dx;
    await tester.pump(const Duration(milliseconds: 180));
    expect(tester.getCenter(thumb).dx, closeTo(before, 0.01));
    await gesture.cancel();
    await tester.pumpAndSettle();
  });
}
