import 'package:flutter/material.dart';

import '../models/movie_models.dart';
import '../utils/poster_url.dart';

class SearchMovieCard extends StatelessWidget {
  const SearchMovieCard({
    super.key,
    required this.movie,
    required this.onDetails,
    required this.onAdd,
    required this.canAdd,
    this.adding = false,
  });

  final OmdbBrief movie;
  final VoidCallback onDetails;
  final VoidCallback onAdd;
  final bool canAdd;
  final bool adding;

  @override
  Widget build(BuildContext context) {
    return _PosterCardShell(
      title: movie.title,
      subtitle: movie.year,
      posterUrl: movie.poster,
      onTap: onDetails,
      topRight: canAdd
          ? _RoundIconButton(
              tooltip: 'Add to catalog',
              icon: adding ? Icons.hourglass_top_rounded : Icons.add_rounded,
              onPressed: adding ? null : onAdd,
            )
          : const _CatalogStatusBadge(),
    );
  }
}

class AdminCatalogMovieCard extends StatelessWidget {
  const AdminCatalogMovieCard({
    super.key,
    required this.movie,
    required this.onDetails,
    required this.onRemove,
  });

  final Movie movie;
  final VoidCallback onDetails;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return _PosterCardShell(
      title: movie.title,
      subtitle: movie.year,
      posterUrl: movie.posterUrl,
      onTap: onDetails,
      badge: 'ADMIN',
      subscriptionTier: movie.minimumSubscriptionTier,
      topRight: _RoundIconButton(
        tooltip: 'Remove from catalog',
        icon: Icons.delete_outline_rounded,
        onPressed: onRemove,
      ),
    );
  }
}

class UserMovieCard extends StatelessWidget {
  const UserMovieCard({
    super.key,
    required this.movie,
    required this.onDetails,
    required this.onWatch,
    required this.onFavorite,
    required this.onWatchlist,
    required this.isFavorite,
    required this.isInWatchlist,
  });

  final Movie movie;
  final VoidCallback onDetails;
  final VoidCallback onWatch;
  final VoidCallback onFavorite;
  final VoidCallback onWatchlist;
  final bool isFavorite;
  final bool isInWatchlist;

  @override
  Widget build(BuildContext context) {
    return _PosterCardShell(
      title: movie.title,
      subtitle: [
        movie.year,
        if (movie.rottenTomatoesRating != null &&
            movie.rottenTomatoesRating!.isNotEmpty)
          'RT ${movie.rottenTomatoesRating}',
      ].whereType<String>().join(' • '),
      posterUrl: movie.posterUrl,
      onTap: onDetails,
      subscriptionTier: movie.minimumSubscriptionTier,
      topRight: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundIconButton(
            tooltip: isFavorite ? 'Remove favorite' : 'Add favorite',
            icon: isFavorite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            onPressed: onFavorite,
          ),
          const SizedBox(width: 8),
          _RoundIconButton(
            tooltip:
                isInWatchlist ? 'Remove from watchlist' : 'Add to watchlist',
            icon: isInWatchlist
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            onPressed: onWatchlist,
          ),
        ],
      ),
      bottom: FilledButton.icon(
        onPressed: onWatch,
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Watch'),
      ),
    );
  }
}

class _PosterCardShell extends StatelessWidget {
  const _PosterCardShell({
    required this.title,
    required this.subtitle,
    required this.posterUrl,
    required this.onTap,
    this.topRight,
    this.bottom,
    this.badge,
    this.subscriptionTier,
  });

  final String title;
  final String? subtitle;
  final String? posterUrl;
  final VoidCallback onTap;
  final Widget? topRight;
  final Widget? bottom;
  final String? badge;
  final String? subscriptionTier;

  @override
  Widget build(BuildContext context) {
    final resolvedPosterUrl = resolvePosterUrl(posterUrl);
    final hasTier =
        subscriptionTier != null && subscriptionTier!.trim().isNotEmpty;
    final hasBottomButton = bottom != null;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned.fill(
                child: resolvedPosterUrl == null
                    ? const _PosterPlaceholder()
                    : Image.network(
                        resolvedPosterUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const _PosterPlaceholder(),
                      ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.12),
                        Colors.black.withOpacity(0.93),
                      ],
                      stops: const [0.30, 0.58, 1.0],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
              if (badge != null)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE50914),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              if (topRight != null)
                Positioned(
                  top: 10,
                  right: 10,
                  child: topRight!,
                ),

              // The title and Watch button use the full card width.
              // The tier badge is part of this column on user cards, so it can
              // never make the Watch button collapse into multiple lines.
              Positioned(
                left: 14,
                right: hasTier && !hasBottomButton ? 118 : 14,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        height: 1.12,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.78),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (hasTier && hasBottomButton) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _SubscriptionTierBadge(
                          tier: subscriptionTier!,
                        ),
                      ),
                    ],
                    if (bottom != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: bottom!,
                      ),
                    ],
                  ],
                ),
              ),

              // Admin cards have no Watch button, so their badge can remain
              // in the visual bottom-right position.
              if (hasTier && !hasBottomButton)
                Positioned(
                  right: 12,
                  bottom: 14,
                  child: _SubscriptionTierBadge(tier: subscriptionTier!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubscriptionTierBadge extends StatelessWidget {
  const _SubscriptionTierBadge({required this.tier});

  final String tier;

  String get _normalizedTier => tier.trim().toLowerCase();

  String get _label {
    switch (_normalizedTier) {
      case 'premium':
        return 'PREMIUM';
      case 'standard':
        return 'STANDARD';
      default:
        return 'FREE';
    }
  }

  Color get _accentColor {
    switch (_normalizedTier) {
      case 'premium':
        return const Color(0xFFD4AF37);
      case 'standard':
        return const Color(0xFF3B82F6);
      default:
        return const Color(0xFF10B981);
    }
  }

  IconData get _icon {
    switch (_normalizedTier) {
      case 'premium':
        return Icons.workspace_premium_rounded;
      case 'standard':
        return Icons.star_rounded;
      default:
        return Icons.lock_open_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Required subscription: $_label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.72),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: _accentColor.withOpacity(0.92),
            width: 1.2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black45,
              blurRadius: 14,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, size: 14, color: _accentColor),
            const SizedBox(width: 5),
            Text(
              _label,
              style: TextStyle(
                color: _accentColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogStatusBadge extends StatelessWidget {
  const _CatalogStatusBadge();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Already in catalog',
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFF2ECC71).withOpacity(0.92),
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Colors.black45,
              blurRadius: 16,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: const Icon(Icons.check_rounded, color: Colors.white, size: 24),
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
        child: Icon(
          Icons.movie_creation_outlined,
          color: Colors.white38,
          size: 60,
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withOpacity(0.64),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          onPressed: onPressed,
          icon: Icon(icon),
          color: Colors.white,
          iconSize: 20,
        ),
      ),
    );
  }
}
