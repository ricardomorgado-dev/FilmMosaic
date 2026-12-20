import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../config/api_config.dart';
import '../models/movie_models.dart';
import '../services/api_client.dart';
import '../services/viewing_service.dart';
import '../services/player_fullscreen.dart';
import '../widgets/fullscreen_player_view.dart';

class WatchScreen extends StatefulWidget {
  const WatchScreen({super.key, required this.movie, this.viewingService});

  final Movie movie;
  final ViewingService? viewingService;

  @override
  State<WatchScreen> createState() => _WatchScreenState();
}

class _WatchScreenState extends State<WatchScreen> {
  VideoPlayerController? _controller;
  late final PlayerFullscreen _fullscreen;
  bool _isFullscreen = false;
  bool _changingFullscreen = false;
  Timer? _progressTimer;
  Timer? _uiRefreshTimer;

  int? _historyId;
  bool _loading = true;
  bool _savingProgress = false;

  // Completion is kept locally so a periodic "in progress" update cannot
  // overwrite the final completed update when the movie reaches its end.
  bool _hasCompleted = false;
  bool _completionPending = false;

  String? _error;
  double _volume = 0.85;

  List<VideoStreamSource> _sources = const [];
  String _sourceMode = 'Auto';
  VideoStreamSource? _selectedSource;

