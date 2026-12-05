import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/core/theme/app_theme.dart';
import 'package:night_sleep/core/widgets/quiet_surface.dart';
import 'package:night_sleep/features/home/presentation/sleep_calendar_page.dart';
import 'package:night_sleep/features/sleep/data/sleep_repository.dart';
import 'package:night_sleep/features/sleep/domain/sleep_entry.dart';
import 'package:night_sleep/features/sleep/domain/sleep_quality.dart';

SleepEntry _night({
  required String id,
  required DateTime wake,
  double hours = 8,
  SleepQuality quality = SleepQuality.good,
}) {
  final start = wake.subtract(Duration(minutes: (hours * 60).round()));
  return SleepEntry(
    id: id,
    startAtUtc: start.toUtc(),
    endAtUtc: wake.toUtc(),
    timeZoneId: 'UTC',
    quality: quality,
    createdAtUtc: wake.toUtc(),
    updatedAtUtc: wake.toUtc(),
  );
}

void main() {
  Future<void> pumpCalendar(
    WidgetTester tester,
    List<SleepEntry> entries, {
    double width = 430,
    ThemeData? theme,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sleepEntriesProvider.overrideWith((ref) => entries),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const SleepCalendarPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('按最近记录所在月份显示月度概览', (tester) async {
    await pumpCalendar(tester, [
      _night(id: 'sep-22', wake: DateTime(2026, 9, 22, 7)),
      _night(id: 'sep-21', wake: DateTime(2026, 9, 21, 7), hours: 7),
      _night(id: 'aug-30', wake: DateTime(2026, 8, 30, 7), hours: 6),
    ]);

    expect(find.text('睡眠日历'), findsOneWidget);
    expect(find.text('2026 年 9 月'), findsOneWidget);
    expect(find.textContaining('2'), findsWidgets);
    expect(find.text('平均时长'), findsOneWidget);
    expect(find.text('7.5 h'), findsOneWidget);
    expect(find.text('平均评分'), findsOneWidget);
  });

  testWidgets('点选有记录的日期会显示当晚摘要', (tester) async {
    await pumpCalendar(tester, [
      _night(id: 'sep-22', wake: DateTime(2026, 9, 22, 7)),
      _night(id: 'sep-21', wake: DateTime(2026, 9, 21, 7)),
    ]);

    await tester.tap(find.text('21'));
    await tester.pumpAndSettle();

    expect(find.text('9 月 21 日'), findsOneWidget);
    expect(find.text('查看详情'), findsOneWidget);
    final summary = find.widgetWithText(QuietSurface, '查看详情');
    expect(find.descendant(of: summary, matching: find.text('8.0 h')),
        findsOneWidget);
    expect(find.descendant(of: summary, matching: find.text('23:00–07:00')),
        findsOneWidget);
  });

  testWidgets('窄屏大字和宽屏下的当晚摘要都完整显示数据', (tester) async {
    final night = _night(id: 'sep-22', wake: DateTime(2026, 9, 22, 7));
    for (final (width, theme, textScale) in [
      (320.0, AppTheme.dark(), 2.0),
      (1024.0, AppTheme.light(), 1.0),
    ]) {
      await pumpCalendar(tester, [night],
          width: width, theme: theme, textScale: textScale);
      final summary = find.widgetWithText(QuietSurface, '查看详情');
      final card = tester.getRect(summary);
      const fields = ['8.0 h', '23:00–07:00', '评分'];
      final bounds = [
        for (final label in fields)
          tester.getRect(find.descendant(
            of: summary,
            matching: find.text(label),
          ))
      ];
      for (final field in bounds) {
        expect(field.left, greaterThan(card.left));
        expect(field.right, lessThan(card.right));
        expect(field.bottom, lessThan(card.bottom));
      }
      if (width == 1024) {
        expect(bounds[0].right, lessThan(bounds[1].left));
        expect(bounds[1].right, lessThan(bounds[2].left));
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('有记录的日期在日期格底部居中显示圆点', (tester) async {
    final night = _night(id: 'sep-22', wake: DateTime(2026, 9, 22, 7));
    for (final (width, theme) in [
      (320.0, AppTheme.light()),
      (1024.0, AppTheme.dark()),
    ]) {
      await pumpCalendar(tester, [night], width: width, theme: theme);

      Finder dotIn(Finder day) => find.descendant(
            of: day,
            matching: find.byWidgetPredicate((widget) {
              if (widget is! SizedBox ||
                  widget.width != 7 ||
                  widget.height != 7) {
                return false;
              }
              final child = widget.child;
              return child is DecoratedBox &&
                  child.decoration is BoxDecoration &&
                  (child.decoration as BoxDecoration).shape == BoxShape.circle;
            }),
          );
      final recordedDay = find.bySemanticsLabel('22 日，有睡眠记录');
      final dot = dotIn(recordedDay);
      final date = tester.widget<Text>(find.descendant(
        of: recordedDay,
        matching: find.text('22'),
      ));
      final cell = find.descendant(
        of: recordedDay,
        matching: find.byType(AnimatedContainer),
      );
      expect(dot, findsOneWidget);
      expect(date.style?.inherit, isFalse);
      expect(date.style?.fontFamily, isNull);
      expect(date.style?.fontSize, 15);
      expect(tester.getSize(dot), const Size.square(7));
      expect(tester.getCenter(dot).dx, closeTo(tester.getCenter(cell).dx, 1));
      expect(tester.getRect(dot).bottom,
          closeTo(tester.getRect(cell).bottom - 4, 1));
      expect(dotIn(find.bySemanticsLabel('21 日，无睡眠记录')), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('可以翻到上一个月', (tester) async {
    await pumpCalendar(tester, [
      _night(id: 'aug-30', wake: DateTime(2026, 8, 30, 7)),
      _night(id: 'sep-01', wake: DateTime(2026, 9, 1, 7)),
    ]);

    await tester.tap(find.bySemanticsLabel('上个月'));
    await tester.pumpAndSettle();

    expect(find.text('2026 年 8 月'), findsOneWidget);
  });

  testWidgets('左右滑动日历可以切换月份', (tester) async {
    await pumpCalendar(tester, [
      _night(id: 'aug-30', wake: DateTime(2026, 8, 30, 7)),
      _night(id: 'sep-01', wake: DateTime(2026, 9, 1, 7)),
    ]);
    final calendar = find.byKey(calendarMonthPageViewKey);
    expect(calendar, findsOneWidget);

    await tester.fling(calendar, const Offset(260, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2026 年 8 月'), findsOneWidget);

    await tester.fling(calendar, const Offset(-260, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2026 年 9 月'), findsOneWidget);
  });
}
