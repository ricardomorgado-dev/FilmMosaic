import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmmosaic_flutter/models/movie_models.dart';
import 'package:filmmosaic_flutter/screens/admin_dashboard_screen.dart';
import 'package:filmmosaic_flutter/services/api_client.dart';
import 'package:filmmosaic_flutter/services/auth_service.dart';
import 'package:filmmosaic_flutter/services/movie_service.dart';

class _Movies extends MovieService {
  _Movies() : super(ApiClient());
  @override
  Future<List<Movie>> getCatalog() async => [];
  @override
  Future<OmdbSearchResult> search(String query, {int page = 1}) async =>
      const OmdbSearchResult(results: [
        OmdbBrief(imdbId: 'tt0133093', title: 'The Matrix', year: '1999'),
      ]);
}

void main() {
  for (final size in [const Size(360, 640), const Size(320, 640), const Size(740, 360)]) {
  testWidgets('OMDb fits $size with keyboard and results', (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(MaterialApp(home: AdminDashboardScreen(
      authService: AuthService(ApiClient()), movieService: _Movies(),
    )));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('OMDb'));
    await tester.tap(find.text('OMDb'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), 'Matrix');
    tester.view.viewInsets = FakeViewPadding(bottom: size.height > 400 ? 300 : 150);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('The Matrix'), 150,
      scrollable: find.byType(Scrollable).last);
    expect(find.text('The Matrix'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  }
}
