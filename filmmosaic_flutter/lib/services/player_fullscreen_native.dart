import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PlayerFullscreen {
  PlayerFullscreen(this.onChanged);
  final void Function(bool) onChanged;
  static const _channel = MethodChannel('filmmosaic/player_fullscreen');
  bool _disposed = false;

  Future<void> _setSystemBars(bool enabled) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _channel.invokeMethod<void>('setEnabled', enabled);
    } else {
      await SystemChrome.setEnabledSystemUIMode(
        enabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    }
  }

  Future<void> setEnabled(bool enabled) async {
    await SystemChrome.setPreferredOrientations(enabled
        ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
        : []);
    if (_disposed) return;
    try {
      await _setSystemBars(enabled);
      if (!_disposed) onChanged(enabled);
    } catch (_) {
      await SystemChrome.setPreferredOrientations([]);
      rethrow;
    }
  }

  void dispose() {
    _disposed = true;
    unawaited(SystemChrome.setPreferredOrientations([]));
    unawaited(_setSystemBars(false).catchError((Object _) {}));
  }
}
