import '../models/movie_models.dart';
import 'api_client.dart';

class Recommendations {
  const Recommendations({
    required this.becauseYouWatched,
    required this.trending,
    required this.continueWatching,
  });

  final List<Movie> becauseYouWatched;
  final List<Movie> trending;
  final List<Movie> continueWatching;

  factory Recommendations.fromJson(Map<String, dynamic> json) {
    List<Movie> parseList(String key) {
      final raw = json[key] as List? ?? const [];

      return raw
          .map((item) => Movie.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    return Recommendations(
      becauseYouWatched: parseList('becauseYouWatched'),
      trending: parseList('trending'),
      continueWatching: parseList('continueWatching'),
    );
  }
}

class RecommendationService {
  RecommendationService(this.apiClient);

  final ApiClient apiClient;

  Future<Recommendations> getRecommendations() async {
    final json = await apiClient.getJson('/api/recommendations');

    return Recommendations.fromJson(Map<String, dynamic>.from(json));
  }
}
