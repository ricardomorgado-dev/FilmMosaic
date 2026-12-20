import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmmosaic_flutter/models/movie_models.dart';
import 'package:filmmosaic_flutter/screens/details_screen.dart';
import 'package:filmmosaic_flutter/services/api_client.dart';
import 'package:filmmosaic_flutter/services/auth_service.dart';
import 'package:filmmosaic_flutter/services/movie_service.dart';

class _CatalogService extends MovieService {
  _CatalogService() : super(ApiClient());

  @override
  Future<List<Movie>> getCatalog() async => const [
    Movie(id: 1, imdbId: 'tt123', title: 'Updated title',
      plot: 'Manually edited plot', genres: ['Drama']),
  ];

  @override
  Future<OmdbTitle> details(String imdbId) =>
      throw StateError('Saved titles must not use OMDb metadata');
}

void main() {
  testWidgets('User details replace a stale card with saved metadata', (tester) async {
    await tester.pumpWidget(MaterialApp(home: DetailsScreen(
      authService: AuthService(ApiClient()),
      movieService: _CatalogService(),
      imdbId: 'tt123',
      catalogMovie: const Movie(id: 1, imdbId: 'tt123', title: 'Old title', plot: 'Old plot'),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Updated title'), findsWidgets);
    expect(find.text('Manually edited plot'), findsOneWidget);
    expect(find.text('Old title'), findsNothing);
    expect(find.text('Old plot'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
