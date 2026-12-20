import 'dart:async';
import 'package:flutter/material.dart';

/// Video owns the entire viewport; controls never reserve space beside it.
class FullscreenPlayerView extends StatefulWidget {
  const FullscreenPlayerView({
    super.key,
    required this.video,
    required this.controls,
    required this.aspectRatio,
    required this.isPlaying,
  });

  final Widget video;
  final Widget controls;
  final double aspectRatio;
  final bool isPlaying;

  @override
  State<FullscreenPlayerView> createState() => _FullscreenPlayerViewState();
}

class _FullscreenPlayerViewState extends State<FullscreenPlayerView> {
  Timer? _hideTimer;
  bool _controlsVisible = true;
  bool _fillScreen = true;

  @override
  void initState() {
    super.initState();
    _scheduleHide();
  }

  @override
  void didUpdateWidget(FullscreenPlayerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying) {
      _controlsVisible = true;
      _scheduleHide();
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (!widget.isPlaying) return;
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _controlsVisible = false);
    });
  }

  void _showControls() {
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = widget.aspectRatio > 0 ? widget.aspectRatio : 16 / 9;
    return MouseRegion(
      onHover: (_) => _showControls(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() => _controlsVisible = !_controlsVisible);
              _scheduleHide();
            },
            child: ClipRect(
              child: FittedBox(
                key: const ValueKey('fullscreen-video'),
                fit: _fillScreen ? BoxFit.cover : BoxFit.contain,
                child: SizedBox(
                  width: 1000 * ratio,
                  height: 1000,
                  child: widget.video,
                ),
              ),
            ),
          ),
          if (_controlsVisible)
            SafeArea(
              minimum: const EdgeInsets.all(8),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton.filledTonal(
                      tooltip: _fillScreen ? 'Fit entire video' : 'Fill screen',
                      onPressed: () {
                        setState(() => _fillScreen = !_fillScreen);
                        _scheduleHide();
                      },
                      icon: Icon(
                        _fillScreen ? Icons.fit_screen : Icons.crop_free,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Listener(
                      onPointerDown: (_) => _hideTimer?.cancel(),
                      onPointerUp: (_) => _scheduleHide(),
                      onPointerCancel: (_) => _scheduleHide(),
                      child: widget.controls,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
