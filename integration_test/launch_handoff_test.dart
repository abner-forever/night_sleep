import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_sleep/core/widgets/app_button.dart';
import 'package:night_sleep/features/home/presentation/home_page.dart';
import 'package:night_sleep/features/home/presentation/sleep_calendar_page.dart';
import 'package:night_sleep/features/onboarding/presentation/onboarding_overlay.dart';
import 'package:night_sleep/features/onboarding/presentation/splash_screen.dart';
import 'package:night_sleep/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('冷启动完成后可以通过引导进入真实首页', (tester) async {
    await tester.runAsync(app.main);
    await tester.pump();
    for (var i = 0;
        i < 80 && find.byType(SplashScreen).evaluate().isNotEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
    }
    expect(find.byType(SplashScreen), findsNothing);
    if (find.byType(OnboardingOverlay).evaluate().isNotEmpty) {
      await tester.tap(find.text('跳过'));
    }
    final calendar = find.byWidgetPredicate(
      (widget) => widget is AppIconButton && widget.label == '打开睡眠日历',
    );
    for (var i = 0;
        i < 40 &&
            (calendar.evaluate().isEmpty ||
                find.byType(OnboardingOverlay).evaluate().isNotEmpty);
        i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
    }
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(OnboardingOverlay), findsNothing);
    await tester.tap(calendar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SleepCalendarPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
