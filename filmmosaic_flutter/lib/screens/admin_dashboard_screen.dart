import 'package:flutter/material.dart';

import '../models/movie_models.dart';
import '../services/api_client.dart';
import '../services/admin_movie_management_service.dart';
import '../services/auth_service.dart';
import '../services/movie_service.dart';
import '../services/profile_service.dart';
import '../services/viewing_service.dart';
import '../utils/movie_filters.dart';
import '../widgets/movie_cards.dart';
import '../widgets/section_header.dart';
import 'details_screen.dart';
import 'edit_movie_screen.dart';
import 'profile_screen.dart';
import 'static_pages_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.authService,
    required this.movieService,
    this.profileService,
    this.viewingService,
    this.adminMovieManagementService,
  });

  final AuthService authService;
  final MovieService movieService;
  final ProfileService? profileService;
  final ViewingService? viewingService;
  final AdminMovieManagementService? adminMovieManagementService;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<List<Movie>> _catalogFuture;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _catalogFuture = widget.movieService.getCatalog();
  }

  void _refreshCatalog() {
    final future = widget.movieService.getCatalog();

    if (!mounted) return;

    setState(() {
      _catalogFuture = future;
    });
  }

  Future<void> _openDetailsFromCatalog(Movie movie) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailsScreen(
          authService: widget.authService,
          movieService: widget.movieService,
          imdbId: movie.imdbId,
          catalogMovie: movie,
        ),
      ),
    );

    _refreshCatalog();
  }

  Future<void> _openDetailsFromOmdb(String imdbId) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailsScreen(
          authService: widget.authService,
          movieService: widget.movieService,
          imdbId: imdbId,
        ),
      ),
    );

    _refreshCatalog();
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
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => StaticPagesScreen(page: page)));
  }

  Future<void> _openEdit(Movie movie) async {
    final service = widget.adminMovieManagementService;

    if (service == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Admin movie management service is not wired yet.'),
        ),
      );
      return;
    }

    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditMovieScreen(movie: movie, service: service),
      ),
    );

    if (changed == true) {
      _refreshCatalog();
    }
  }

  Future<void> _remove(Movie movie) async {
    try {
      await widget.movieService.deleteFromCatalog(movie.id);
      _refreshCatalog();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${movie.title} removed from catalog.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Movie>>(
      future: _catalogFuture,
      builder: (context, snapshot) {
        final movies = snapshot.data ?? [];
        final loading = snapshot.connectionState != ConnectionState.done;
        final catalogIds = movies.map((m) => m.imdbId).toSet();

        return Scaffold(
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(
                child: _AdminTopBar(
                  email: widget.authService.currentUser?.email ?? '',
                  selectedTab: _selectedTab,
                  loading: loading,
                  movieCount: movies.length,
                  genreCount: allGenres(movies).length,
                  onTabChanged: (index) {
                    setState(() {
                      _selectedTab = index;
                    });
                  },
                  onRefresh: _refreshCatalog,
                  onProfile: _openProfile,
                  onStaticPage: _openStaticPage,
                  onLogout: widget.authService.logout,
                ),
              ),
            ],
            body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _selectedTab == 0
                  ? _AdminCatalogTab(
                      key: const ValueKey('catalog'),
                      loading: loading,
                      error: snapshot.hasError
                          ? snapshot.error.toString()
                          : null,
                      movies: movies,
                      onRefresh: _refreshCatalog,
                      onDetails: _openDetailsFromCatalog,
                      onEdit: _openEdit,
                      onRemove: _remove,
                    )
                  : _AdminOmdbTab(
                      key: const ValueKey('omdb'),
                      movieService: widget.movieService,
                      catalogImdbIds: catalogIds,
                      onAdded: _refreshCatalog,
                      onDetails: _openDetailsFromOmdb,
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _AdminTopBar extends StatelessWidget {
  const _AdminTopBar({
    required this.email,
    required this.selectedTab,
    required this.loading,
    required this.movieCount,
    required this.genreCount,
    required this.onTabChanged,
    required this.onRefresh,
    required this.onProfile,
    required this.onStaticPage,
    required this.onLogout,
  });

  final String email;
  final int selectedTab;
  final bool loading;
  final int movieCount;
  final int genreCount;
  final ValueChanged<int> onTabChanged;
  final VoidCallback onRefresh;
  final VoidCallback? onProfile;
  final ValueChanged<StaticPage>? onStaticPage;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final compact = width < 720;
    final veryCompact = width < 460;
    final theme = Theme.of(context);

    final brand = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.admin_panel_settings_rounded,
          color: Color(0xFFE50914),
          size: 34,
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            'FilmMosaic Admin',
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
          tooltip: 'Refresh catalog',
          onPressed: loading ? null : onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
        if (onProfile != null)
          IconButton(
            tooltip: 'Profile',
            onPressed: onProfile,
            icon: const Icon(Icons.account_circle_outlined),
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
      child: Container(
        padding: EdgeInsets.fromLTRB(
          compact ? 16 : 28,
          18,
          compact ? 16 : 28,
          14,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF0B0B11),
          border: Border(
            bottom: BorderSide(color: Colors.white.withOpacity(0.08)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (compact)
              Column(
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
            else
              Row(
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
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StatPill(
                  icon: Icons.movie_filter_rounded,
                  label: '$movieCount movies',
                ),
                _StatPill(
                  icon: Icons.category_rounded,
                  label: '$genreCount genres',
                ),
                if (veryCompact)
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(
                          value: 0,
                          icon: Icon(Icons.video_library_rounded),
                          label: Text('Catalog'),
                        ),
                        ButtonSegment(
                          value: 1,
                          icon: Icon(Icons.travel_explore_rounded),
                          label: Text('OMDb'),
                        ),
                      ],
                      selected: {selectedTab},
                      onSelectionChanged: (value) => onTabChanged(value.first),
                    ),
                  )
                else
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        icon: Icon(Icons.video_library_rounded),
                        label: Text('Catalog'),
                      ),
                      ButtonSegment(
                        value: 1,
                        icon: Icon(Icons.travel_explore_rounded),
                        label: Text('OMDb'),
                      ),
                    ],
                    selected: {selectedTab},
                    onSelectionChanged: (value) => onTabChanged(value.first),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Colors.white70),
          const SizedBox(width: 8),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _AdminCatalogTab extends StatefulWidget {
  const _AdminCatalogTab({
    super.key,
    required this.loading,
    required this.error,
    required this.movies,
    required this.onRefresh,
    required this.onDetails,
    required this.onEdit,
    required this.onRemove,
  });

  final bool loading;
  final String? error;
  final List<Movie> movies;
  final VoidCallback onRefresh;
  final ValueChanged<Movie> onDetails;
  final ValueChanged<Movie> onEdit;
  final ValueChanged<Movie> onRemove;

  @override
  State<_AdminCatalogTab> createState() => _AdminCatalogTabState();
}

class _AdminCatalogTabState extends State<_AdminCatalogTab> {
  final _queryController = TextEditingController();
  String _genre = 'All';
  String _sort = 'Recently added';

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  List<Movie> get _filteredMovies {
    return filterMovies(
      movies: widget.movies,
      query: _queryController.text,
      genre: _genre,
      sort: _sort,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Color(0xFFFF5D73),
                size: 64,
              ),
              const SizedBox(height: 16),
              Text(widget.error!, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: widget.onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final genres = ['All', ...allGenres(widget.movies)];
    if (!genres.contains(_genre)) _genre = 'All';
    final filtered = _filteredMovies;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 6),
            child: _AdminSearchPanel(
              title: 'Search local catalog',
              subtitle:
                  'Manage movies already saved in your SQL Server catalog.',
              queryController: _queryController,
              onChanged: () => setState(() {}),
              genres: genres,
              selectedGenre: _genre,
              onGenreChanged: (value) {
                setState(() {
                  _genre = value ?? 'All';
                });
              },
              selectedSort: _sort,
              onSortChanged: (value) {
                setState(() {
                  _sort = value ?? 'Recently added';
                });
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionHeader(
            title: 'Catalog results',
            subtitle:
                '${filtered.length} of ${widget.movies.length} movies shown.',
            trailing: OutlinedButton.icon(
              onPressed: () {
                _queryController.clear();
                setState(() {
                  _genre = 'All';
                  _sort = 'Recently added';
                });
              },
              icon: const Icon(Icons.filter_alt_off_rounded),
              label: const Text('Clear filters'),
            ),
          ),
        ),
        if (filtered.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: Text('No catalog movies match your filters.')),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate((context, index) {
                final movie = filtered[index];

                return Stack(
                  children: [
                    Positioned.fill(
                      child: AdminCatalogMovieCard(
                        movie: movie,
                        onDetails: () => widget.onDetails(movie),
                        onRemove: () => widget.onRemove(movie),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Tooltip(
                        message: 'Edit movie',
                        child: Material(
                          color: Colors.black.withOpacity(0.60),
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: IconButton(
                            onPressed: () => widget.onEdit(movie),
                            icon: const Icon(Icons.edit_rounded),
                            color: Colors.white,
                            iconSize: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }, childCount: filtered.length),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 230,
                childAspectRatio: 0.66,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
              ),
            ),
          ),
      ],
    );
  }
}

class _AdminSearchPanel extends StatelessWidget {
  const _AdminSearchPanel({
    required this.title,
    required this.subtitle,
    required this.queryController,
    required this.onChanged,
    required this.genres,
    required this.selectedGenre,
    required this.onGenreChanged,
    required this.selectedSort,
    required this.onSortChanged,
  });

  final String title;
  final String subtitle;
  final TextEditingController queryController;
  final VoidCallback onChanged;
  final List<String> genres;
  final String selectedGenre;
  final ValueChanged<String?> onGenreChanged;
  final String selectedSort;
  final ValueChanged<String?> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 1050;
    final theme = Theme.of(context);

    final search = TextField(
      controller: queryController,
      decoration: const InputDecoration(
        labelText: 'Search title, year, director, actor, plot...',
        prefixIcon: Icon(Icons.search_rounded),
      ),
      onChanged: (_) => onChanged(),
    );

    final genre = DropdownButtonFormField<String>(
      value: selectedGenre,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Genre',
        prefixIcon: Icon(Icons.category_rounded),
      ),
      items: genres
          .map(
            (genre) => DropdownMenuItem(
              value: genre,
              child: Text(genre, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: onGenreChanged,
    );

    final sort = DropdownButtonFormField<String>(
      value: selectedSort,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Sort',
        prefixIcon: Icon(Icons.sort_rounded),
      ),
      items:
          const [
                'Recently added',
                'Title A-Z',
                'Newest year',
                'Oldest year',
                'Best Rotten Tomatoes',
              ]
              .map(
                (sort) => DropdownMenuItem(
                  value: sort,
                  child: Text(
                    sort,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
      onChanged: onSortChanged,
    );

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 5),
          Text(subtitle, style: theme.textTheme.bodySmall),
          const SizedBox(height: 18),
          if (wide)
            Row(
              children: [
                Expanded(flex: 3, child: search),
                const SizedBox(width: 12),
                Expanded(child: genre),
                const SizedBox(width: 12),
                Expanded(child: sort),
              ],
            )
          else
            Column(
              children: [
                search,
                const SizedBox(height: 12),
                genre,
                const SizedBox(height: 12),
                sort,
              ],
            ),
        ],
      ),
    );
  }
}

class _AdminOmdbTab extends StatefulWidget {
  const _AdminOmdbTab({
    super.key,
    required this.movieService,
    required this.catalogImdbIds,
    required this.onAdded,
    required this.onDetails,
  });

  final MovieService movieService;
  final Set<String> catalogImdbIds;
  final VoidCallback onAdded;
  final ValueChanged<String> onDetails;

  @override
  State<_AdminOmdbTab> createState() => _AdminOmdbTabState();
}

class _AdminOmdbTabState extends State<_AdminOmdbTab> {
  final _queryController = TextEditingController();
  Future<OmdbSearchResult>? _searchFuture;
  final Set<String> _adding = {};

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _search() {
    final query = _queryController.text.trim();

    if (query.isEmpty) {
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final future = widget.movieService.search(query);

    setState(() {
      _searchFuture = future;
    });
  }

  Future<void> _add(OmdbBrief movie) async {
    setState(() {
      _adding.add(movie.imdbId);
    });

    try {
      await widget.movieService.addToCatalog(movie.imdbId);
      widget.onAdded();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${movie.title} added to catalog.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) {
        setState(() {
          _adding.remove(movie.imdbId);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF12121A),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: Colors.white.withOpacity(0.07)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 620;

                  final searchField = TextField(
                    controller: _queryController,
                    decoration: const InputDecoration(
                      labelText: 'Search OMDb',
                      hintText: 'Search by movie title...',
                      prefixIcon: Icon(Icons.travel_explore_rounded),
                    ),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                  );

                  final searchButton = SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: _search,
                      icon: const Icon(Icons.search_rounded),
                      label: const Text('Search'),
                    ),
                  );

                  if (wide) {
                    return Row(
                      children: [
                        Expanded(child: searchField),
                        const SizedBox(width: 12),
                        searchButton,
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchField,
                      const SizedBox(height: 12),
                      searchButton,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        _searchFuture == null
            ? const SliverFillRemaining(
                hasScrollBody: false,
                child: _OmdbEmpty(),
              )
            : FutureBuilder<OmdbSearchResult>(
                future: _searchFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text('OMDb search failed: ${snapshot.error}'),
                      ),
                    );
                  }

                  final results = snapshot.data?.results ?? [];

                  if (results.isEmpty) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: Text('No OMDb results found.')),
                    );
                  }

                  return SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: SectionHeader(
                          title: 'OMDb results',
                          subtitle:
                              'Online OMDb results. Add movies here, then manage them in the Catalog tab.',
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final movie = results[index];
                            final inCatalog = widget.catalogImdbIds.contains(
                              movie.imdbId,
                            );

                            return SearchMovieCard(
                              movie: movie,
                              canAdd: !inCatalog,
                              adding: _adding.contains(movie.imdbId),
                              onDetails: () => widget.onDetails(movie.imdbId),
                              onAdd: () => _add(movie),
                            );
                          }, childCount: results.length),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 230,
                                childAspectRatio: 0.62,
                                crossAxisSpacing: 20,
                                mainAxisSpacing: 20,
                              ),
                        ),
                      ),
                    ],
                  );
                },
              ),
      ],
    );
  }
}

class _OmdbEmpty extends StatelessWidget {
  const _OmdbEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.travel_explore_rounded,
              size: 76,
              color: Colors.white54,
            ),
            const SizedBox(height: 16),
            Text('Search OMDb', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Use this area only to discover and add movies from OMDb. Your local catalog is managed separately.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
