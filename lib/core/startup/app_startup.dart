import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Draws before Firebase starts and keeps slow/failed initialization recoverable.
class AppStartup extends StatefulWidget {
  const AppStartup({
    super.key,
    required this.initialize,
    required this.child,
    this.timeout = const Duration(seconds: 25),
  });
  final Future<void> Function() initialize;
  final Widget child;
  final Duration timeout;
  @override
  State<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<AppStartup> {
  Future<void>? _pending;
  Timer? _timer;
  bool _ready = false;
  Object? _error;
  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _error = null;
    _timer?.cancel();
    _timer = Timer(widget.timeout, () {
      if (mounted && !_ready) {
        setState(() => _error = TimeoutException('Startup timed out'));
      }
    });
    // A timeout does not cancel Firebase. Reuse its pending operation on Retry.
    if (_pending != null) return;
    _pending = Future<void>.sync(widget.initialize);
    _pending!.then(
      (_) {
        _timer?.cancel();
        if (mounted) setState(() => _ready = true);
      },
      onError: (Object error, StackTrace stack) {
        _pending = null;
        _timer?.cancel();
        debugPrint('TravelMate initialization failed: $error');
        if (mounted) setState(() => _error = error);
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return widget.child;
    return MaterialApp(
      title: 'TravelMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // Loading must not create a Navigator or consume the browser deep link.
      builder: (context, child) {
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/branding/travelmate-logo.jpg',
                          width: 80,
                          height: 80,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'TravelMate',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 16),
                      if (_error == null) ...[
                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Getting your journey ready…',
                          textAlign: TextAlign.center,
                        ),
                      ] else ...[
                        Icon(
                          Icons.wifi_off_outlined,
                          color: scheme.primary,
                          size: 32,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _error is TimeoutException
                              ? 'Connecting is taking longer than expected. Check your internet connection and try again.'
                              : 'TravelMate could not start. Check your connection and try again.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: () => setState(_start),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
