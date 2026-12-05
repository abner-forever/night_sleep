import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const _channelName = 'night_sleep/ios_glass';
const _channel = MethodChannel(_channelName);

Future<bool> loadIosGlassSupport() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return false;
  try {
    return await _channel.invokeMethod<bool>('isSupported') ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}

Future<bool?> tryShowIosGlassConfirmation(
    Map<String, Object?> properties) async {
  try {
    return await _channel.invokeMethod<bool>('confirm', properties);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

class IosGlassScope extends InheritedWidget {
  const IosGlassScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  final bool enabled;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<IosGlassScope>()?.enabled ??
      false;

  @override
  bool updateShouldNotify(IosGlassScope oldWidget) =>
      enabled != oldWidget.enabled;
}

/// 为重排后窗口顶部的系统控制按钮预留一行。
double iosWindowControlClearance(BuildContext context) {
  if (!IosGlassScope.of(context)) return 0;

  final display = View.of(context).display;
  final screen = display.size / display.devicePixelRatio;
  final window = MediaQuery.sizeOf(context);
  final isWindowed = window.shortestSide + 1 < screen.shortestSide ||
      window.longestSide + 1 < screen.longestSide;
  return isWindowed ? 44 : 0;
}

enum IosGlassControl { tabs, toggle, back }

/// UIKit 持有交互和动画，Flutter 持有业务状态及当前路由。
class IosGlassView extends StatefulWidget {
  const IosGlassView({
    super.key,
    required this.control,
    required this.properties,
    required this.onAction,
  });

  final IosGlassControl control;
  final Map<String, Object?> properties;
  final ValueChanged<Object?> onAction;

  @override
  State<IosGlassView> createState() => _IosGlassViewState();
}

class _IosGlassViewState extends State<IosGlassView> {
  static const _toggleGestures = {
    Factory<OneSequenceGestureRecognizer>(HorizontalDragGestureRecognizer.new),
  };

  MethodChannel? _viewChannel;

  Map<String, Object?> _configuration(BuildContext context) => {
        ...widget.properties,
        'control': widget.control.name,
        'dark': Theme.of(context).brightness == Brightness.dark,
      };

  void _onCreated(int id) {
    if (!mounted) return;
    _viewChannel = MethodChannel('$_channelName/$id')
      ..setMethodCallHandler((call) async {
        if (mounted && call.method == 'action') {
          widget.onAction(call.arguments);
        }
      });
    _update(_configuration(context));
  }

  void _update(Map<String, Object?> configuration) {
    unawaited(_viewChannel?.invokeMethod<void>('update', configuration));
  }

  Map<String, Object?>? _previous;

  @override
  Widget build(BuildContext context) {
    final configuration = _configuration(context);
    if (!mapEquals(configuration, _previous)) {
      _previous = configuration;
      _update(configuration);
    }
    return UiKitView(
      viewType: _channelName,
      creationParams: configuration,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _onCreated,
      gestureRecognizers:
          widget.control == IosGlassControl.toggle ? _toggleGestures : null,
    );
  }

  @override
  void dispose() {
    _viewChannel?.setMethodCallHandler(null);
    super.dispose();
  }
}
