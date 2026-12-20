import 'dart:js_interop';
import 'package:web/web.dart' as web;

class PlayerFullscreen {
  PlayerFullscreen(this.onChanged) {
    _listener = ((web.Event event) {
      onChanged(web.document.fullscreenElement != null);
    }).toJS;
    web.document.addEventListener('fullscreenchange', _listener);
  }

  final void Function(bool) onChanged;
  late final JSFunction _listener;

  Future<void> setEnabled(bool enabled) async {
    if (enabled) {
      await web.document.documentElement!.requestFullscreen().toDart;
    } else if (web.document.fullscreenElement != null) {
      await web.document.exitFullscreen().toDart;
    }
    onChanged(web.document.fullscreenElement != null);
  }

  void dispose() {
    web.document.removeEventListener('fullscreenchange', _listener);
    if (web.document.fullscreenElement != null) {
      web.document.exitFullscreen().toDart.catchError((Object _) => null);
    }
  }
}
