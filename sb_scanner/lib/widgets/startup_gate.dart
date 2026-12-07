import 'dart:async';

import 'package:flutter/material.dart';

/// Shows [splash] until [initialize] finishes and [minimumDisplay] elapses,
/// then cross-fades into [child].
///
/// Startup failures never block the app: the destination screens already
/// surface offline/error states (for example the offline notice card).
class StartupGate extends StatefulWidget {
  const StartupGate({
    super.key,
    required this.initialize,
    required this.splash,
    required this.child,
    this.minimumDisplay = const Duration(milliseconds: 1400),
    this.transitionDuration = const Duration(milliseconds: 420),
  });

  final Future<void> Function() initialize;
  final Widget splash;
  final Widget child;
  final Duration minimumDisplay;
  final Duration transitionDuration;

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  Timer? _minimumTimer;
  bool _minimumElapsed = false;
  bool _startupDone = false;

  bool get _ready => _minimumElapsed && _startupDone;

  @override
  void initState() {
    super.initState();
    _minimumTimer = Timer(widget.minimumDisplay, () {
      if (!mounted) return;
      setState(() => _minimumElapsed = true);
    });
    _runStartup();
  }

  Future<void> _runStartup() async {
    try {
      await widget.initialize();
    } catch (_) {
      // The destination screen shows the relevant offline/error state.
    }
    if (!mounted) return;
    setState(() => _startupDone = true);
  }

  @override
  void dispose() {
    _minimumTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: widget.transitionDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
            child: child,
          ),
        );
      },
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          fit: StackFit.expand,
          children: [...previousChildren, ?currentChild],
        );
      },
      child: _ready
          ? KeyedSubtree(
              key: const ValueKey<String>('startup-app'),
              child: widget.child,
            )
          : KeyedSubtree(
              key: const ValueKey<String>('startup-splash'),
              child: widget.splash,
            ),
    );
  }
}
