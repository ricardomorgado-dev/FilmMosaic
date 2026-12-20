import 'package:flutter/material.dart';

import '../services/admin_movie_management_service.dart';
import '../services/auth_service.dart';
import '../services/library_service.dart';
import '../services/movie_service.dart';
import '../services/profile_service.dart';
import '../services/recommendation_service.dart';
import '../services/subscription_service.dart';
import '../services/viewing_service.dart';
import 'admin_dashboard_screen.dart';
import 'user_home_screen.dart';

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({
    super.key,
    required this.authService,
    required this.movieService,
    required this.libraryService,
    this.viewingService,
    this.profileService,
    this.recommendationService,
    this.adminMovieManagementService,
    this.subscriptionService,
  });

  final AuthService authService;
  final MovieService movieService;
  final LibraryService libraryService;
  final ViewingService? viewingService;
  final ProfileService? profileService;
  final RecommendationService? recommendationService;
  final AdminMovieManagementService? adminMovieManagementService;
  final SubscriptionService? subscriptionService;

  @override
  Widget build(BuildContext context) {
    if (authService.isAdmin) {
      return AdminDashboardScreen(
        authService: authService,
        movieService: movieService,
        profileService: profileService,
        viewingService: viewingService,
        adminMovieManagementService: adminMovieManagementService,
      );
    }

    return UserHomeScreen(
      authService: authService,
      movieService: movieService,
      libraryService: libraryService,
      viewingService: viewingService,
      profileService: profileService,
      recommendationService: recommendationService,
      subscriptionService: subscriptionService,
    );
  }
}
