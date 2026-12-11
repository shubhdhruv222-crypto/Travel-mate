import 'dart:async';
import 'package:flutter/services.dart';
import 'package:travel_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/core/router/app_router.dart';
import 'package:travel_mate/core/router/app_navigation.dart';
import 'package:travel_mate/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:travel_mate/features/auth/domain/models/user_model.dart';
import 'package:travel_mate/features/home/domain/models/destination_model.dart';
import 'package:travel_mate/features/navigation/presentation/screens/main_navigation_screen.dart';
import 'package:travel_mate/features/profile/data/profile_repository.dart';
import 'package:travel_mate/features/travel/data/travel_repository.dart';
import 'package:travel_mate/features/travel/data/visited_repository.dart';
import 'package:travel_mate/features/travel/presentation/destination_details_screen.dart';
import 'package:travel_mate/features/planner/data/planner_repository.dart';
import 'package:travel_mate/main.dart';
import 'support/fake_auth.dart';

const place = DestinationModel(
  id: 'bali',
  name: 'Bali',
  country: 'Indonesia',
  imageUrl: '',
  rating: 4.8,
  reviewCount: 20,
);

Future<ProviderContainer> launch(
  WidgetTester tester, {
  String? location,
  Stream<UserModel?>? session,
}) async {
  final auth = FakeAuth()
    ..user = const UserModel(uid: 'u1', email: 'a@example.com');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        if (session != null)
          authStateChangesProvider.overrideWith((ref) => session),
        profileProvider.overrideWith(
          (ref) => Stream.value(const UserProfile(displayName: 'Traveller')),
        ),
        destinationsProvider.overrideWith((ref) => Stream.value([place])),
        packagesProvider.overrideWith((ref) => Stream.value([])),
        wishlistProvider.overrideWith((ref) => Stream.value(<String>{})),
        visitedProvider.overrideWith((ref) => Stream.value([])),
        itinerariesProvider.overrideWith((ref) => Stream.value([])),
        bookingsProvider.overrideWith((ref) => Stream.value([])),
      ],
      child: const TravelMateApp(),
    ),
  );
  if (location != null) await browserVisit(tester, location);
  await tester.pump(const Duration(milliseconds: 2200));
  await settleNavigation(tester);
  return ProviderScope.containerOf(tester.element(find.byType(TravelMateApp)));
}

Future<void> browserVisit(WidgetTester tester, String location) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(TravelMateApp)),
  );
  await container
      .read(appRouterProvider)
      .routeInformationProvider
      .didPushRouteInformation(RouteInformation(uri: Uri.parse(location)));
  await settleNavigation(tester);
}

// Network-image placeholders may keep animating in widget tests.
Future<void> settleNavigation(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
}

void main() {
  testWidgets(
    'Refreshing a protected detail URL survives delayed session restoration',
    (tester) async {
      final session = StreamController<UserModel?>();
      addTearDown(session.close);
      final container = await launch(
        tester,
        location: '/home/destinations/bali',
        session: session.stream,
      );
      final router = container.read(appRouterProvider);
      expect(
        router.routeInformationProvider.value.uri.queryParameters['continue'],
        '/home/destinations/bali',
      );
      session.add(const UserModel(uid: 'u1', email: 'a@example.com'));
      await settleNavigation(tester);
      expect(
        router.routeInformationProvider.value.uri.path,
        '/home/destinations/bali',
      );
      expect(find.byType(DestinationDetailsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Tabs update URLs and browser Back/Forward restore the selected tab and state',
    (tester) async {
      final history = <Map<dynamic, dynamic>>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        (call) async {
          if (call.method == 'routeInformationUpdated') {
            history.add(call.arguments as Map<dynamic, dynamic>);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.navigation,
          null,
        ),
      );
      final container = await launch(tester);
      final router = container.read(appRouterProvider);
      expect(
        history.where((entry) => entry['uri'] == '/home').last['replace'],
        isTrue,
      );
      final initialState = tester.state(find.byType(MainNavigationScreen));
      await tester.tap(find.byIcon(Icons.explore_outlined).last);
      await settleNavigation(tester);
      expect(
        router.routeInformationProvider.value.uri.toString(),
        '/home?tab=explore',
      );
      expect(
        history
            .where((entry) => entry['uri'] == '/home?tab=explore')
            .last['replace'],
        isFalse,
      );
      await tester.tap(find.byIcon(Icons.person_outline_rounded).last);
      await settleNavigation(tester);
      expect(
        router.routeInformationProvider.value.uri.toString(),
        '/home?tab=profile',
      );
      await browserVisit(tester, '/home?tab=explore');
      expect(
        tester
            .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
            .currentIndex,
        1,
      );
      await browserVisit(tester, '/home?tab=profile');
      expect(
        tester
            .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
            .currentIndex,
        4,
      );
      expect(
        tester.state(find.byType(MainNavigationScreen)),
        same(initialState),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Destination push, Back and Forward restore the screen from its URL',
    (tester) async {
      final container = await launch(tester);
      final router = container.read(appRouterProvider);
      final context = tester.element(find.byType(MainNavigationScreen));
      pushAppScreen<void>(
        context,
        const DestinationDetailsScreen(place: place),
      );
      await settleNavigation(tester);
      expect(
        router.routeInformationProvider.value.uri.path,
        '/home/destinations/bali',
      );
      expect(find.byType(DestinationDetailsScreen), findsOneWidget);
      router.pop();
      await settleNavigation(tester);
      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.byType(DestinationDetailsScreen), findsNothing);
      await browserVisit(tester, '/home/destinations/bali');
      expect(find.byType(DestinationDetailsScreen), findsOneWidget);
      expect(
        tester
            .widget<DestinationDetailsScreen>(
              find.byType(DestinationDetailsScreen),
            )
            .place
            .id,
        'bali',
      );
      await browserVisit(tester, '/home');
      expect(find.byType(DestinationDetailsScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
