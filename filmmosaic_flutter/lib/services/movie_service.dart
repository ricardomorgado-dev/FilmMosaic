import '../models/movie_models.dart';
import 'api_client.dart';

class MovieService {
  MovieService(this.apiClient);
  final ApiClient apiClient;

  Future<List<Movie>> getCatalog() async {
    final json = await apiClient.getJson('/api/movies/catalog') as List;
    return json.map((item) => Movie.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  Future<OmdbSearchResult> search(String query, {int page = 1}) async {
    final json = await apiClient.getJson('/api/movies/search', query: {'q': query, 'page': page});
    return OmdbSearchResult.fromJson(Map<String, dynamic>.from(json));
  }

  Future<OmdbTitle> details(String imdbId) async {
    final json = await apiClient.getJson('/api/movies/$imdbId');
    return OmdbTitle.fromJson(Map<String, dynamic>.from(json));
  }

  Future<Movie?> addToCatalog(String imdbId) async {
    final json = await apiClient.postEmpty('/api/movies/catalog/$imdbId');
    if (json == null) return null;
    return Movie.fromJson(Map<String, dynamic>.from(json));
  }

  Future<void> deleteFromCatalog(int id) async => apiClient.delete('/api/movies/catalog/$id');
}
