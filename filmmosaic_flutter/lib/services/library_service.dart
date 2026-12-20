import 'package:flutter/foundation.dart';

import 'api_client.dart';

class LibraryService extends ChangeNotifier {
  LibraryService(this.apiClient);

  final ApiClient apiClient;

  final Set<String> _favorites = {};
  final Set<String> _watchlist = {};

  bool _loaded = false;
  bool get loaded => _loaded;

  bool isFavorite(String imdbId) => _favorites.contains(imdbId);
  bool isInWatchlist(String imdbId) => _watchlist.contains(imdbId);

  Future<void> restore() async {
    try {
      final json = await apiClient.getJson('/api/library');

      final favoriteIds = json['favoriteImdbIds'] as List? ?? const [];
      final watchlistIds = json['watchlistImdbIds'] as List? ?? const [];

      _favorites
        ..clear()
        ..addAll(favoriteIds.map((id) => id.toString()));

      _watchlist
        ..clear()
        ..addAll(watchlistIds.map((id) => id.toString()));

      _loaded = true;
      notifyListeners();
    } catch (_) {
      _favorites.clear();
      _watchlist.clear();
      _loaded = false;
      notifyListeners();
    }
  }

  Future<void> clearLocalState() async {
    _favorites.clear();
    _watchlist.clear();
    _loaded = false;
    notifyListeners();
  }

  Future<void> toggleFavorite(String imdbId) async {
    final wasFavorite = _favorites.contains(imdbId);

    if (wasFavorite) {
      _favorites.remove(imdbId);
    } else {
      _favorites.add(imdbId);
    }

    notifyListeners();

    try {
      if (wasFavorite) {
        await apiClient.delete('/api/library/favorites/$imdbId');
      } else {
        await apiClient.postEmpty('/api/library/favorites/$imdbId');
      }
    } catch (_) {
      if (wasFavorite) {
        _favorites.add(imdbId);
      } else {
        _favorites.remove(imdbId);
      }

      notifyListeners();
      rethrow;
    }
  }

  Future<void> toggleWatchlist(String imdbId) async {
    final wasInWatchlist = _watchlist.contains(imdbId);

    if (wasInWatchlist) {
      _watchlist.remove(imdbId);
    } else {
      _watchlist.add(imdbId);
    }

    notifyListeners();

    try {
      if (wasInWatchlist) {
        await apiClient.delete('/api/library/watchlist/$imdbId');
      } else {
        await apiClient.postEmpty('/api/library/watchlist/$imdbId');
      }
    } catch (_) {
      if (wasInWatchlist) {
        _watchlist.add(imdbId);
      } else {
        _watchlist.remove(imdbId);
      }

      notifyListeners();
      rethrow;
    }
  }
}
