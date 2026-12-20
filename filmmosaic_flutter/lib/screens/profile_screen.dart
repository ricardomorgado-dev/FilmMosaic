import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/profile_service.dart';
import '../services/viewing_service.dart';
import '../utils/poster_url.dart';
import 'watch_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.profileService,
    required this.viewingService,
  });

  final ProfileService profileService;
  final ViewingService viewingService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<UserProfile> _profileFuture;
  Future<List<ViewingHistoryItemModel>>? _historyFuture;

  final _displayNameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();

  bool _savingProfile = false;
  bool _changingPassword = false;
  int? _deletingHistoryId;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<UserProfile> _loadProfile() async {
    final profile = await widget.profileService.getProfile();

    _displayNameController.text = profile.displayName ?? '';

    // Administrators do not have a personal viewer history section.
    if (!_isAdministrator(profile)) {
      _historyFuture = widget.viewingService.getHistory();
    }

    return profile;
  }

  bool _isAdministrator(UserProfile profile) {
    return profile.roles.any(
      (role) => role.trim().toLowerCase() == 'administrator',
    );
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  void _reloadHistory() {
    if (!mounted) return;

    setState(() {
      _historyFuture = widget.viewingService.getHistory();
    });
  }

  Future<void> _openHistoryMovie(ViewingHistoryItemModel item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WatchScreen(
          movie: item.movie,
          viewingService: widget.viewingService,
        ),
      ),
    );

    // Progress may have changed while the viewer was open.
    _reloadHistory();
  }

  Future<void> _deleteHistoryItem(ViewingHistoryItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove from history?'),
        content: Text(
          '${item.movie.title} will be removed from your viewing history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _deletingHistoryId = item.historyId;
    });

    try {
      await widget.viewingService.deleteHistoryItem(item.historyId);

      if (mounted) {
        _reloadHistory();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${item.movie.title} removed from history.'),
          ),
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
          _deletingHistoryId = null;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _savingProfile = true);

    try {
      await widget.profileService.updateDisplayName(
        _displayNameController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated.')),
        );

        setState(() {
          _profileFuture = _loadProfile();
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _savingProfile = false);
      }
    }
  }

  Future<void> _changePassword() async {
    setState(() => _changingPassword = true);

    try {
      await widget.profileService.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );

      _currentPasswordController.clear();
      _newPasswordController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password changed.')),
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
        setState(() => _changingPassword = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          FutureBuilder<UserProfile>(
            future: _profileFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Text('Could not load profile: ${snapshot.error}');
              }

              final profile = snapshot.data!;

              return _Panel(
                title: 'Account',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Email: ${profile.email}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Roles: ${profile.roles.join(', ')}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Subscription: ${profile.subscriptionTier}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _displayNameController,
                      decoration: const InputDecoration(
                        labelText: 'Display name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _savingProfile ? null : _saveProfile,
                      icon: Icon(
                        _savingProfile
                            ? Icons.hourglass_top_rounded
                            : Icons.save_rounded,
                      ),
                      label: Text(
                        _savingProfile ? 'Saving...' : 'Save profile',
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          _Panel(
            title: 'Change password',
            child: Column(
              children: [
                TextField(
                  controller: _currentPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current password',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _newPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New password',
                    prefixIcon: Icon(Icons.lock_reset_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _changingPassword ? null : _changePassword,
                  icon: Icon(
                    _changingPassword
                        ? Icons.hourglass_top_rounded
                        : Icons.password_rounded,
                  ),
                  label: Text(
                    _changingPassword ? 'Changing...' : 'Change password',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FutureBuilder<UserProfile>(
            future: _profileFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done ||
                  snapshot.hasError ||
                  snapshot.data == null ||
                  _isAdministrator(snapshot.data!)) {
                return const SizedBox.shrink();
              }

              final historyFuture = _historyFuture;

              if (historyFuture == null) {
                return const SizedBox.shrink();
              }

              return _ViewingHistoryPanel(
                historyFuture: historyFuture,
                deletingHistoryId: _deletingHistoryId,
                onOpen: _openHistoryMovie,
                onDelete: _deleteHistoryItem,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ViewingHistoryPanel extends StatelessWidget {
  const _ViewingHistoryPanel({
    required this.historyFuture,
    required this.deletingHistoryId,
    required this.onOpen,
    required this.onDelete,
  });

  final Future<List<ViewingHistoryItemModel>> historyFuture;
  final int? deletingHistoryId;
  final ValueChanged<ViewingHistoryItemModel> onOpen;
  final ValueChanged<ViewingHistoryItemModel> onDelete;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Viewing history',
      child: FutureBuilder<List<ViewingHistoryItemModel>>(
        future: historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return const Text('Could not load viewing history.');
          }

          final history = _oneEntryPerMovie(snapshot.data ?? const []);

          if (history.isEmpty) {
            return const _EmptyHistoryState();
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 760
                  ? (constraints.maxWidth - 16) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: history
                    .map(
                      (item) => SizedBox(
                        width: width,
                        child: _HistoryMovieCard(
                          item: item,
                          deleting: deletingHistoryId == item.historyId,
                          onOpen: () => onOpen(item),
                          onDelete: () => onDelete(item),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          );
        },
      ),
    );
  }

  List<ViewingHistoryItemModel> _oneEntryPerMovie(
    List<ViewingHistoryItemModel> history,
  ) {
    final unique = <String, ViewingHistoryItemModel>{};

    // The API now sends de-duplicated data. This is a UI safety net for old
    // cached or delayed responses: first item is the newest one.
    for (final item in history) {
      unique.putIfAbsent(item.movie.imdbId, () => item);
    }

    return unique.values.toList();
  }
}

class _HistoryMovieCard extends StatelessWidget {
  const _HistoryMovieCard({
    required this.item,
    required this.deleting,
    required this.onOpen,
    required this.onDelete,
  });

  final ViewingHistoryItemModel item;
  final bool deleting;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  String _formatDuration(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final minutes = safe ~/ 60;
    final remainingSeconds = safe % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final posterUrl = resolvePosterUrl(item.movie.posterUrl);
    final duration = item.durationSeconds ?? 0;
    final rawProgress = duration > 0
        ? item.positionSeconds / duration
        : item.completed
            ? 1.0
            : 0.0;
    final progress = rawProgress.clamp(0.0, 1.0).toDouble();
    final status = item.completed
        ? 'Watched in full'
        : 'Continue from ${_formatDuration(item.positionSeconds)}';
    final date = MaterialLocalizations.of(context)
        .formatShortDate(item.lastWatchedAtUtc.toLocal());

    return Material(
      color: const Color(0xFF191923),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 76,
                  height: 108,
                  child: posterUrl == null
                      ? const _HistoryPosterPlaceholder()
                      : Image.network(
                          posterUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const _HistoryPosterPlaceholder(),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: SizedBox(
                  height: 108,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.movie.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        [
                          if (item.movie.year != null) item.movie.year!,
                          status,
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: item.completed
                              ? Colors.white60
                              : const Color(0xFFFF7654),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          minHeight: 6,
                          value: progress,
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFFE44B2E),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.completed
                            ? 'Finished in full • $date'
                            : '${_formatDuration(item.positionSeconds)}'
                                '${duration > 0 ? ' / ${_formatDuration(duration)}' : ''}'
                                ' • $date',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Remove from history',
                    onPressed: deleting ? null : onDelete,
                    icon: Icon(
                      deleting
                          ? Icons.hourglass_top_rounded
                          : Icons.delete_outline_rounded,
                    ),
                  ),
                  IconButton.filled(
                    tooltip: item.completed ? 'Watch again' : 'Resume movie',
                    onPressed: onOpen,
                    icon: Icon(
                      item.completed
                          ? Icons.replay_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryPosterPlaceholder extends StatelessWidget {
  const _HistoryPosterPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF252532),
      child: const Center(
        child: Icon(
          Icons.movie_creation_outlined,
          color: Colors.white38,
          size: 34,
        ),
      ),
    );
  }
}

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.035),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.history_toggle_off_rounded,
            size: 42,
            color: Colors.white38,
          ),
          SizedBox(height: 10),
          Text(
            'No viewing history yet',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Movies you watch and finish will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}
