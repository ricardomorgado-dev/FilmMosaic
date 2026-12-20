import 'dart:async';

import 'package:flutter/material.dart';

import '../models/movie_models.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/library_service.dart';
import '../services/movie_service.dart';
import '../services/profile_service.dart';
import '../services/recommendation_service.dart';
import '../services/subscription_service.dart';
import '../services/viewing_service.dart';
import '../utils/age_rating.dart';
import '../utils/movie_filters.dart';
import '../utils/poster_url.dart';
import '../widgets/movie_cards.dart';
import '../widgets/section_header.dart';
import 'details_screen.dart';
import 'profile_screen.dart';
import 'static_pages_screen.dart';
import 'subscription_screen.dart';
import 'watch_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({
    super.key,
    required this.authService,
    required this.movieService,
    required this.libraryService,
    this.viewingService,
    this.profileService,
    this.recommendationService,
    this.subscriptionService,
  });

  final AuthService authService;
  final MovieService movieService;
  final LibraryService libraryService;
  final ViewingService? viewingService;
  final ProfileService? profileService;
  final RecommendationService? recommendationService;
  final SubscriptionService? subscriptionService;

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  late Future<List<Movie>> _catalogFuture;
  Timer? _catalogTimer;
  AppLifecycleListener? _lifecycleListener;
  bool _checkingCatalog = false;
  Future<Recommendations>? _recommendationsFuture;
  final _queryController = TextEditingController();

  String _selectedGenre = 'All';
  String _selectedRating = 'All';
  String _selectedDecade = 'All';
  String _selectedSort = 'Recently added';

  @override
  void initState() {
    super.initState();
    _catalogFuture = widget.movieService.getCatalog();
    _recommendationsFuture = widget.recommendationService?.getRecommendations();
    widget.libraryService.restore();
    _catalogTimer = Timer.periodic(const Duration(seconds: 30), (_) => _syncCatalog());
    _lifecycleListener = AppLifecycleListener(onResume: _syncCatalog);
  }

  @override
  void dispose() {
    _catalogTimer?.cancel();
    _lifecycleListener?.dispose();
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _syncCatalog() async {
    if (!mounted || _checkingCatalog || ModalRoute.of(context)?.isCurrent != true) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    _checkingCatalog = true;
    final previous = _catalogFuture;
    try {
      final movies = await widget.movieService.getCatalog();
      if (mounted && identical(previous, _catalogFuture)) {
        setState(() => _catalogFuture = Future.value(movies));
      }
    } catch (_) {
      // Keep the displayed catalog during transient network failures.
    } finally {
      _checkingCatalog = false;
    }
  }

  void _refresh() {
    final future = widget.movieService.getCatalog();
    final recommendationsFuture = widget.recommendationService?.getRecommendations();

    if (!mounted) return;

    setState(() {
      _catalogFuture = future;
      _recommendationsFuture = recommendationsFuture;
    });
  }

  void _clearFilters() {
    _queryController.clear();

    setState(() {
      _selectedGenre = 'All';
      _selectedRating = 'All';
      _selectedDecade = 'All';
      _selectedSort = 'Recently added';
    });
  }

  bool get _hasActiveSearch {
    return _queryController.text.trim().isNotEmpty ||
        _selectedGenre != 'All' ||
        _selectedRating != 'All' ||
        _selectedDecade != 'All' ||
        _selectedSort != 'Recently added';
  }

  void _openDetails(Movie movie) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailsScreen(
          authService: widget.authService,
          movieService: widget.movieService,
          libraryService: widget.libraryService,
          viewingService: widget.viewingService,
          imdbId: movie.imdbId,
          catalogMovie: movie,
        ),
      ),
    );
  }

  void _watch(Movie movie) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WatchScreen(
          movie: movie,
          viewingService: widget.viewingService,
        ),
      ),
    );
  }

  Future<void> _openProfile() async {
    final profileService = widget.profileService;
    final viewingService = widget.viewingService;

    if (profileService == null || viewingService == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile service is not wired yet.')),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          profileService: profileService,
          viewingService: viewingService,
        ),
      ),
    );
  }

  Future<void> _openStaticPage(StaticPage page) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StaticPagesScreen(page: page),
      ),
    );
  }

  Future<void> _openSubscription() async {
    final subscriptionService = widget.subscriptionService;

    if (subscriptionService == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subscription service is not wired yet.')),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SubscriptionScreen(
          subscriptionService: subscriptionService,
        ),
      ),
    );
  }

  Future<void> _toggleFavorite(Movie movie) async {
    await widget.libraryService.toggleFavorite(movie.imdbId);
  }

  Future<void> _toggleWatchlist(Movie movie) async {
    await widget.libraryService.toggleWatchlist(movie.imdbId);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.libraryService,
      builder: (context, _) {
        return Scaffold(
          body: FutureBuilder<List<Movie>>(
            future: _catalogFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return _ErrorState(
                  message: 'Could not load catalog: ${snapshot.error}',
                  onRetry: _refresh,
                );
              }

              final movies = snapshot.data ?? [];

              if (movies.isEmpty) {
                return _EmptyUserCatalog(
                  email: widget.authService.currentUser?.email ?? '',
                  onLogout: () async {
                    await widget.authService.logout();
                    await widget.libraryService.clearLocalState();
                  },
                  onRefresh: _refresh,
                  onProfile: _openProfile,
                  onSubscription: _openSubscription,
                  onStaticPage: _openStaticPage,
                );
              }

              final genres = allGenres(movies);
              final ratings = allRatings(movies);
              final decades = allDecades(movies);
              if (!genres.contains(_selectedGenre)) _selectedGenre = 'All';
              if (!ratings.contains(_selectedRating)) _selectedRating = 'All';
              if (!decades.contains(_selectedDecade)) _selectedDecade = 'All';
              final filtered = filterMovies(
                movies: movies,
                query: _queryController.text,
                genre: _selectedGenre,
                rating: _selectedRating,
                decade: _selectedDecade,
                sort: _selectedSort,
              );

              final favorites = movies
                  .where((movie) => widget.libraryService.isFavorite(movie.imdbId))
                  .toList();
              final watchLater = movies
                  .where((movie) => widget.libraryService.isInWatchlist(movie.imdbId))
                  .toList();
              final topRated = topRottenTomatoes(movies);
              final heroMovie = topRated.isNotEmpty ? topRated.first : movies.first;

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _UserTopBar(
                      email: widget.authService.currentUser?.email ?? '',
                      onRefresh: _refresh,
                      onProfile: _openProfile,
                      onSubscription: _openSubscription,
                      onStaticPage: _openStaticPage,
                      onLogout: () async {
                        await widget.authService.logout();
                        await widget.libraryService.clearLocalState();
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _UserHero(
                      movie: heroMovie,
                      onWatch: () => _watch(heroMovie),
                      onDetails: () => _openDetails(heroMovie),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _SearchAndFilters(
                      queryController: _queryController,
                      genres: ['All', ...genres],
                      ratings: ['All', ...ratings],
                      decades: ['All', ...decades],
                      selectedGenre: _selectedGenre,
                      selectedRating: _selectedRating,
                      selectedDecade: _selectedDecade,
                      selectedSort: _selectedSort,
                      onQueryChanged: () => setState(() {}),
                      onGenreChanged: (value) {
                        setState(() {
                          _selectedGenre = value ?? 'All';
                        });
                      },
                      onRatingChanged: (value) {
                        setState(() {
                          _selectedRating = value ?? 'All';
                        });
                      },
                      onDecadeChanged: (value) {
                        setState(() {
                          _selectedDecade = value ?? 'All';
                        });
                      },
                      onSortChanged: (value) {
                        setState(() {
                          _selectedSort = value ?? 'Recently added';
                        });
                      },
                      onClear: _clearFilters,
                    ),
                  ),
                  if (_hasActiveSearch)
                    ..._buildSearchResults(filtered)
                  else ...[
                    ..._buildRecommendationSections(),
                    ..._buildNetflixSections(
                      movies: movies,
                      favorites: favorites,
                      watchLater: watchLater,
                      topRated: topRated,
                      genres: genres,
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }

  List<Widget> _buildSearchResults(List<Movie> filtered) {
    return [
      SliverToBoxAdapter(
        child: SectionHeader(
          title: 'Search results',
          subtitle: '${filtered.length} movies match your filters.',
          trailing: OutlinedButton.icon(
            onPressed: _clearFilters,
            icon: const Icon(Icons.filter_alt_off_rounded),
            label: const Text('Clear'),
          ),
        ),
      ),
      if (filtered.isEmpty)
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: Text('No movies match your search.')),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final movie = filtered[index];

                return _userCard(movie);
              },
              childCount: filtered.length,
            ),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 230,
              childAspectRatio: 0.66,
              crossAxisSpacing: 20,
              mainAxisSpacing: 20,
            ),
          ),
        ),
    ];
  }

  List<Widget> _buildRecommendationSections() {
    final future = _recommendationsFuture;

    if (future == null) {
      return const [];
    }

    return [
      SliverToBoxAdapter(
        child: FutureBuilder<Recommendations>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            if (!snapshot.hasData) {
              return const SizedBox.shrink();
            }

            final recommendations = snapshot.data!;

            return Column(
              children: [
                _MovieRowBlock(
                  title: 'Continue watching',
                  subtitle: 'Pick up where you left off.',
                  movies: recommendations.continueWatching,
                  cardBuilder: _userCard,
                ),
                _MovieRowBlock(
                  title: 'Because of your taste',
                  subtitle: 'Recommended from your history, favorites, and watch later.',
                  movies: recommendations.becauseYouWatched,
                  cardBuilder: _userCard,
                ),
                _MovieRowBlock(
                  title: 'Trending now',
                  subtitle: 'Popular movies by view count.',
                  movies: recommendations.trending,
                  cardBuilder: _userCard,
                ),
              ],
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _buildNetflixSections({
    required List<Movie> movies,
    required List<Movie> favorites,
    required List<Movie> watchLater,
    required List<Movie> topRated,
    required List<String> genres,
  }) {
    final slivers = <Widget>[];

    if (watchLater.isNotEmpty) {
      slivers.add(_MovieRowSliver(
        title: 'Watch later',
        subtitle: 'Movies you saved for later.',
        movies: watchLater,
        cardBuilder: _userCard,
      ));
    }

    if (favorites.isNotEmpty) {
      slivers.add(_MovieRowSliver(
        title: 'Your favorites',
        subtitle: 'Movies you marked as favorites.',
        movies: favorites,
        cardBuilder: _userCard,
      ));
    }

    slivers.add(_MovieRowSliver(
      title: 'Recently added',
      subtitle: 'Fresh titles in the school catalog.',
      movies: movies,
      cardBuilder: _userCard,
    ));

    if (topRated.isNotEmpty) {
      slivers.add(_MovieRowSliver(
        title: 'Highly rated',
        subtitle: 'Sorted by Rotten Tomatoes score where available.',
        movies: topRated,
        cardBuilder: _userCard,
      ));
    }

    for (final genre in genres.take(8)) {
      final genreMovies = moviesForGenre(movies, genre);

      if (genreMovies.length >= 2) {
        slivers.add(_MovieRowSliver(
          title: genre,
          subtitle: 'Browse $genre movies.',
          movies: genreMovies,
          cardBuilder: _userCard,
        ));
      }
    }

    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 28)));

    return slivers;
  }

  Widget _userCard(Movie movie) {
    return UserMovieCard(
      movie: movie,
      onDetails: () => _openDetails(movie),
      onWatch: () => _watch(movie),
      onFavorite: () => _toggleFavorite(movie),
      onWatchlist: () => _toggleWatchlist(movie),
      isFavorite: widget.libraryService.isFavorite(movie.imdbId),
      isInWatchlist: widget.libraryService.isInWatchlist(movie.imdbId),
    );
  }
}


