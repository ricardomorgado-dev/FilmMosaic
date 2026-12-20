import '../models/movie_models.dart';

int? rottenTomatoesScore(String? value) {
  if (value == null || value.isEmpty || value == 'N/A') {
    return null;
  }

  final match = RegExp(r'\d+').firstMatch(value);
  if (match == null) {
    return null;
  }

  return int.tryParse(match.group(0)!);
}

int? yearAsInt(String? value) {
  if (value == null || value.isEmpty) {
    return null;
  }

  final match = RegExp(r'\d{4}').firstMatch(value);
  if (match == null) {
    return null;
  }

  return int.tryParse(match.group(0)!);
}

String decadeLabel(Movie movie) {
  final year = yearAsInt(movie.year);
  if (year == null) {
    return 'Unknown';
  }

  final decade = (year ~/ 10) * 10;
  return '${decade}s';
}

List<String> allGenres(List<Movie> movies) {
  final genres = <String>{};

  for (final movie in movies) {
    for (final genre in movie.genres) {
      if (genre.trim().isNotEmpty) {
        genres.add(genre.trim());
      }
    }
  }

  final sorted = genres.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  return sorted;
}

List<String> allRatings(List<Movie> movies) {
  final ratings = <String>{};

  for (final movie in movies) {
    final rated = movie.rated;
    if (rated != null && rated.trim().isNotEmpty && rated != 'N/A') {
      ratings.add(rated.trim());
    }
  }

  final sorted = ratings.toList()..sort();
  return sorted;
}

List<String> allDecades(List<Movie> movies) {
  final decades = <String>{};

  for (final movie in movies) {
    final label = decadeLabel(movie);
    if (label != 'Unknown') {
      decades.add(label);
    }
  }

  final sorted = decades.toList()
    ..sort((a, b) => b.compareTo(a));

  return sorted;
}

bool movieMatchesQuery(Movie movie, String query) {
  final q = query.trim().toLowerCase();

  if (q.isEmpty) {
    return true;
  }

  final haystack = [
    movie.title,
    movie.year,
    movie.director,
    movie.writer,
    movie.actors,
    movie.plot,
    movie.rated,
    movie.runtime,
    movie.rottenTomatoesRating,
    ...movie.genres,
  ].whereType<String>().join(' ').toLowerCase();

  return haystack.contains(q);
}

List<Movie> filterMovies({
  required List<Movie> movies,
  required String query,
  String genre = 'All',
  String rating = 'All',
  String decade = 'All',
  String sort = 'Recently added',
}) {
  final filtered = movies.where((movie) {
    if (!movieMatchesQuery(movie, query)) {
      return false;
    }

    if (genre != 'All' && !movie.genres.any((g) => g.toLowerCase() == genre.toLowerCase())) {
      return false;
    }

    if (rating != 'All' && movie.rated != rating) {
      return false;
    }

    if (decade != 'All' && decadeLabel(movie) != decade) {
      return false;
    }

    return true;
  }).toList();

  switch (sort) {
    case 'Title A-Z':
      filtered.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      break;
    case 'Newest year':
      filtered.sort((a, b) => (yearAsInt(b.year) ?? 0).compareTo(yearAsInt(a.year) ?? 0));
      break;
    case 'Oldest year':
      filtered.sort((a, b) => (yearAsInt(a.year) ?? 9999).compareTo(yearAsInt(b.year) ?? 9999));
      break;
    case 'Best Rotten Tomatoes':
      filtered.sort((a, b) => (rottenTomatoesScore(b.rottenTomatoesRating) ?? -1)
          .compareTo(rottenTomatoesScore(a.rottenTomatoesRating) ?? -1));
      break;
    case 'Recently added':
    default:
      break;
  }

  return filtered;
}

List<Movie> topRottenTomatoes(List<Movie> movies, {int minScore = 70}) {
  final result = movies
      .where((movie) => (rottenTomatoesScore(movie.rottenTomatoesRating) ?? -1) >= minScore)
      .toList();

  result.sort((a, b) => (rottenTomatoesScore(b.rottenTomatoesRating) ?? -1)
      .compareTo(rottenTomatoesScore(a.rottenTomatoesRating) ?? -1));

  return result;
}

List<Movie> moviesForGenre(List<Movie> movies, String genre) {
  return movies
      .where((movie) => movie.genres.any((g) => g.toLowerCase() == genre.toLowerCase()))
      .toList();
}
