import 'package:flutter/material.dart';

import '../models/movie_models.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/library_service.dart';
import '../services/movie_service.dart';
import '../services/viewing_service.dart';
import '../utils/age_rating.dart';
import '../utils/poster_url.dart';
import 'watch_screen.dart';

class DetailsScreen extends StatefulWidget {
  const DetailsScreen({
    super.key,
    required this.authService,
    required this.movieService,
    required this.imdbId,
    this.libraryService,
    this.viewingService,
    this.catalogMovie,
  });

  final AuthService authService;
  final MovieService movieService;
  final LibraryService? libraryService;
  final ViewingService? viewingService;
  final String imdbId;
  final Movie? catalogMovie;

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  late Future<_DetailsData> _detailsFuture;
  bool _catalogActionLoading = false;

  @override
  void initState() {
    super.initState();
    _detailsFuture = _loadDetails();
  }

  Future<_DetailsData> _loadDetails() async {
    Movie? catalogMovie;
    OmdbTitle? omdbMovie;

    // Resolve saved metadata afresh, including when opened from an older card.
    final catalog = await widget.movieService.getCatalog();
    for (final movie in catalog) {
      if (movie.imdbId == widget.imdbId) {
        catalogMovie = movie;
        break;
      }
    }
    if (catalogMovie == null) {
      omdbMovie = await widget.movieService.details(widget.imdbId);
    }

    final displayMovie = catalogMovie != null
        ? _DisplayMovie.fromCatalog(catalogMovie)
        : _DisplayMovie.fromOmdb(omdbMovie!);

    return _DetailsData(
      displayMovie: displayMovie,
      catalogMovie: catalogMovie,
      omdbMovie: omdbMovie,
    );
  }

  void _reloadDetails() {
    final future = _loadDetails();

    if (!mounted) return;

    setState(() {
      _detailsFuture = future;
    });
  }

