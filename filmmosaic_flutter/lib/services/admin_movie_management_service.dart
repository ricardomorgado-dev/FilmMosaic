import '../models/movie_models.dart';
import 'api_client.dart';

class AdminMovieManagementService {
  AdminMovieManagementService(this.apiClient);

  final ApiClient apiClient;

  Future<Movie> updateMovie({
    required int id,
    required Map<String, dynamic> body,
  }) async {
    final json = await apiClient.putJson('/api/admin/movies/$id', body);

    return Movie.fromJson(Map<String, dynamic>.from(json));
  }
}
