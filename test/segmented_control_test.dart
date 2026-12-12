import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/widgets/ios_controls.dart';

/// Regression tests for the segmented control's sliding capsule.
///
/// The bug this guards against: the capsule was positioned from the *parent's*
/// max width divided by the segment count, while the segments themselves were
/// content-sized. On Statistics the control hugs its content, so the capsule
/// landed at a width and offset no segment occupied. The capsule must now be
/// derived from the same segment width the labels are laid out with.
void main() {
  const segments = [
    SegmentOption(value: 7, label: '7天'),
    SegmentOption(value: 14, label: '14天'),
    SegmentOption(value: 30, label: '30天'),
  ];

  Future<void> pump(
    WidgetTester tester, {
    required bool expand,
    int selected = 7,
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              child: Align(
                alignment: Alignment.centerLeft,
                child: SegmentedControl<int>(
                  segments: segments,
                  selected: selected,
                  expand: expand,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  Rect capsuleRect(WidgetTester tester) =>
      tester.getRect(find.byKey(const ValueKey('segmented-selection')));

  testWidgets('内容自适应时刻意窄于父容器，但胶囊与分段同宽', (tester) async {
    await pump(tester, expand: false);

    expect(capsuleRect(tester).height, greaterThanOrEqualTo(44));
    final controlWidth =
        tester.getSize(find.byType(SegmentedControl<int>)).width;
    expect(
      controlWidth,
      lessThan(400),
      reason: '未展开时段段控件应包裹内容，而不是占满父容器',
    );

    final widthPerSegment = (controlWidth - 4) / segments.length;
    expect(capsuleRect(tester).width, closeTo(widthPerSegment, 0.5));
  });

  testWidgets('选中项靠后时胶囊位移与段宽成整数倍', (tester) async {
    await pump(tester, expand: false, selected: 30);

    expect(capsuleRect(tester).height, greaterThanOrEqualTo(44));
    final controlWidth =
        tester.getSize(find.byType(SegmentedControl<int>)).width;
    final widthPerSegment = (controlWidth - 4) / segments.length;
    final capsule = capsuleRect(tester);
    final controlLeft = tester.getRect(find.byType(SegmentedControl<int>)).left;

    expect(capsule.width, closeTo(widthPerSegment, 0.5));
    expect(
      capsule.left - controlLeft - 2,
      closeTo(2 * widthPerSegment, 0.5),
      reason: '第三个分段应位移两个段宽',
    );
  });

  testWidgets('展开时占满父容器且每段等宽', (tester) async {
    await pump(tester, expand: true);

    expect(capsuleRect(tester).height, greaterThanOrEqualTo(44));
    final controlWidth =
        tester.getSize(find.byType(SegmentedControl<int>)).width;
    expect(controlWidth, closeTo(400, 0.5));

    final widthPerSegment = (controlWidth - 4) / segments.length;
    expect(capsuleRect(tester).width, closeTo(widthPerSegment, 0.5));
  });

  testWidgets('每个分段都渲染出来', (tester) async {
    await pump(tester, expand: false);
    for (final segment in segments) {
      expect(find.text(segment.label), findsOneWidget);
    }
  });

  testWidgets('选中片运动中拉宽，快速反向切换后仍落在最后一段', (tester) async {
    await pump(tester, expand: true);
    final start = capsuleRect(tester);
    await pump(tester, expand: true, selected: 30, settle: false);
    await tester.pump(const Duration(milliseconds: 45));
    final moving = capsuleRect(tester);
    expect(moving.center.dx, greaterThan(start.center.dx));
    expect(moving.width, greaterThan(start.width));
    await pump(tester, expand: true, settle: false);
    await tester.pumpAndSettle();
    expect(capsuleRect(tester), start);
  });
  testWidgets('首尾切换时选中片始终在轨道内', (tester) async {
    await pump(tester, expand: true);
    final track = tester.getRect(find.byType(SegmentedControl<int>)).deflate(2);
    for (final index in [30, 7]) {
      await pump(tester, expand: true, selected: index, settle: false);
      for (var frame = 0; frame < 45; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final rect = capsuleRect(tester);
        expect(rect.left, greaterThanOrEqualTo(track.left - 0.01));
        expect(rect.right, lessThanOrEqualTo(track.right + 0.01));
      }
    }
  });
}
