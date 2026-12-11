import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/router/app_router.dart';
import '../providers/auth_provider.dart';
import '../../../admin/data/admin_repository.dart';

/// Keeps branding visible while Firebase restores the current session.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _brandTimer;
  Timer? _timeoutTimer;
  bool _ready = false;
  bool _timedOut = false;
  bool _navigationScheduled = false;

  @override
  void initState() {
    super.initState();
    _brandTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _ready = true);
    });
    _startTimeout();
  }

  void _startTimeout() {
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(const Duration(seconds: 12), () {
      if (mounted &&
          (ref.read(authStateChangesProvider).isLoading ||
              (ref.read(authStateChangesProvider).valueOrNull != null &&
                  ref.read(adminAccessProvider).isLoading))) {
        setState(() => _timedOut = true);
      }
    });
  }

  void _retry() {
    setState(() => _timedOut = false);
    ref.invalidate(authStateChangesProvider);
    ref.invalidate(adminAccessProvider);
    _startTimeout();
  }

  @override
  void dispose() {
    _brandTimer?.cancel();
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authStateChangesProvider);
    if (_ready &&
        !session.isLoading &&
        !session.hasError &&
        !(session.valueOrNull != null &&
            ref.watch(adminAccessProvider).isLoading) &&
        !_navigationScheduled) {
      _navigationScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // A refresh may restart session restoration between build and this frame.
        final current = ref.read(authStateChangesProvider);
        if (current.isLoading ||
            current.hasError ||
            (current.valueOrNull != null &&
                ref.read(adminAccessProvider).isLoading)) {
          setState(() => _navigationScheduled = false);
          return;
        }
        final requested = GoRouterState.of(
          context,
        ).uri.queryParameters['continue'];
        final uri = requested == null ? null : Uri.tryParse(requested);
        final destination = current.valueOrNull == null
            ? AppRoutes.login
            : uri != null &&
                  !uri.hasScheme &&
                  !uri.hasAuthority &&
                  (uri.path == '/admin' ||
                      uri.path == AppRoutes.home ||
                      uri.path.startsWith('${AppRoutes.home}/'))
            ? uri.toString()
            : ref.read(adminAccessProvider).valueOrNull == true
            ? '/admin'
            : AppRoutes.home;
        // Startup is transient and should not be a browser Back destination.
        Router.neglect(context, () => context.go(destination));
      });
    }
    final scheme = Theme.of(context).colorScheme;
    final failed =
        session.hasError ||
        (_timedOut &&
            (session.isLoading ||
                (session.valueOrNull != null &&
                    ref.watch(adminAccessProvider).isLoading)));
    return Scaffold(
      backgroundColor: scheme.primary,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radiusXxl),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .2),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.flight_takeoff_rounded,
                    color: scheme.primary,
                    size: 52,
                  ),
                ),
                const SizedBox(height: AppSizes.xl),
                Text(
                  AppStrings.appName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: scheme.onPrimary,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: AppSizes.xs),
                Text(
                  AppStrings.tagline,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: scheme.onPrimary.withValues(alpha: .8),
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: AppSizes.huge),
                if (failed) ...[
                  Text(
                    'Could not restore your session. Please try again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onPrimary),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _retry,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.surface,
                      foregroundColor: scheme.onSurface,
                    ),
                    child: const Text('Retry'),
                  ),
                ] else
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: scheme.onPrimary.withValues(alpha: .7),
                      strokeWidth: 2.5,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
