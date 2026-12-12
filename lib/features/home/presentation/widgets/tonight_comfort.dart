import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_basics.dart';
import '../../../../core/widgets/app_icons.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/quiet_surface.dart';
import '../../domain/sleep_comfort.dart';
import '../../domain/weather_snapshot.dart';

/// 首页那张「今晚怎么睡」。
///
/// 它是天气的**下游**：没有天气就不出现，不画占位、不写「暂无建议」。理由和
/// 天气卡一致——应用没有的东西就显示为没有，而不是拿一句空话占住一屏。
///
/// 卡片展示预报和行动建议，解释放在弹层里。
/// 「为什么是 26°」属于点进去才看的内容。
class TonightComfortCard extends StatelessWidget {
  const TonightComfortCard({
    super.key,
    required this.weather,
    required this.largeText,
    required this.actionLabel,
    required this.onAction,
  });

  final WeatherSnapshot weather;
  final bool largeText;

  /// 详情底部沿用首页会话入口的文案。
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final advice = _adviceFor(weather);

    return QuietSurface(
      key: const ValueKey('home-comfort'),
      onTap: () => showTonightComfortSheet(
        context,
        weather: weather,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
      semanticLabel: '今晚怎么睡，${advice.headline}，查看建议',
      padding: const EdgeInsets.all(NativeLayout.padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            AppIcons.moon(size: 18, color: tokens.accent),
            const SizedBox(width: 8),
            Expanded(
                child: Text('今晚怎么睡',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary))),
            AppIcons.disclosure(tokens.textMuted),
          ]),
          const SizedBox(height: 10),
          _Forecast(weather: weather),
          Divider(height: 26, thickness: .5, color: tokens.border),
          for (final (index, tip) in advice.tips.indexed) ...[
            if (index > 0) const SizedBox(height: 11),
            _ComfortRow(tip: tip, largeText: largeText),
          ],
        ],
      ),
    );
  }
}

class _Forecast extends StatelessWidget {
  const _Forecast({required this.weather});
  final WeatherSnapshot weather;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      alignment: WrapAlignment.spaceBetween,
      children: [
        for (final metric in [
          '最高 ${weather.temperatureMax.round()}°',
          '最低 ${weather.temperatureMin.round()}°',
          if (weather.humidity case final humidity?) '湿度 ${humidity.round()}%',
        ])
          Text(metric,
              style: TextStyle(
                  fontSize: 13,
                  color: tokens.textSecondary,
                  fontFeatures: AppTheme.tabular,
                  fontWeight: FontWeight.w500)),
      ],
    );
  }
}

/// 首页卡片里的一行：话题 + 短结论。
class _ComfortRow extends StatelessWidget {
  const _ComfortRow({required this.tip, required this.largeText});

  final ComfortTip tip;
  final bool largeText;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final label = Text(_label(tip.topic),
        style: TextStyle(fontSize: 14, color: tokens.textSecondary));
    final action = Text(tip.action,
        textAlign: largeText ? TextAlign.start : TextAlign.end,
        style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: tokens.textPrimary));
    return Row(
      crossAxisAlignment:
          largeText ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        _iconFor(tip.topic, size: 17, color: tokens.accent),
        const SizedBox(width: 10),
        Expanded(
            child: largeText
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [label, const SizedBox(height: 3), action])
                : Row(children: [
                    label,
                    const SizedBox(width: 12),
                    Expanded(child: action)
                  ])),
      ],
    );
  }
}

/// 展开后的建议。每条都带「依据 + 做法」，末尾如实说明这是城市级预报。
class TonightComfortSheet extends StatelessWidget {
  const TonightComfortSheet({
    super.key,
    required this.weather,
    required this.actionLabel,
    required this.onAction,
  });

  final WeatherSnapshot weather;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final advice = _adviceFor(weather);

    return AppSheet(
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
                child: Text('今晚怎么睡',
                    style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary))),
            AppButton(label: '关闭', onTap: () => Navigator.of(context).pop()),
          ]),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: tokens.accentSoft,
                borderRadius: BorderRadius.circular(AppRadii.panel)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                      [
                        if (weather.city case final city?) city,
                        weather.weatherText,
                        '当前 ${advice.nowTemperature}°',
                      ].join(' · '),
                      style:
                          TextStyle(fontSize: 13, color: tokens.textSecondary)),
                  const SizedBox(height: 8),
                  Text(advice.headline,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                          color: tokens.textPrimary)),
                  const SizedBox(height: 12),
                  _Forecast(weather: weather),
                ]),
          ),
          const SizedBox(height: 20),
          for (final (index, tip) in advice.tips.indexed) ...[
            if (index > 0) ...[
              const SizedBox(height: 12),
              Divider(
                  height: 1, thickness: .5, indent: 44, color: tokens.border),
              const SizedBox(height: 12),
            ],
            _TipBlock(tip: tip),
          ],
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: AppIcons.sun(size: 14, color: tokens.caution),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  SleepComfortAdvice.target,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            advice.humidityKnown
                ? '建议基于室外天气，请按卧室体感调整。'
                : '缺少湿度数据，仅按温度建议，请按体感调整。',
            style: TextStyle(
                fontSize: 12, height: 1.5, color: tokens.textSecondary),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              key: const ValueKey('comfort-start-sleep'),
              label: actionLabel,
              onTap: () {
                Navigator.of(context).pop();
                onAction();
              },
              variant: AppButtonVariant.filled,
              minHeight: NativeLayout.button,
              leading: AppIcons.bed(size: 18, color: brandActionInk),
            ),
          ),
        ],
      ),
    );
  }
}

/// 详情里的一条：分类、做法和依据依次阅读。
class _TipBlock extends StatelessWidget {
  const _TipBlock({required this.tip});

  final ComfortTip tip;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tokens.accentSoft,
            ),
            alignment: Alignment.center,
            child: _iconFor(tip.topic, size: 17, color: tokens.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _label(tip.topic),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tip.action,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip.reason,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 打开「今晚怎么睡」详情。
Future<void> showTonightComfortSheet(
  BuildContext context, {
  required WeatherSnapshot weather,
  required String actionLabel,
  required VoidCallback onAction,
}) {
  return showAppSheet<void>(
    context: context,
    builder: (context) => TonightComfortSheet(
      weather: weather,
      actionLabel: actionLabel,
      onAction: onAction,
    ),
  );
}

SleepComfortAdvice _adviceFor(WeatherSnapshot weather) => buildSleepComfort(
      temperature: weather.temperature,
      temperatureMin: weather.temperatureMin,
      windSpeed: weather.windspeed,
      weatherCode: weather.weatherCode,
      humidity: weather.humidity,
      precipitation: weather.precipitation,
    );

String _label(ComfortTopic topic) => switch (topic) {
      ComfortTopic.bedding => '被子',
      ComfortTopic.airConditioner => '空调',
      ComfortTopic.air => '空气',
    };

/// 三个话题复用 `AppIcons` 已有的图形：被子用床、空调用风扇、湿度用那滴水。
/// 不新增 SVG——图标生成物只通过 `tool/generate_app_icons.dart` 更新。
Widget _iconFor(
  ComfortTopic topic, {
  required double size,
  required Color color,
}) =>
    switch (topic) {
      ComfortTopic.bedding =>
        AppIcons.bed(size: size, color: color, strokeWidth: 1.7),
      ComfortTopic.airConditioner =>
        AppIcons.fan(size: size, color: color, strokeWidth: 1.7),
      ComfortTopic.air =>
        AppIcons.stream(size: size, color: color, strokeWidth: 1.7),
    };
