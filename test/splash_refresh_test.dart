import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:travel_mate/features/auth/domain/models/user_model.dart';
import 'package:travel_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:travel_mate/features/auth/presentation/screens/login_screen.dart';
import 'package:travel_mate/features/auth/presentation/screens/splash_screen.dart';
import 'package:travel_mate/main.dart';
import 'support/fake_auth.dart';

void main() {
  testWidgets(
    'Splash remains visible on reload and exits when delayed auth arrives',
    (tester) async {
      final session = StreamController<UserModel?>();
      addTearDown(session.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuth()),
            authStateChangesProvider.overrideWith((ref) => session.stream),
          ],
          child: const TravelMateApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      final reload = tester.binding.reassembleApplication();
      await tester.pump();
      await reload;
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SplashScreen),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
      expect(find.byIcon(Icons.flight_takeoff_rounded), findsOneWidget);
      session.add(null);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Stalled restoration offers Retry and recovers without a route loop',
    (tester) async {
      final stalled = StreamController<UserModel?>();
      addTearDown(stalled.close);
      var attempts = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuth()),
            authStateChangesProvider.overrideWith(
              (ref) => ++attempts == 1 ? stalled.stream : Stream.value(null),
            ),
          ],
          child: const TravelMateApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 13));
      expect(
        find.text('Could not restore your session. Please try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(attempts, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('A fresh app refresh replays splash and reaches login again', (
    tester,
  ) async {
    for (var refresh = 0; refresh < 2; refresh++) {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(refresh),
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
    }
  });
}
