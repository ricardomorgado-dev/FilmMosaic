class MovieVideoSourceModel {
  const MovieVideoSourceModel({
    required this.quality,
    required this.videoUrl,
  });

  final String quality;
  final String videoUrl;

  factory MovieVideoSourceModel.fromJson(Map<String, dynamic> json) {
    return MovieVideoSourceModel(
      quality: '${json['quality'] ?? json['Quality'] ?? '720p'}',
      videoUrl: '${json['videoUrl'] ?? json['VideoUrl'] ?? ''}',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quality': quality,
      'videoUrl': videoUrl,
    };
  }
}

class Movie {
  const Movie({
    required this.id,
    required this.imdbId,
    required this.title,
    this.year,
    this.rated,
    this.runtime,
    this.director,
    this.writer,
    this.actors,
    this.plot,
    this.language,
    this.country,
    this.awards,
    this.posterUrl,
    this.rottenTomatoesRating,
    this.genres = const [],
    this.viewCount = 0,
    this.minimumSubscriptionTier = 'Free',
    this.videoSources = const [],
  });

  final int id;
  final String imdbId;
  final String title;
  final String? year;
  final String? rated;
  final String? runtime;
  final String? director;
  final String? writer;
  final String? actors;
  final String? plot;
  final String? language;
  final String? country;
  final String? awards;
  final String? posterUrl;
  final String? rottenTomatoesRating;
  final List<String> genres;
  final int viewCount;
  final String minimumSubscriptionTier;
  final List<MovieVideoSourceModel> videoSources;

  factory Movie.fromJson(Map<String, dynamic> json) {
    final rawGenres = json['genres'] ?? json['Genres'] ?? [];
    final rawVideoSources = json['videoSources'] ?? json['VideoSources'] ?? [];

    return Movie(
      id: int.tryParse('${json['id'] ?? json['Id'] ?? 0}') ?? 0,
      imdbId: '${json['imdbId'] ?? json['imdbID'] ?? json['ImdbId'] ?? ''}',
      title: '${json['title'] ?? json['Title'] ?? ''}',
      year: (json['year'] ?? json['Year'])?.toString(),
      rated: (json['rated'] ?? json['Rated'])?.toString(),
      runtime: (json['runtime'] ?? json['Runtime'])?.toString(),
      director: (json['director'] ?? json['Director'])?.toString(),
      writer: (json['writer'] ?? json['Writer'])?.toString(),
      actors: (json['actors'] ?? json['Actors'])?.toString(),
      plot: (json['plot'] ?? json['Plot'])?.toString(),
      language: (json['language'] ?? json['Language'])?.toString(),
      country: (json['country'] ?? json['Country'])?.toString(),
      awards: (json['awards'] ?? json['Awards'])?.toString(),
      posterUrl: (json['posterUrl'] ?? json['PosterUrl'] ?? json['poster'] ?? json['Poster'])?.toString(),
      rottenTomatoesRating: (json['rottenTomatoesRating'] ?? json['RottenTomatoesRating'])?.toString(),
      genres: rawGenres is List ? rawGenres.map((genre) => genre.toString()).toList() : const [],
      viewCount: int.tryParse('${json['viewCount'] ?? json['ViewCount'] ?? 0}') ?? 0,
      minimumSubscriptionTier: '${json['minimumSubscriptionTier'] ?? json['MinimumSubscriptionTier'] ?? 'Free'}',
      videoSources: rawVideoSources is List
          ? rawVideoSources
              .whereType<Map>()
              .map((item) => MovieVideoSourceModel.fromJson(Map<String, dynamic>.from(item)))
              .where((item) => item.videoUrl.isNotEmpty)
              .toList()
          : const [],
    );
  }
}

class OmdbBrief {
  const OmdbBrief({
    required this.imdbId,
    required this.title,
    required this.year,
    this.poster,
    this.type,
  });

  final String imdbId;
  final String title;
  final String year;
  final String? poster;
  final String? type;

  factory OmdbBrief.fromJson(Map<String, dynamic> json) {
    return OmdbBrief(
      imdbId: '${json['imdbId'] ?? json['imdbID'] ?? json['ImdbId'] ?? ''}',
      title: '${json['title'] ?? json['Title'] ?? ''}',
      year: '${json['year'] ?? json['Year'] ?? ''}',
      poster: (json['poster'] ?? json['Poster'])?.toString(),
      type: (json['type'] ?? json['Type'])?.toString(),
    );
  }
}

class OmdbSearchResult {
  const OmdbSearchResult({
    required this.results,
    this.totalResults,
    this.response,
    this.error,
  });

  final List<OmdbBrief> results;
  final String? totalResults;
  final String? response;
  final String? error;

  factory OmdbSearchResult.fromJson(Map<String, dynamic> json) {
    final rawResults = (json['search'] ?? json['Search'] ?? []) as List;

    return OmdbSearchResult(
      results: rawResults
          .map((item) => OmdbBrief.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      totalResults: (json['totalResults'] ?? json['TotalResults'])?.toString(),
      response: (json['response'] ?? json['Response'])?.toString(),
      error: (json['error'] ?? json['Error'])?.toString(),
    );
  }
}

class OmdbTitle {
  const OmdbTitle({
    required this.imdbId,
    required this.title,
    this.year,
    this.rated,
    this.runtime,
    this.genre,
    this.poster,
    this.plot,
    this.director,
    this.writer,
    this.actors,
    this.language,
    this.country,
    this.awards,
    this.rottenTomatoesRating,
  });

  final String imdbId;
  final String title;
  final String? year;
  final String? rated;
  final String? runtime;
  final String? genre;
  final String? poster;
  final String? plot;
  final String? director;
  final String? writer;
  final String? actors;
  final String? language;
  final String? country;
  final String? awards;
  final String? rottenTomatoesRating;

  List<String> get genres {
    final raw = genre;
    if (raw == null || raw.isEmpty || raw == 'N/A') {
      return const [];
    }

    return raw
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
  }

  factory OmdbTitle.fromJson(Map<String, dynamic> json) {
    String? rotten;

    final ratings = json['ratings'] ?? json['Ratings'];

    if (ratings is List) {
      for (final rating in ratings) {
        if (rating is Map) {
          final source = rating['source'] ?? rating['Source'];
          if (source == 'Rotten Tomatoes') {
            rotten = (rating['value'] ?? rating['Value'])?.toString();
            break;
          }
        }
      }
    }

    return OmdbTitle(
      imdbId: '${json['imdbId'] ?? json['imdbID'] ?? json['ImdbId'] ?? ''}',
      title: '${json['title'] ?? json['Title'] ?? ''}',
      year: (json['year'] ?? json['Year'])?.toString(),
      rated: (json['rated'] ?? json['Rated'])?.toString(),
      runtime: (json['runtime'] ?? json['Runtime'])?.toString(),
      genre: (json['genre'] ?? json['Genre'])?.toString(),
      poster: (json['poster'] ?? json['Poster'])?.toString(),
      plot: (json['plot'] ?? json['Plot'])?.toString(),
      director: (json['director'] ?? json['Director'])?.toString(),
      writer: (json['writer'] ?? json['Writer'])?.toString(),
      actors: (json['actors'] ?? json['Actors'])?.toString(),
      language: (json['language'] ?? json['Language'])?.toString(),
      country: (json['country'] ?? json['Country'])?.toString(),
      awards: (json['awards'] ?? json['Awards'])?.toString(),
      rottenTomatoesRating: rotten,
    );
  }
}
