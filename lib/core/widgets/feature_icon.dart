import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'app_icons.dart';

/// 功能入口使用同系列双色 SVG，颜色随页面主题切换。
enum FeatureIcon {
  appearance('palette'),
  sleep(),
  compass('compass'),
  wearable('watch'),
  insights('brain'),
  backup('database'),
  logs('list-dashes'),
  weather('sun-horizon'),
  sounds('headphones'),
  alarm('alarm'),
  recording('microphone'),
  statistics('chart-bar'),
  snore('waveform'),
  talk('chat-circle-dots'),
  manualRecord('pencil-line'),
  importedRecord('file-arrow-down'),
  qualityVeryPoor('smiley-angry'),
  qualityPoor('smiley-sad'),
  qualityFair('smiley-meh'),
  qualityGood('smiley'),
  qualityExcellent('smiley-wink');

  const FeatureIcon([this._assetName]);
  final String? _assetName;

  Widget build({required Color color, double size = 22}) {
    final assetName = _assetName;
    if (assetName == null) return AppIcons.moon(size: size, color: color);

    return SvgPicture.asset(
      'assets/icons/phosphor/$assetName-duotone.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
  }
}
