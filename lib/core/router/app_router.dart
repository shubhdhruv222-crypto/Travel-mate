import 'app_navigation.dart';
import '../../features/admin/data/admin_repository.dart';
import '../../features/admin/presentation/admin_screen.dart';
import 'travel_routes.dart';
// lib/core/router/app_router.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/repositories/firebase_auth_repository.dart';
import '../../features/auth/presentation/providers/auth_notifier.dart';
import '../../features/auth/presentation/providers/auth_state.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/navigation/presentation/screens/main_navigation_screen.dart';

// ── Route Names ───────────────────────────────────────────────────────────────
abstract final class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String signUp = '/sign-up';
  static const String home = '/home';
}

// ── Router Provider ───────────────────────────────────────────────────────────
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateChangesProvider, (_, next) => refresh.value++);
  ref.listen(authNotifierProvider, (_, next) => refresh.value++);
  ref.listen(adminAccessProvider, (_, next) => refresh.value++);
  GoRouter.optionURLReflectsImperativeAPIs = true;
  final router = GoRouter(
    refreshListenable: refresh,
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final authState = ref.read(authStateChangesProvider);
      final isAuthenticated =
          ref.read(authRepositoryProvider).currentUser != null;
      final isSplash = state.matchedLocation == AppRoutes.splash;
      final isAuthRoute =
          state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.signUp;

      // Let splash handle its own navigation
      if (isSplash) return null;
      if (authState.isLoading) {
        return Uri(
          path: AppRoutes.splash,
          queryParameters: {'continue': state.uri.toString()},
        ).toString();
      }
      // Signup updates the display name before leaving the auth screen.
      if (isAuthRoute && ref.read(authNotifierProvider) is AuthLoading) {
        return null;
      }

      // Redirect unauthenticated users to login
      if (!isAuthenticated && !isAuthRoute) return AppRoutes.login;

      // Redirect authenticated users away from auth screens
      if (isAuthenticated && isAuthRoute) {
        final admin = ref.read(adminAccessProvider);
        if (admin.isLoading) return null;
        return admin.valueOrNull == true ? '/admin' : AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/admin',
        builder: (context, state) => AdminScreen(
          initialSection: state.uri.queryParameters['section'] ?? 'overview',
        ),
      ),
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) =>
            _fadeTransitionPage(key: state.pageKey, child: const LoginScreen()),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        pageBuilder: (context, state) => _slideTransitionPage(
          key: state.pageKey,
          child: const SignUpScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (context, state) => _fadeTransitionPage(
          key: const ValueKey('main-navigation'),
          child: MainNavigationScreen(routeIndex: _tabIndex(state.uri)),
        ),
        routes: travelRoutes,
      ),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text('Page not found: ${state.error}'))),
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

// ── Custom Page Transitions ───────────────────────────────────────────────────
CustomTransitionPage<void> _fadeTransitionPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 350),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

CustomTransitionPage<void> _slideTransitionPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final tween = Tween(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeInOut));
      return SlideTransition(position: animation.drive(tween), child: child);
    },
  );
}

int _tabIndex(Uri uri) {
  final index = appTabs.indexOf(uri.queryParameters['tab'] ?? 'home');
  return index < 0 ? 0 : index;
}
