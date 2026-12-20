import 'package:flutter/material.dart';

import '../models/movie_models.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/library_service.dart';
import '../services/movie_service.dart';
import '../widgets/movie_cards.dart';
import '../widgets/section_header.dart';
import 'details_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.authService,
    required this.movieService,
    this.libraryService,
  });

  final AuthService authService;
  final MovieService movieService;
  final LibraryService? libraryService;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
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
    if (query.isEmpty) return;

    final future = widget.movieService.search(query);

    setState(() {
      _searchFuture = future;
    });
  }

  Future<void> _openDetails(String imdbId) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailsScreen(
          authService: widget.authService,
          movieService: widget.movieService,
          libraryService: widget.libraryService,
          imdbId: imdbId,
        ),
      ),
    );
  }

  Future<void> _add(OmdbBrief movie) async {
    if (!widget.authService.isAdmin) return;

    setState(() {
      _adding.add(movie.imdbId);
    });

    try {
      await widget.movieService.addToCatalog(movie.imdbId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${movie.title} added to catalog.')),
        );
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
          _adding.remove(movie.imdbId);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.authService.isAdmin;

    return Scaffold(
      appBar: AppBar(title: const Text('Search OMDb')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _queryController,
                    decoration: const InputDecoration(
                      labelText: 'Movie title',
                      hintText: 'Search The Matrix, Inception, Alien...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _search,
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Search'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _searchFuture == null
                ? const _SearchEmpty()
                : FutureBuilder<OmdbSearchResult>(
                    future: _searchFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text('Search failed: ${snapshot.error}'),
                          ),
                        );
                      }

                      final results = snapshot.data?.results ?? [];
                      if (results.isEmpty) return const Center(child: Text('No results found.'));

                      return CustomScrollView(
                        slivers: [
                          SliverToBoxAdapter(
                            child: SectionHeader(
                              title: 'Search results',
                              subtitle: isAdmin
                                  ? 'These cards use OMDb online poster images. Add movies to your local catalog.'
                                  : 'Open details to learn more about a title.',
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                            sliver: SliverGrid(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final movie = results[index];
                                  return SearchMovieCard(
                                    movie: movie,
                                    canAdd: isAdmin,
                                    adding: _adding.contains(movie.imdbId),
                                    onDetails: () => _openDetails(movie.imdbId),
                                    onAdd: () => _add(movie),
                                  );
                                },
                                childCount: results.length,
                              ),
                              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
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
          ),
        ],
      ),
    );
  }
}

class _SearchEmpty extends StatelessWidget {
  const _SearchEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.travel_explore_rounded, size: 72, color: Colors.white54),
            const SizedBox(height: 16),
            Text('Find your next movie', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Search OMDb by title. Admins can add results to the FilmMosaic catalog.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
