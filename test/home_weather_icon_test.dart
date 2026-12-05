import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:night_sleep/features/home/domain/weather_snapshot.dart';
import 'package:night_sleep/features/home/presentation/widgets/home_weather_icon.dart';

void main() {
  Widget weatherIcon(int code, {bool reduceMotion = false}) => MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Theme(
          data: ThemeData.dark(),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: HomeWeatherIcon(
                onImage: true,
                snapshot: WeatherSnapshot(
                  temperature: 24,
                  temperatureMax: 28,
                  temperatureMin: 23,
                  weatherCode: code,
                  weatherText: '天气',
                  weatherEmoji: '🌤️',
                  isDay: false,
                  windspeed: 0,
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets('天气动效遵循减少动态效果设置', (tester) async {
    await tester.pumpWidget(weatherIcon(1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.binding.hasScheduledFrame, isTrue);

    await tester.pumpWidget(weatherIcon(1, reduceMotion: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byType(CustomPaint), findsOneWidget);
  });

  testWidgets('已支持的天气码绘制图标，未知天气使用服务端图标', (tester) async {
    for (final code in [0, 1, 3, 45, 61, 71, 95]) {
      await tester.pumpWidget(weatherIcon(code, reduceMotion: true));
      expect(find.byType(CustomPaint), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(weatherIcon(-1));
    expect(find.text('🌤️'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
