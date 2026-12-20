import '../models/movie_models.dart';
import 'api_client.dart';

class StartViewingResult {
  const StartViewingResult({
    required this.historyId,
    required this.movieId,
    required this.imdbId,
    required this.viewCount,
    required this.resumePositionSeconds,
  });

  final int historyId;
  final int movieId;
  final String imdbId;
  final int viewCount;
  final int resumePositionSeconds;

  factory StartViewingResult.fromJson(Map<String, dynamic> json) {
    return StartViewingResult(
      historyId: int.tryParse('${json['historyId'] ?? 0}') ?? 0,
      movieId: int.tryParse('${json['movieId'] ?? 0}') ?? 0,
      imdbId: '${json['imdbId'] ?? ''}',
      viewCount: int.tryParse('${json['viewCount'] ?? 0}') ?? 0,
      resumePositionSeconds:
          int.tryParse('${json['resumePositionSeconds'] ?? 0}') ?? 0,
    );
  }
}

class ViewingHistoryItemModel {
  const ViewingHistoryItemModel({
    required this.historyId,
    required this.movie,
    required this.positionSeconds,
    required this.durationSeconds,
    required this.completed,
    required this.lastWatchedAtUtc,
  });

  final int historyId;
  final Movie movie;
  final int positionSeconds;
  final int? durationSeconds;
  final bool completed;
  final DateTime lastWatchedAtUtc;

  factory ViewingHistoryItemModel.fromJson(Map<String, dynamic> json) {
    return ViewingHistoryItemModel(
      historyId: int.tryParse('${json['historyId'] ?? 0}') ?? 0,
      movie: Movie(
        id: int.tryParse('${json['movieId'] ?? 0}') ?? 0,
        imdbId: '${json['imdbId'] ?? ''}',
        title: '${json['title'] ?? ''}',
        year: json['year']?.toString(),
        posterUrl: json['posterUrl']?.toString(),
      ),
      positionSeconds: int.tryParse('${json['positionSeconds'] ?? 0}') ?? 0,
      durationSeconds: json['durationSeconds'] == null
          ? null
          : int.tryParse('${json['durationSeconds']}'),
      completed: json['completed'] == true,
      lastWatchedAtUtc: DateTime.tryParse(
            '${json['lastWatchedAtUtc'] ?? ''}',
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

class VideoStreamSource {
  const VideoStreamSource({
    required this.quality,
    required this.relativeUrl,
  });

  final String quality;
  final String relativeUrl;

  factory VideoStreamSource.fromJson(Map<String, dynamic> json) {
    return VideoStreamSource(
      quality: '${json['quality'] ?? 'Original'}',
      relativeUrl: '${json['relativeUrl'] ?? ''}',
    );
  }

  int get pixels {
    final match =
        RegExp(r'(\d+)p', caseSensitive: false).firstMatch(quality);

    return match == null ? 0 : int.tryParse(match.group(1)!) ?? 0;
  }
}

class ViewingService {
  ViewingService(this.apiClient);

  final ApiClient apiClient;

  Future<StartViewingResult> startViewing(String imdbId) async {
    final json = await apiClient.postEmpty('/api/viewing/$imdbId/start');

    return StartViewingResult.fromJson(Map<String, dynamic>.from(json));
  }

  Future<List<VideoStreamSource>> getAvailableSources(String imdbId) async {
    final json = await apiClient.getJson('/api/viewing/$imdbId/sources') as List;

    return json
        .map(
          (item) => VideoStreamSource.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .where((source) => source.relativeUrl.isNotEmpty)
        .toList();
  }

  Future<void> updateProgress({
    required int historyId,
    required int positionSeconds,
    int? durationSeconds,
    bool completed = false,
  }) async {
    await apiClient.patchJson('/api/viewing/$historyId/progress', {
      'positionSeconds': positionSeconds,
      'durationSeconds': durationSeconds,
      'completed': completed,
    });
  }

  Future<List<ViewingHistoryItemModel>> getHistory() async {
    final json = await apiClient.getJson('/api/viewing/history') as List;

    return json
        .map(
          (item) => ViewingHistoryItemModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<void> deleteHistoryItem(int historyId) async {
    await apiClient.delete('/api/viewing/history/$historyId');
  }
}
