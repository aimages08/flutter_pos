import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/settings/settings_providers.dart';
import 'auth_provider.dart';

class SessionWrapper extends ConsumerStatefulWidget {
  final Widget child;
  const SessionWrapper({super.key, required this.child});

  @override
  ConsumerState<SessionWrapper> createState() => _SessionWrapperState();
}

class _SessionWrapperState extends ConsumerState<SessionWrapper> {
  Timer? _inactivityTimer;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _inactivityTimer?.cancel();

    final timeoutMins = ref.read(sessionTimeoutProvider);
    if (timeoutMins == 0) return; // 0 means "Never log out"

    _inactivityTimer = Timer(Duration(minutes: timeoutMins), () {
      final user = ref.read(authProvider);
      if (user != null) {
        ref.read(authProvider.notifier).logout();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Session expired due to inactivity.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    });
  }

  void _resetTimer() {
    if (ref.read(authProvider) != null) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // We use Listener and Focus to detect mouse, touch, and keyboard activity
    return Listener(
      onPointerDown: (_) => _resetTimer(),
      onPointerMove: (_) => _resetTimer(),
      onPointerSignal: (_) => _resetTimer(),
      child: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: (node, event) {
          _resetTimer();
          return KeyEventResult.ignored;
        },
        child: widget.child,
      ),
    );
  }
}
