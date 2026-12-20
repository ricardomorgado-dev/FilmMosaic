import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmmosaic_flutter/services/player_fullscreen_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];
  const channel = MethodChannel('filmmosaic/player_fullscreen');

  setUp(() {
    calls.clear();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    for (final item in [SystemChannels.platform, channel]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(item, (call) async { calls.add(call); return null; });
    }
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    for (final item in [SystemChannels.platform, channel]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(item, null);
    }
  });

  test('Android fullscreen rotates, uses native bars, and restores on exit', () async {
    final states = <bool>[];
    final fullscreen = PlayerFullscreen(states.add);
    await fullscreen.setEnabled(true);
    expect(calls[0].method, 'SystemChrome.setPreferredOrientations');
    expect(calls[0].arguments, ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight']);
    expect(calls[1].method, 'setEnabled');
    expect(calls[1].arguments, true);
    await fullscreen.setEnabled(false);
    expect(calls[2].arguments, isEmpty);
    expect(calls[3].arguments, false);
    expect(states, [true, false]);
    fullscreen.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(calls.last.arguments, false);
  });
}
