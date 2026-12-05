import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/sleep/data/noise_asset.dart';
import '../features/sleep/data/noise_player.dart';

final noisePreviewPlayerProvider = Provider<NoisePlayer>((ref) {
  final player = NoisePlayer();
  ref.onDispose(() => unawaited(player.dispose()));
  return player;
});

final noisePreviewProvider =
    ChangeNotifierProvider<NoisePreviewController>((ref) {
  return NoisePreviewController(ref.watch(noisePreviewPlayerProvider));
});

/// 音效目录和主界面的悬浮播放器共用一次试听。
class NoisePreviewController extends ChangeNotifier {
  NoisePreviewController(this._player);

  static const timerChoices = <int?>[null, 15, 30, 60];

  final NoisePlayer _player;
  NoiseKind? _selection;
  NoiseKind? _loading;
  bool _isPlaying = false;
  bool _disposed = false;
  Future<void>? _command;
  double _volume = 0.5;
  int? _timerMinutes;
  int? _remainingSeconds;
  Timer? _countdown;
  String? _failure;

  NoiseKind? get selection => _selection;
  NoiseKind? get loading => _loading;
  bool get isPlaying => _isPlaying;
  bool get busy => _command != null;
  double get volume => _volume;
  int? get timerMinutes => _timerMinutes;
  String? get failure => _failure;

  String? get remainingLabel {
    final remaining = _remainingSeconds;
    if (remaining == null) return null;
    final seconds = (remaining % 60).toString().padLeft(2, '0');
    return '${remaining ~/ 60}:$seconds';
  }

  Future<void> toggle(NoiseKind kind) {
    if (busy || _disposed) return Future.value();
    _command = _toggle(kind);
    _notify();
    return _command!;
  }

  Future<void> _toggle(NoiseKind kind) async {
    final canResume = kind == _selection && _failure == null;
    _failure = null;
    _countdown?.cancel();
    try {
      if (kind == _selection && _isPlaying) {
        await _player.pause();
        _isPlaying = false;
        _countdown?.cancel();
      } else {
        _loading = kind;
        final startVolume = _volume;
        if (canResume) {
          await _player.resume(volume: startVolume);
        } else {
          await _player.play(kind, volume: startVolume);
          _remainingSeconds =
              _timerMinutes == null ? null : _timerMinutes! * 60;
        }
        _selection = kind;
        _isPlaying = true;
        if (!_disposed) {
          if (startVolume != _volume) unawaited(_player.setVolume(_volume));
          _startCountdown();
        }
      }
    } on NoisePlaybackFailure catch (error) {
      _countdown?.cancel();
      await _player.stop();
      _isPlaying = false;
      _remainingSeconds = null;
      _failure = error.message;
    } finally {
      _loading = null;
      _command = null;
      _notify();
    }
  }

  Future<void> stop() async {
    final pending = _command;
    if (pending != null) await pending;
    if (_disposed || _selection == null) return;
    _countdown?.cancel();
    _selection = null;
    _isPlaying = false;
    _remainingSeconds = null;
    _failure = null;
    _command = _player.stop();
    _notify();
    await _command;
    _command = null;
    _notify();
  }

  void selectTimer(int? minutes) {
    _timerMinutes = minutes;
    _remainingSeconds =
        _selection == null || minutes == null ? null : minutes * 60;
    _startCountdown();
    _notify();
  }

  void changeVolume(double value) {
    _volume = value;
    if (_selection != null && !busy) unawaited(_player.setVolume(value));
    _notify();
  }

  void _startCountdown() {
    _countdown?.cancel();
    final remaining = _remainingSeconds;
    if (remaining == null || !_isPlaying) return;
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = remaining - timer.tick;
      if (left <= 0) {
        timer.cancel();
        unawaited(stop());
      } else {
        _remainingSeconds = left;
        _notify();
      }
    });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _countdown?.cancel();
    super.dispose();
  }
}