  Future<void> _addToCatalog(_DetailsData data) async {
    setState(() {
      _catalogActionLoading = true;
    });

    try {
      await widget.movieService.addToCatalog(data.displayMovie.imdbId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${data.displayMovie.title} added to catalog.')),
        );

        _reloadDetails();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _catalogActionLoading = false;
        });
      }
    }
  }

  Future<void> _removeFromCatalog(Movie catalogMovie) async {
    setState(() {
      _catalogActionLoading = true;
    });

    try {
      await widget.movieService.deleteFromCatalog(catalogMovie.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${catalogMovie.title} removed from catalog.')),
        );

        _reloadDetails();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _catalogActionLoading = false;
        });
      }
    }
  }

  Future<void> _toggleFavorite(String imdbId) async {
    await widget.libraryService?.toggleFavorite(imdbId);

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _toggleWatchlist(String imdbId) async {
    await widget.libraryService?.toggleWatchlist(imdbId);

    if (mounted) {
      setState(() {});
    }
  }

  void _watch(_DisplayMovie display) {
    final movie = display.toMovie();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WatchScreen(
          movie: movie,
          viewingService: widget.viewingService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = widget.libraryService;

    return FutureBuilder<_DetailsData>(
      future: _detailsFuture,
      builder: (context, snapshot) {
        final data = snapshot.data;

        return Scaffold(
          appBar: AppBar(
            title: Text(data?.displayMovie.title ?? 'Movie details'),
          ),
          body: snapshot.connectionState != ConnectionState.done
              ? const Center(child: CircularProgressIndicator())
              : snapshot.hasError
                  ? Center(child: Text('Could not load movie: ${snapshot.error}'))
                  : AnimatedBuilder(
                      animation: library ?? _NoopListenable.instance,
                      builder: (context, _) {
                        final display = data!.displayMovie;
                        final isFavorite =
                            library?.isFavorite(display.imdbId) ?? false;
                        final isInWatchlist =
                            library?.isInWatchlist(display.imdbId) ?? false;

                        return _DetailsContent(
                          movie: display,
                          catalogMovie: data.catalogMovie,
                          isAdmin: widget.authService.isAdmin,
                          catalogActionLoading: _catalogActionLoading,
                          isFavorite: isFavorite,
                          isInWatchlist: isInWatchlist,
                          onAddToCatalog: () => _addToCatalog(data),
                          onRemoveFromCatalog: data.catalogMovie == null
                              ? null
                              : () => _removeFromCatalog(data.catalogMovie!),
                          onWatch: () => _watch(display),
                          onToggleFavorite: library == null
                              ? null
                              : () => _toggleFavorite(display.imdbId),
                          onToggleWatchlist: library == null
                              ? null
                              : () => _toggleWatchlist(display.imdbId),
                        );
                      },
                    ),
        );
      },
    );
  }
}

class _DetailsData {
  const _DetailsData({
    required this.displayMovie,
    required this.catalogMovie,
    required this.omdbMovie,
  });

  final _DisplayMovie displayMovie;
  final Movie? catalogMovie;
  final OmdbTitle? omdbMovie;
}

class _DisplayMovie {
  const _DisplayMovie({
    required this.imdbId,
    required this.title,
    this.year,
    this.rated,
    this.runtime,
    this.genres = const [],
    this.posterUrl,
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
  final List<String> genres;
  final String? posterUrl;
  final String? plot;
  final String? director;
  final String? writer;
  final String? actors;
  final String? language;
  final String? country;
  final String? awards;
  final String? rottenTomatoesRating;

  factory _DisplayMovie.fromCatalog(Movie movie) {
    return _DisplayMovie(
      imdbId: movie.imdbId,
      title: movie.title,
      year: movie.year,
      rated: movie.rated,
      runtime: movie.runtime,
      genres: movie.genres,
      posterUrl: movie.posterUrl,
      plot: movie.plot,
      director: movie.director,
      writer: movie.writer,
      actors: movie.actors,
      language: movie.language,
      country: movie.country,
      awards: movie.awards,
      rottenTomatoesRating: movie.rottenTomatoesRating,
    );
  }

  factory _DisplayMovie.fromOmdb(OmdbTitle movie) {
    return _DisplayMovie(
      imdbId: movie.imdbId,
      title: movie.title,
      year: movie.year,
      rated: movie.rated,
      runtime: movie.runtime,
      genres: movie.genres,
      posterUrl: movie.poster,
      plot: movie.plot,
      director: movie.director,
      writer: movie.writer,
      actors: movie.actors,
      language: movie.language,
      country: movie.country,
      awards: movie.awards,
      rottenTomatoesRating: movie.rottenTomatoesRating,
    );
  }

  Movie toMovie() {
    return Movie(
      id: 0,
      imdbId: imdbId,
      title: title,
      year: year,
      rated: rated,
      runtime: runtime,
      director: director,
      writer: writer,
      actors: actors,
      plot: plot,
      language: language,
      country: country,
      awards: awards,
      posterUrl: posterUrl,
      rottenTomatoesRating: rottenTomatoesRating,
      genres: genres,
    );
  }
}

class _NoopListenable extends ChangeNotifier {
  static final _NoopListenable instance = _NoopListenable._();

  _NoopListenable._();
}

class _DetailsContent extends StatelessWidget {
  const _DetailsContent({
    required this.movie,
    required this.catalogMovie,
    required this.isAdmin,
    required this.catalogActionLoading,
    required this.isFavorite,
    required this.isInWatchlist,
    required this.onAddToCatalog,
    required this.onRemoveFromCatalog,
    required this.onWatch,
    required this.onToggleFavorite,
    required this.onToggleWatchlist,
  });

  final _DisplayMovie movie;
  final Movie? catalogMovie;
  final bool isAdmin;
  final bool catalogActionLoading;
  final bool isFavorite;
  final bool isInWatchlist;
  final VoidCallback onAddToCatalog;
  final VoidCallback? onRemoveFromCatalog;
  final VoidCallback onWatch;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onToggleWatchlist;

  bool get _isInCatalog => catalogMovie != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final poster = resolvePosterUrl(movie.posterUrl);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 34),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF12121A),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withOpacity(0.07)),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 36,
                  offset: Offset(0, 18),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > 760;

                final posterWidget = AspectRatio(
                  aspectRatio: 0.68,
                  child: poster == null
                      ? const _PosterPlaceholder()
                      : Image.network(
                          poster,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const _PosterPlaceholder(),
                        ),
                );

                final content = Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(movie.title, style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (movie.year != null) _MetaChip(movie.year!),
                          if (movie.runtime != null) _MetaChip(movie.runtime!),
                          if (movie.rated != null &&
                              movie.rated!.isNotEmpty &&
                              movie.rated != 'N/A')
                            _AgeRatingChip(movie.rated!),
                          if (movie.rottenTomatoesRating != null)
                            _MetaChip('RT ${movie.rottenTomatoesRating}'),
                          ...movie.genres.map(_MetaChip.new),
                          if (isAdmin && _isInCatalog) const _StatusChip('In catalog'),
                          if (isAdmin && !_isInCatalog) const _StatusChip('Not in catalog'),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        movie.plot ?? 'No plot available.',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: Colors.white.withOpacity(0.82),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _InfoLine(label: 'Director', value: movie.director),
                      _InfoLine(label: 'Writer', value: movie.writer),
                      _InfoLine(label: 'Actors', value: movie.actors),
                      _InfoLine(label: 'Language', value: movie.language),
                      _InfoLine(label: 'Country', value: movie.country),
                      _InfoLine(label: 'Awards', value: movie.awards),
                      const SizedBox(height: 28),
                      if (isAdmin)
                        _AdminActions(
                          isInCatalog: _isInCatalog,
                          loading: catalogActionLoading,
                          onAdd: onAddToCatalog,
                          onRemove: onRemoveFromCatalog,
                        )
                      else
                        _UserActions(
                          isFavorite: isFavorite,
                          isInWatchlist: isInWatchlist,
                          onWatch: onWatch,
                          onToggleFavorite: onToggleFavorite,
                          onToggleWatchlist: onToggleWatchlist,
                        ),
                    ],
                  ),
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 340, child: posterWidget),
                      Expanded(child: content),
                    ],
                  );
                }

                return Column(
                  children: [
                    SizedBox(width: double.infinity, child: posterWidget),
                    content,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminActions extends StatelessWidget {
  const _AdminActions({
    required this.isInCatalog,
    required this.loading,
    required this.onAdd,
    required this.onRemove,
  });

  final bool isInCatalog;
  final bool loading;
  final VoidCallback onAdd;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    if (isInCatalog) {
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          FilledButton.icon(
            onPressed: loading ? null : onRemove,
            icon: Icon(
              loading ? Icons.hourglass_top_rounded : Icons.delete_outline_rounded,
            ),
            label: Text(loading ? 'Removing...' : 'Remove from catalog'),
          ),
        ],
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        FilledButton.icon(
          onPressed: loading ? null : onAdd,
          icon: Icon(
            loading ? Icons.hourglass_top_rounded : Icons.add_rounded,
          ),
          label: Text(loading ? 'Adding...' : 'Add to catalog'),
        ),
      ],
    );
  }
}