class _UserTopBar extends StatelessWidget {
  const _UserTopBar({
    required this.email,
    required this.onRefresh,
    required this.onProfile,
    required this.onSubscription,
    required this.onStaticPage,
    required this.onLogout,
  });

  final String email;
  final VoidCallback onRefresh;
  final VoidCallback? onProfile;
  final VoidCallback onSubscription;
  final ValueChanged<StaticPage>? onStaticPage;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final compact = width < 620;
    final theme = Theme.of(context);

    final brand = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.movie_filter_rounded,
          color: Color(0xFFE50914),
          size: 34,
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            'FilmMosaic',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall,
          ),
        ),
      ],
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
        if (onProfile != null)
          IconButton(
            tooltip: 'Profile',
            onPressed: onProfile,
            icon: const Icon(Icons.account_circle_outlined),
          ),
        IconButton(
          tooltip: 'Subscription',
          onPressed: onSubscription,
          icon: const Icon(Icons.workspace_premium_rounded),
        ),
        if (onStaticPage != null)
          PopupMenuButton<StaticPage>(
            tooltip: 'Information',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: onStaticPage,
            itemBuilder: (_) => const [
              PopupMenuItem(value: StaticPage.about, child: Text('About')),
              PopupMenuItem(value: StaticPage.contact, child: Text('Contact')),
              PopupMenuItem(value: StaticPage.terms, child: Text('Terms')),
              PopupMenuItem(value: StaticPage.privacy, child: Text('Privacy')),
            ],
          ),
        IconButton(
          tooltip: 'Logout',
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
    );

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(compact ? 16 : 28, 18, compact ? 16 : 28, 8),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: brand),
                      actions,
                    ],
                  ),
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              )
            : Row(
                children: [
                  Expanded(child: brand),
                  if (email.isNotEmpty)
                    Flexible(
                      child: Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(width: 10),
                  actions,
                ],
              ),
      ),
    );
  }
}


