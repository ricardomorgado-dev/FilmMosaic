import 'dart:async';

import 'package:flutter/material.dart';

class InactivityLogoutWrapper extends StatefulWidget {
  const InactivityLogoutWrapper({
    super.key,
    required this.child,
    required this.isAuthenticated,
    required this.onInactive,
    this.timeout = const Duration(minutes: 20),
  });

  final Widget child;
  final bool isAuthenticated;
  final Future<void> Function() onInactive;
  final Duration timeout;

  @override
  State<InactivityLogoutWrapper> createState() => _InactivityLogoutWrapperState();
}

class _InactivityLogoutWrapperState extends State<InactivityLogoutWrapper> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _resetTimer();
  }

  @override
  void didUpdateWidget(covariant InactivityLogoutWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    _resetTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resetTimer() {
    _timer?.cancel();

    if (!widget.isAuthenticated) {
      return;
    }

    _timer = Timer(widget.timeout, () async {
      if (mounted && widget.isAuthenticated) {
        await widget.onInactive();
      }
    });
  }

  void _activityDetected([PointerEvent? _]) {
    _resetTimer();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _activityDetected,
      onPointerMove: _activityDetected,
      onPointerSignal: _activityDetected,
      child: widget.child,
    );
  }
}