class _UserActions extends StatelessWidget {
  const _UserActions({
    required this.isFavorite,
    required this.isInWatchlist,
    required this.onWatch,
    required this.onToggleFavorite,
    required this.onToggleWatchlist,
  });

  final bool isFavorite;
  final bool isInWatchlist;
  final VoidCallback onWatch;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onToggleWatchlist;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        FilledButton.icon(
          onPressed: onWatch,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Watch'),
        ),
        OutlinedButton.icon(
          onPressed: onToggleFavorite,
          icon: Icon(isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded),
          label: Text(isFavorite ? 'Remove favorite' : 'Add favorite'),
        ),
        OutlinedButton.icon(
          onPressed: onToggleWatchlist,
          icon: Icon(isInWatchlist ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
          label: Text(isInWatchlist ? 'Remove from watch later' : 'Add to watch later'),
        ),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text(label));
  }
}

class _AgeRatingChip extends StatelessWidget {
  const _AgeRatingChip(this.rawRating);

  final String rawRating;

  @override
  Widget build(BuildContext context) {
    final rating = describeAgeRating(rawRating);

    return Tooltip(
      message: rating.explanation,
      child: Chip(
        avatar: const Icon(Icons.family_restroom_rounded, size: 18),
        label: Text(rating.shortLabel),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final inCatalog = label == 'In catalog';

    return Chip(
      avatar: Icon(
        inCatalog ? Icons.check_circle_rounded : Icons.info_outline_rounded,
        size: 18,
        color: inCatalog ? const Color(0xFF2ECC71) : Colors.white70,
      ),
      label: Text(label),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty || value == 'N/A') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: RichText(
        text: TextSpan(
          style: DefaultTextStyle.of(context).style.copyWith(
                color: Colors.white.withOpacity(0.82),
                fontSize: 15,
              ),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1A1A24),
      child: const Center(
        child: Icon(Icons.movie_creation_outlined, color: Colors.white38, size: 78),
      ),
    );
  }
}
