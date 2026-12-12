import 'package:flutter_test/flutter_test.dart';
import 'package:night_sleep/core/config/app_config.dart';

void main() {
  group('天气接口环境', () {
    test('未传入环境配置时天气接口地址为空', () {
      expect(AppConfig.weatherApiBaseUrl, '');
    });

    test('本地探测候选先本机、后模拟器映射', () {
      // 顺序即优先级：回环先答应就不必等 10.0.2.2 那个 800ms 超时。
      expect(AppConfig.debugLocalWeatherApiBaseUrls, [
        'http://localhost:8080/api',
        'http://10.0.2.2:8080/api',
      ]);
    });
  });
}