class _UserHero extends StatelessWidget {
  const _UserHero({
    required this.movie,
    required this.onWatch,
    required this.onDetails,
  });

  final Movie movie;
  final VoidCallback onWatch;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final imageUrl = resolvePosterUrl(movie.posterUrl);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < 760;
        final veryCompact = width < 430;

        final poster = imageUrl == null
            ? const _HeroPosterPlaceholder()
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const _HeroPosterPlaceholder(),
              );

        return Container(
          margin: EdgeInsets.fromLTRB(compact ? 16 : 24, 18, compact ? 16 : 24, 8),
          constraints: BoxConstraints(minHeight: compact ? 390 : 420),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compact ? 24 : 32),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
            boxShadow: const [
              BoxShadow(color: Colors.black54, blurRadius: 42, offset: Offset(0, 22)),
            ],
            gradient: const LinearGradient(
              colors: [
                Color(0xFF2A060A),
                Color(0xFF12121A),
                Color(0xFF08080C),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFE50914).withOpacity(0.22),
                        Colors.transparent,
                      ],
                      center: Alignment.topRight,
                      radius: 1.0,
                    ),
                  ),
                ),
              ),
              if (!veryCompact)
                Positioned(
                  right: compact ? 18 : 46,
                  top: compact ? 168 : 34,
                  bottom: compact ? 18 : 34,
                  width: compact ? 120 : 245,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: compact ? 0.04 : 0.055,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black87,
                              blurRadius: 32,
                              offset: Offset(0, 18),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: poster,
                        ),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.all(compact ? 22 : 34),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: compact ? double.infinity : 620,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Featured in your catalog',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFFE50914),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        movie.title,
                        maxLines: compact ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontSize: compact ? 34 : 52,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (movie.year != null) Chip(label: Text(movie.year!)),
                          if (movie.runtime != null) Chip(label: Text(movie.runtime!)),
                          if (movie.rottenTomatoesRating != null)
                            Chip(label: Text('RT ${movie.rottenTomatoesRating!}')),
                          ...movie.genres.take(compact ? 2 : 3).map((genre) => Chip(label: Text(genre))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        movie.plot ?? 'No description available.',
                        maxLines: compact ? 4 : 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: Colors.white.withOpacity(0.80),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            onPressed: onWatch,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Watch now'),
                          ),
                          OutlinedButton.icon(
                            onPressed: onDetails,
                            icon: const Icon(Icons.info_outline_rounded),
                            label: const Text('Details'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroPosterPlaceholder extends StatelessWidget {
  const _HeroPosterPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1A1A24),
      child: const Center(
        child: Icon(Icons.movie_creation_outlined, color: Colors.white38, size: 56),
      ),
    );
  }
}

