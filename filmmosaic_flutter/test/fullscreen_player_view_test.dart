import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmmosaic_flutter/widgets/fullscreen_player_view.dart';

void main() {
  testWidgets('Video fills the viewport while controls overlay and auto-hide', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget player(bool playing) => MaterialApp(home: Scaffold(
      body: FullscreenPlayerView(
        video: const ColoredBox(color: Colors.blue),
        aspectRatio: 16 / 9,
        isPlaying: playing,
        controls: const SizedBox(height: 120, child: Text('Playback controls')),
      ),
    ));
    await tester.pumpWidget(player(true));
    final video = find.byKey(const ValueKey('fullscreen-video'));
    expect(tester.getRect(video), const Rect.fromLTWH(0, 0, 800, 360));
    expect(tester.widget<FittedBox>(video).fit, BoxFit.cover);
    expect(find.text('Playback controls'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Playback controls'), findsNothing);
    expect(tester.getSize(video), const Size(800, 360));
    await tester.tapAt(const Offset(400, 100));
    await tester.pump();
    expect(find.text('Playback controls'), findsOneWidget);
    await tester.tap(find.byTooltip('Fit entire video'));
    await tester.pump();
    expect(tester.widget<FittedBox>(video).fit, BoxFit.contain);
    await tester.pumpWidget(player(false));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Playback controls'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
