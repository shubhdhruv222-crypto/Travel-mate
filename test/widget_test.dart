import 'package:travel_mate/features/auth/domain/models/user_model.dart';
import 'package:travel_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:travel_mate/features/navigation/presentation/screens/main_navigation_screen.dart';
import 'package:travel_mate/features/profile/data/profile_repository.dart';
import 'package:travel_mate/features/travel/data/travel_repository.dart';
import 'package:travel_mate/features/travel/data/visited_repository.dart';
import 'package:travel_mate/features/planner/data/planner_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:travel_mate/features/auth/presentation/screens/login_screen.dart';
import 'package:travel_mate/features/auth/presentation/screens/splash_screen.dart';
import 'package:travel_mate/main.dart';

import 'support/fake_auth.dart';

void main() {
  testWidgets('Splash opens login for a signed-out user', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())],
        child: const TravelMateApp(),
      ),
    );
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Signed-in session reaches Home after initial launch and refresh',
    (tester) async {
      for (var refresh = 0; refresh < 2; refresh++) {
        final auth = FakeAuth()
          ..user = const UserModel(uid: 'u1', email: 'a@example.com');
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(refresh),
            overrides: [
              authRepositoryProvider.overrideWithValue(auth),
              profileProvider.overrideWith(
                (ref) =>
                    Stream.value(const UserProfile(displayName: 'Traveller')),
              ),
              destinationsProvider.overrideWith((ref) => Stream.value([])),
              packagesProvider.overrideWith((ref) => Stream.value([])),
              wishlistProvider.overrideWith((ref) => Stream.value(<String>{})),
              visitedProvider.overrideWith((ref) => Stream.value([])),
              itinerariesProvider.overrideWith((ref) => Stream.value([])),
              bookingsProvider.overrideWith((ref) => Stream.value([])),
            ],
            child: const TravelMateApp(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 2200));
        await tester.pumpAndSettle();
        expect(find.byType(MainNavigationScreen), findsOneWidget);
        expect(find.byType(SplashScreen), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets('Disposing splash before its delay does not navigate', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(FakeAuth())],
        child: const TravelMateApp(),
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });
  testWidgets('Navigation fits a narrow phone for every tab', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(
            const UserModel(uid: 'u1', email: 'a@example.com'),
          ),
          profileProvider.overrideWith(
            (ref) => Stream.value(const UserProfile(displayName: 'Traveller')),
          ),
          destinationsProvider.overrideWith((ref) => Stream.value([])),
          packagesProvider.overrideWith((ref) => Stream.value([])),
          wishlistProvider.overrideWith((ref) => Stream.value(<String>{})),
          visitedProvider.overrideWith((ref) => Stream.value([])),
          itinerariesProvider.overrideWith((ref) => Stream.value([])),
          bookingsProvider.overrideWith((ref) => Stream.value([])),
        ],
        child: const MaterialApp(home: MainNavigationScreen()),
      ),
    );
    await tester.pumpAndSettle();
    for (final icon in [
      Icons.explore_outlined,
      Icons.route_outlined,
      Icons.book_online_outlined,
      Icons.person_outline_rounded,
      Icons.home_outlined,
    ]) {
      await tester.tap(find.byIcon(icon).last);
      await tester.pumpAndSettle();
      if (icon == Icons.route_outlined) {
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(
          tester.getSize(find.byType(FloatingActionButton)).width,
          lessThan(250),
        );
      }
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