class _SearchAndFilters extends StatelessWidget {
  const _SearchAndFilters({
    required this.queryController,
    required this.genres,
    required this.ratings,
    required this.decades,
    required this.selectedGenre,
    required this.selectedRating,
    required this.selectedDecade,
    required this.selectedSort,
    required this.onQueryChanged,
    required this.onGenreChanged,
    required this.onRatingChanged,
    required this.onDecadeChanged,
    required this.onSortChanged,
    required this.onClear,
  });

  final TextEditingController queryController;
  final List<String> genres;
  final List<String> ratings;
  final List<String> decades;
  final String selectedGenre;
  final String selectedRating;
  final String selectedDecade;
  final String selectedSort;
  final VoidCallback onQueryChanged;
  final ValueChanged<String?> onGenreChanged;
  final ValueChanged<String?> onRatingChanged;
  final ValueChanged<String?> onDecadeChanged;
  final ValueChanged<String?> onSortChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 1120;
    final theme = Theme.of(context);

    final search = TextField(
      controller: queryController,
      decoration: const InputDecoration(
        labelText: 'Search catalog',
        hintText: 'Title, actor, director, genre, year...',
        prefixIcon: Icon(Icons.search_rounded),
      ),
      onChanged: (_) => onQueryChanged(),
    );

