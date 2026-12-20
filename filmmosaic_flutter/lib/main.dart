import 'package:flutter/material.dart';

import 'screens/catalog_screen.dart';
import 'screens/login_screen.dart';
import 'services/admin_movie_management_service.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/library_service.dart';
import 'services/movie_service.dart';
import 'services/profile_service.dart';
import 'services/recommendation_service.dart';
import 'services/subscription_service.dart';
import 'services/viewing_service.dart';
import 'theme/app_theme.dart';
import 'widgets/inactivity_logout_wrapper.dart';

void main() {
  final apiClient = ApiClient();

  final authService = AuthService(apiClient);
  final movieService = MovieService(apiClient);
  final libraryService = LibraryService(apiClient);

  final viewingService = ViewingService(apiClient);
  final profileService = ProfileService(apiClient);
  final recommendationService = RecommendationService(apiClient);
  final adminMovieManagementService = AdminMovieManagementService(apiClient);
  final subscriptionService = SubscriptionService(apiClient);

  runApp(
    FilmMosaicApp(
      authService: authService,
      movieService: movieService,
      libraryService: libraryService,
      viewingService: viewingService,
      profileService: profileService,
      recommendationService: recommendationService,
      adminMovieManagementService: adminMovieManagementService,
      subscriptionService: subscriptionService,
    ),
  );
}

class FilmMosaicApp extends StatefulWidget {
  const FilmMosaicApp({
    super.key,
    required this.authService,
    required this.movieService,
    required this.libraryService,
    required this.viewingService,
    required this.profileService,
    required this.recommendationService,
    required this.adminMovieManagementService,
    required this.subscriptionService,
  });

  final AuthService authService;
  final MovieService movieService;
  final LibraryService libraryService;
  final ViewingService viewingService;
  final ProfileService profileService;
  final RecommendationService recommendationService;
  final AdminMovieManagementService adminMovieManagementService;
  final SubscriptionService subscriptionService;

  @override
  State<FilmMosaicApp> createState() => _FilmMosaicAppState();
}

class _FilmMosaicAppState extends State<FilmMosaicApp> {
  late final Future<void> _startupFuture;

  @override
  void initState() {
    super.initState();
    _startupFuture = _startup();
  }

  Future<void> _startup() async {
    await widget.authService.restoreSession();

    if (widget.authService.isAuthenticated) {
      await widget.libraryService.restore();
    }
  }

  Future<void> _logoutAndClearLibrary() async {
    await widget.authService.logout();
    await widget.libraryService.clearLocalState();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FilmMosaic',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      home: FutureBuilder<void>(
        future: _startupFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _SplashScreen();
          }

          return AnimatedBuilder(
            animation: widget.authService,
            builder: (context, _) {
              if (!widget.authService.isAuthenticated) {
                return LoginScreen(authService: widget.authService);
              }

              return InactivityLogoutWrapper(
                isAuthenticated: widget.authService.isAuthenticated,
                onInactive: _logoutAndClearLibrary,
                child: CatalogScreen(
                  authService: widget.authService,
                  movieService: widget.movieService,
                  libraryService: widget.libraryService,
                  viewingService: widget.viewingService,
                  profileService: widget.profileService,
                  recommendationService: widget.recommendationService,
                  adminMovieManagementService: widget.adminMovieManagementService,
                  subscriptionService: widget.subscriptionService,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF07070A),
              Color(0xFF11111A),
              Color(0xFF1A080B),
            ],
          ),
        ),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