  @override
  void initState() {
    super.initState();
    _fullscreen = PlayerFullscreen((enabled) {
      if (mounted) setState(() => _isFullscreen = enabled);
    });

    // MediaQuery is used for Auto quality, so wait until the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authorizeLoadAndPrepare();
    });
  }

  @override
  void dispose() {
    _fullscreen.dispose();
    _progressTimer?.cancel();
    _uiRefreshTimer?.cancel();

    // Do not overwrite a completed movie with completed:false while leaving
    // the viewer after it reached the end.
    _saveProgress(completed: _hasCompleted || _completionPending);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _authorizeLoadAndPrepare() async {
    final viewingService = widget.viewingService;

    if (viewingService == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error =
              'Viewing service is not wired. Playback cannot be authorized.';
        });
      }
      return;
    }

    try {
      // Check that a real local source exists before creating a viewing-history
      // item or starting the player. This avoids recording a view for a title
      // that has no uploaded MP4 file.
      final sources = await viewingService.getAvailableSources(
        widget.movie.imdbId,
      );

      if (sources.isEmpty) {
        throw StateError('No local video is available for this title.');
      }

      // The backend checks the subscription on both calls.
      final viewing = await viewingService.startViewing(widget.movie.imdbId);

      if (!mounted) return;

      _historyId = viewing.historyId;
      _sources = sources;

      final autoSource = _pickAutoSource(sources);

      // The backend returns the last unfinished position for this user/movie.
      // A history-card click therefore opens the viewer at the saved point.
      await _loadSource(
        autoSource,
        preservePosition: Duration(seconds: viewing.resumePositionSeconds),
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = _friendlyStreamError(e.message);
        });
      }
    } on StateError catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error =
              'The video stream could not be prepared. Please try again later.';
        });
      }
    }
  }

  String _friendlyStreamError(String message) {
    final normalized = message.toLowerCase();

    if (normalized.contains('no local video') ||
        normalized.contains('no local mp4') ||
        normalized.contains('no video file')) {
      return 'This title is in the catalog, but no video has been uploaded for it yet.';
    }

    return message;
  }

  VideoStreamSource _pickAutoSource(List<VideoStreamSource> sources) {
    final width = MediaQuery.sizeOf(context).width;
    final targetPixels = width >= 1200
        ? 1080
        : width >= 760
        ? 720
        : 480;

    final qualitySources = sources.where((source) => source.pixels > 0).toList()
      ..sort((a, b) => a.pixels.compareTo(b.pixels));

    if (qualitySources.isEmpty) {
      return sources.first;
    }

    final notAboveTarget = qualitySources
        .where((source) => source.pixels <= targetPixels)
        .toList();

    return notAboveTarget.isNotEmpty
        ? notAboveTarget.last
        : qualitySources.first;
  }

  String _absoluteUrl(VideoStreamSource source) {
    final relative = source.relativeUrl.startsWith('/')
        ? source.relativeUrl
        : '/${source.relativeUrl}';

    return '${ApiConfig.baseUrl}$relative';
  }

  Future<void> _loadSource(
    VideoStreamSource source, {
    required Duration preservePosition,
  }) async {
    final previous = _controller;
    final shouldResume = previous?.value.isPlaying ?? false;

    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    final next = VideoPlayerController.networkUrl(
      Uri.parse(_absoluteUrl(source)),
    );

    try {
      await next.initialize();
      await next.setVolume(_volume);

      final safePosition = preservePosition > next.value.duration
          ? next.value.duration
          : preservePosition;

      if (safePosition > Duration.zero) {
        await next.seekTo(safePosition);
      }

      if (shouldResume) {
        await next.play();
      }

      await previous?.dispose();

      if (!mounted) {
        await next.dispose();
        return;
      }

      _controller = next;
      _selectedSource = source;

      _progressTimer ??= Timer.periodic(
        const Duration(seconds: 10),
        (_) => _saveProgress(completed: false),
      );

      // VideoPlayerController updates its internal position during playback,
      // but Flutter does not rebuild this screen automatically. Refresh the
      // controls four times per second so the elapsed time and seek bar move
      // smoothly without rebuilding on every decoded video frame.
      _uiRefreshTimer ??= Timer.periodic(const Duration(milliseconds: 250), (
        _,
      ) {
        final activeController = _controller;

        if (!mounted ||
            activeController == null ||
            !activeController.value.isInitialized) {
          return;
        }

        if (_isAtEnd(activeController.value) && !_hasCompleted) {
          _hasCompleted = true;
          _completionPending = true;
          _saveProgress(completed: true);
        }

        setState(() {});
      });

      next.addListener(_onPlayerChanged);

      setState(() {
        _loading = false;
      });
    } catch (_) {
      await next.dispose();

      if (mounted) {
        setState(() {
          _loading = false;
          _error =
              'The ${source.quality} stream could not be played. Use an MP4 encoded with H.264 video and AAC audio, or choose another available quality.';
        });
      }
    }
  }

  bool _isAtEnd(VideoPlayerValue value) {
    if (!value.isInitialized || value.duration.inSeconds <= 0) {
      return false;
    }

    // Web video can stop a fraction of a second before position == duration.
    // Treat the final two seconds as completed so the movie reliably leaves
    // Continue watching when playback reaches its natural end.
    final completionThreshold = value.duration - const Duration(seconds: 2);

    return value.position >= completionThreshold;
  }

  void _onPlayerChanged() {
    if (!mounted) return;

    final value = _controller?.value;

    if (value == null) return;

    if (value.hasError) {
      setState(() {
        _error = value.errorDescription ?? 'Video playback error.';
      });
      return;
    }

    if (_isAtEnd(value) && !_hasCompleted) {
      _hasCompleted = true;
      _completionPending = true;

      // A periodic update may be in flight at this exact moment. _saveProgress
      // queues the completed update until that request is finished.
      _saveProgress(completed: true);

      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _changeQuality(String mode) async {
    if (_loading) return;

    final oldController = _controller;
    final oldPosition = oldController?.value.position ?? Duration.zero;

    final source = mode == 'Auto'
        ? _pickAutoSource(_sources)
        : _sources.firstWhere((item) => item.quality == mode);

    setState(() {
      _sourceMode = mode;
    });

    await _loadSource(source, preservePosition: oldPosition);
  }

  Future<void> _saveProgress({required bool completed}) async {
    final service = widget.viewingService;
    final historyId = _historyId;
    final controller = _controller;

    if (completed) {
      _completionPending = true;
    }

    if (service == null ||
        historyId == null ||
        controller == null ||
        !controller.value.isInitialized) {
      return;
    }

    // A 10-second progress update can overlap with the end-of-film update.
    // Leave the completed update queued instead of losing it.
    if (_savingProgress) {
      return;
    }

    _savingProgress = true;

    final value = controller.value;
    final shouldMarkCompleted =
        completed || _completionPending || _hasCompleted || _isAtEnd(value);

    // When a movie completes, send the full duration so the backend can
    // confirm completion even if the browser reports a slightly early position.
    final positionSeconds = shouldMarkCompleted
        ? value.duration.inSeconds
        : value.position.inSeconds;

    try {
      await service.updateProgress(
        historyId: historyId,
        positionSeconds: positionSeconds,
        durationSeconds: value.duration.inSeconds,
        completed: shouldMarkCompleted,
      );

      if (shouldMarkCompleted) {
        _hasCompleted = true;
        _completionPending = false;
      }
    } catch (_) {
      // Keep the completion queued. A future timer tick can retry it.
    } finally {
      _savingProgress = false;

      // If an ordinary save was in progress when playback finished, immediately
      // send the queued completed save after the first request finishes.
      if (_completionPending && !_hasCompleted) {
        _saveProgress(completed: true);
      }
    }
  }

  Future<void> _toggleFullscreen() async {
    if (_changingFullscreen) return;
    _changingFullscreen = true;
    try {
      await _fullscreen.setEnabled(!_isFullscreen);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fullscreen is unavailable on this device.'),
          ),
        );
      }
    } finally {
      _changingFullscreen = false;
    }
  }

  Future<void> _togglePlay() async {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) return;

    if (controller.value.isPlaying) {
      await controller.pause();
      await _saveProgress(
        completed: _hasCompleted || _isAtEnd(controller.value),
      );
    } else {
      await controller.play();
    }

    if (mounted) setState(() {});
  }

  Future<void> _stop() async {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) return;

    await controller.pause();
    await controller.seekTo(Duration.zero);
    await _saveProgress(completed: false);

    if (mounted) setState(() {});
  }

  String _format(Duration duration) {
    final total = duration.inSeconds;
    final minutes = total ~/ 60;
    final seconds = total % 60;

    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildControls(VideoPlayerController controller) {
    return _PlayerControls(
      controller: controller,
      volume: _volume,
      sources: _sources,
      sourceMode: _sourceMode,
      format: _format,
      isFullscreen: _isFullscreen,
      onToggleFullscreen: _toggleFullscreen,
      onTogglePlay: _togglePlay,
      onStop: _stop,
      onVolumeChanged: (value) {
        setState(() {
          _volume = value;
        });
        controller.setVolume(value);
      },
      onSeek: (value) {
        controller.seekTo(Duration(seconds: value.toInt()));
      },
      onSeekEnd: () => _saveProgress(completed: false),
      onQualityChanged: _changeQuality,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return PopScope(
      canPop: !_isFullscreen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isFullscreen) _toggleFullscreen();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: _isFullscreen
            ? null
            : AppBar(
                title: Text(widget.movie.title),
                backgroundColor: Colors.black,
              ),
        body:
            _isFullscreen &&
                _error == null &&
                !_loading &&
                controller != null &&
                controller.value.isInitialized
            ? FullscreenPlayerView(
                video: VideoPlayer(controller),
                controls: _buildControls(controller),
                aspectRatio: controller.value.aspectRatio,
                isPlaying: controller.value.isPlaying,
              )
            : Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _isFullscreen ? double.infinity : 1200,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(_isFullscreen ? 8 : 24),
                    child: _error != null
                        ? _PlaybackMessage(
                            title: widget.movie.title,
                            icon:
                                _error!.startsWith(
                                  'This title is in the catalog',
                                )
                                ? Icons.video_file_outlined
                                : Icons.lock_rounded,
                            message: _error!,
                          )
                        : _loading ||
                              controller == null ||
                              !controller.value.isInitialized
                        ? const Center(child: CircularProgressIndicator())
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Center(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(22),
                                    child: AspectRatio(
                                      aspectRatio:
                                          controller.value.aspectRatio == 0
                                          ? 16 / 9
                                          : controller.value.aspectRatio,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          VideoPlayer(controller),
                                          if (!controller.value.isPlaying)
                                            IconButton.filled(
                                              onPressed: _togglePlay,
                                              iconSize: 62,
                                              icon: const Icon(
                                                Icons.play_arrow_rounded,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildControls(controller),
                            ],
                          ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _PlayerControls extends StatelessWidget {
  const _PlayerControls({
    required this.controller,
    required this.volume,
    required this.sources,
    required this.sourceMode,
    required this.format,
    required this.isFullscreen,
    required this.onToggleFullscreen,
    required this.onTogglePlay,
    required this.onStop,
    required this.onVolumeChanged,
    required this.onSeek,
    required this.onSeekEnd,
    required this.onQualityChanged,
  });

  final VideoPlayerController controller;
  final double volume;
  final List<VideoStreamSource> sources;
  final String sourceMode;
  final String Function(Duration duration) format;
  final bool isFullscreen;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onTogglePlay;
  final VoidCallback onStop;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<double> onSeek;
  final VoidCallback onSeekEnd;
  final ValueChanged<String> onQualityChanged;

  @override
  Widget build(BuildContext context) {
    final value = controller.value;
    final duration = value.duration;
    final position = value.position;

    final qualityOptions = ['Auto', ...sources.map((source) => source.quality)];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isFullscreen ? const Color(0xB312121A) : const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(_formatSafe(position)),
              Expanded(
                child: Slider(
                  value: position.inSeconds
                      .clamp(0, duration.inSeconds)
                      .toDouble(),
                  min: 0,
                  max: duration.inSeconds <= 0
                      ? 1
                      : duration.inSeconds.toDouble(),
                  onChanged: onSeek,
                  onChangeEnd: (_) => onSeekEnd(),
                ),
              ),
              Text(_formatSafe(duration)),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: onTogglePlay,
                    icon: Icon(
                      value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                  IconButton(
                    onPressed: onStop,
                    icon: const Icon(Icons.stop_rounded),
                  ),
                  const Icon(Icons.volume_up_rounded),
                  SizedBox(
                    width: 140,
                    child: Slider(
                      value: volume,
                      min: 0,
                      max: 1,
                      onChanged: onVolumeChanged,
                    ),
                  ),
                ],
              ),
              IconButton(
                tooltip: isFullscreen ? 'Exit fullscreen' : 'Enter fullscreen',
                onPressed: onToggleFullscreen,
                icon: Icon(
                  isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                ),
              ),
              if (qualityOptions.length > 1)
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<String>(
                    value: sourceMode,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Quality',
                    ),
                    items: qualityOptions
                        .map(
                          (quality) => DropdownMenuItem(
                            value: quality,
                            child: Text(
                              quality == 'Auto' ? 'Auto' : quality,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) onQualityChanged(value);
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatSafe(Duration duration) => format(duration);
}

class _PlaybackMessage extends StatelessWidget {
  const _PlaybackMessage({
    required this.title,
    required this.icon,
    required this.message,
  });

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFFE50914), size: 70),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Back to catalog'),
          ),
        ],
      ),
    );
  }
}