    final genre = DropdownButtonFormField<String>(
      value: selectedGenre,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Genre',
        prefixIcon: Icon(Icons.category_rounded),
      ),
      items: genres.map((g) => DropdownMenuItem(value: g, child: Text(g, maxLines: 1, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: onGenreChanged,
    );

    final rating = DropdownButtonFormField<String>(
      value: selectedRating,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Age rating',
        prefixIcon: Icon(Icons.family_restroom_rounded),
      ),
      items: ratings
          .map(
            (rawRating) => DropdownMenuItem(
              value: rawRating,
              child: Text(
                rawRating == 'All'
                    ? 'All age ratings'
                    : describeAgeRating(rawRating).shortLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: onRatingChanged,
    );

    final decade = DropdownButtonFormField<String>(
      value: selectedDecade,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Decade',
        prefixIcon: Icon(Icons.calendar_month_rounded),
      ),
      items: decades.map((d) => DropdownMenuItem(value: d, child: Text(d, maxLines: 1, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: onDecadeChanged,
    );

    final sort = DropdownButtonFormField<String>(
      value: selectedSort,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Sort',
        prefixIcon: Icon(Icons.sort_rounded),
      ),
      items: const [
        'Recently added',
        'Title A-Z',
        'Newest year',
        'Oldest year',
        'Best Rotten Tomatoes',
      ].map((s) => DropdownMenuItem(value: s, child: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: onSortChanged,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 6),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF12121A),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withOpacity(0.07)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Find something to watch', style: theme.textTheme.titleLarge),
            const SizedBox(height: 5),
            Text(
              'Search the school catalog by title, genre, people, rating, decade, or Rotten Tomatoes score.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            if (wide)
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(flex: 3, child: search),
                      const SizedBox(width: 12),
                      Expanded(child: genre),
                      const SizedBox(width: 12),
                      Expanded(child: rating),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: decade),
                      const SizedBox(width: 12),
                      Expanded(child: sort),
                      const SizedBox(width: 12),
                      SizedBox(
                        height: 54,
                        child: OutlinedButton.icon(
                          onPressed: onClear,
                          icon: const Icon(Icons.filter_alt_off_rounded),
                          label: const Text('Clear'),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            else
              Column(
                children: [
                  search,
                  const SizedBox(height: 12),
                  genre,
                  const SizedBox(height: 12),
                  rating,
                  const SizedBox(height: 12),
                  decade,
                  const SizedBox(height: 12),
                  sort,
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onClear,
                      icon: const Icon(Icons.filter_alt_off_rounded),
                      label: const Text('Clear filters'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MovieRowBlock extends StatelessWidget {
  const _MovieRowBlock({
    required this.title,
    required this.subtitle,
    required this.movies,
    required this.cardBuilder,
  });

  final String title;
  final String subtitle;
  final List<Movie> movies;
  final Widget Function(Movie movie) cardBuilder;

  @override
  Widget build(BuildContext context) {
    if (movies.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        SectionHeader(
          title: title,
          subtitle: subtitle,
        ),
        SizedBox(
          height: 342,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 6),
            scrollDirection: Axis.horizontal,
            itemCount: movies.length,
            separatorBuilder: (_, __) => const SizedBox(width: 18),
            itemBuilder: (context, index) {
              final movie = movies[index];

              return SizedBox(
                width: 212,
                child: cardBuilder(movie),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MovieRowSliver extends StatelessWidget {
  const _MovieRowSliver({
    required this.title,
    required this.subtitle,
    required this.movies,
    required this.cardBuilder,
  });

  final String title;
  final String subtitle;
  final List<Movie> movies;
  final Widget Function(Movie movie) cardBuilder;

  @override
  Widget build(BuildContext context) {
    if (movies.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Column(
        children: [
          SectionHeader(
            title: title,
            subtitle: subtitle,
          ),
          SizedBox(
            height: 342,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 6),
              scrollDirection: Axis.horizontal,
              itemCount: movies.length,
              separatorBuilder: (_, __) => const SizedBox(width: 18),
              itemBuilder: (context, index) {
                final movie = movies[index];

                return SizedBox(
                  width: 212,
                  child: cardBuilder(movie),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyUserCatalog extends StatelessWidget {
  const _EmptyUserCatalog({
    required this.email,
    required this.onLogout,
    required this.onRefresh,
    required this.onSubscription,
    this.onProfile,
    this.onStaticPage,
  });

  final String email;
  final VoidCallback onLogout;
  final VoidCallback onRefresh;
  final VoidCallback onSubscription;
  final VoidCallback? onProfile;
  final ValueChanged<StaticPage>? onStaticPage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          _UserTopBar(
            email: email,
            onRefresh: onRefresh,
            onProfile: onProfile,
            onSubscription: onSubscription,
            onStaticPage: onStaticPage,
            onLogout: onLogout,
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_movies_outlined, size: 76, color: Colors.white54),
                    const SizedBox(height: 16),
                    Text('No movies available yet', style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                      'An administrator needs to add movies to the catalog before users can browse or watch.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: Color(0xFFFF5D73), size: 64),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
