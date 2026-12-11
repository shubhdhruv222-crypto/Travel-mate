import 'dart:async';
import 'package:travel_mate/main.dart';
import 'package:travel_mate/core/router/app_router.dart';
import 'package:travel_mate/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:travel_mate/features/auth/domain/models/user_model.dart';
import 'support/fake_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/features/admin/data/admin_repository.dart';
import 'package:travel_mate/features/admin/domain/admin_work.dart';
import 'package:travel_mate/features/admin/presentation/admin_screen.dart';

// In-memory UI-test references; no Firebase SDK transport is instantiated.
// ignore: subtype_of_sealed_class
class TestReference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  TestReference(this.path);
  @override
  final String path;
  @override
  String get id => path.split('/').last;
  @override
  CollectionReference<Map<String, dynamic>> get parent => TestCollection(
    path.split('/').take(path.split('/').length - 1).join('/'),
  );
}

// ignore: subtype_of_sealed_class
class TestCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  TestCollection(this.path);
  @override
  final String path;
  @override
  String get id => path.split('/').last;
  @override
  DocumentReference<Map<String, dynamic>>? get parent => path.contains('/')
      ? TestReference(path.substring(0, path.lastIndexOf('/')))
      : null;
}

AdminRecord row(String path, Map<String, dynamic> data) =>
    AdminRecord(TestReference(path), data);

class WorkRepository extends Fake implements AdminRepository {
  List<AdminRecord> changed = [];
  bool? published;
  @override
  Future<int> setPublished(List<AdminRecord> records, bool value) async {
    changed = records;
    published = value;
    return records.length;
  }
}

final places = [
  row('destinations/z', {
    'name': 'Zulu',
    'country': 'India',
    'active': true,
    'budgetPerDay': 100,
    'budgetCurrency': 'USD',
    'rating': 4.5,
    'categories': ['river'],
  }),
  row('destinations/a', {
    'name': 'Alpha',
    'country': 'India',
    'active': false,
    'budgetPerDay': 1500,
    'budgetCurrency': 'INR',
    'rating': 4.9,
    'categories': ['mountains'],
  }),
  row('destinations/m', {
    'name': 'Missing budget',
    'country': 'India',
    'active': false,
    'rating': 4.0,
    'categories': ['beach'],
  }),
];
void main() {
  test(
    'admin catalogue combines search and publication filters and sorts converted prices',
    () {
      expect(
        filterAdminRecords(
          places,
          section: 'destinations',
          query: ' ALPHA ',
          status: 'inactive',
        ).single.id,
        'a',
      );
      expect(
        filterAdminRecords(
          places,
          section: 'destinations',
          status: 'published',
        ).single.id,
        'z',
      );
      expect(
        filterAdminRecords(
          places,
          section: 'destinations',
          sort: 'priceLow',
        ).map((r) => r.id),
        ['a', 'z', 'm'],
      );
      expect(
        filterAdminRecords(
          places,
          section: 'destinations',
          sort: 'priceHigh',
        ).map((r) => r.id),
        ['z', 'a', 'm'],
      );
      expect(
        filterAdminRecords(
          places,
          section: 'destinations',
          sort: 'rating',
        ).first.id,
        'a',
      );
    },
  );
  test(
    'work queue excludes resolved bookings and puts earliest departures first',
    () {
      final requests = [
        row('users/u/bookings/later', {
          'status': 'requested',
          'departureDate': Timestamp.fromDate(DateTime(2027, 4, 2)),
        }),
        row('users/u/bookings/first', {
          'status': 'requested',
          'departureDate': Timestamp.fromDate(DateTime(2027, 1, 1)),
        }),
        row('users/u/bookings/done', {
          'status': 'approved',
          'departureDate': Timestamp.fromDate(DateTime(2026, 12, 1)),
        }),
      ];
      expect(pendingAdminBookings(requests).map((r) => r.id), [
        'first',
        'later',
      ]);
    },
  );
  testWidgets(
    'opening admin shows pending work, and Review bookings opens the correct filter',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final bookings = [
        row('users/u1/bookings/waiting', {
          'packageTitle': 'Needs review',
          'destination': 'India',
          'status': 'requested',
          'travelers': 2,
          'totalPrice': 5000,
          'currency': 'INR',
          'departureDate': Timestamp.fromDate(DateTime(2027, 1, 1)),
        }),
        row('users/u1/bookings/done', {
          'packageTitle': 'Reviewed already',
          'destination': 'India',
          'status': 'approved',
          'travelers': 1,
          'totalPrice': 2500,
          'currency': 'INR',
        }),
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminAccessProvider.overrideWith((ref) => Stream.value(true)),
            adminRecordsProvider.overrideWith(
              (ref, section) => Stream.value(
                section == 'bookings'
                    ? bookings
                    : section == 'destinations'
                    ? places
                    : [],
              ),
            ),
          ],
          child: const MaterialApp(home: AdminScreen()),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Your admin work'), findsOneWidget);
      expect(find.textContaining('1 booking request needs'), findsOneWidget);
      await tester.tap(find.text('Review bookings'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Needs review'), findsOneWidget);
      expect(find.text('Reviewed already'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'bulk archive operates only on explicitly selected catalogue rows',
    (tester) async {
      final repo = WorkRepository();
      tester.view.physicalSize = const Size(1400, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminAccessProvider.overrideWith((ref) => Stream.value(true)),
            adminRecordsProvider.overrideWith(
              (ref, section) =>
                  Stream.value(section == 'destinations' ? places : []),
            ),
            adminRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: AdminScreen(initialSection: 'destinations'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Published').first);
      await tester.pump();
      await tester.tap(find.text('Select visible'));
      await tester.pump();
      await tester.tap(find.text('Archive selected'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(repo.published, false);
      expect(repo.changed.map((r) => r.id), ['z']);
      expect(tester.takeException(), isNull);
    },
  );
  for (final width in [390.0, 1400.0]) {
    testWidgets('admin work dashboard fits width $width with enlarged text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminAccessProvider.overrideWith((ref) => Stream.value(true)),
            adminRecordsProvider.overrideWith(
              (ref, section) => Stream.value([]),
            ),
          ],
          child: MaterialApp(
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(
                c,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const AdminScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'admin login and session restoration open the admin work dashboard',
    (tester) async {
      final auth = FakeAuth()
        ..user = const UserModel(uid: 'admin-user', email: 'admin@gmail.com');
      final role = StreamController<bool>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            adminAccessProvider.overrideWith((ref) => role.stream),
            adminRecordsProvider.overrideWith(
              (ref, section) => Stream.value([]),
            ),
          ],
          child: const TravelMateApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2300));
      role.add(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(find.text('Your admin work'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TravelMateApp)),
      );
      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/admin',
      );
      await tester.pumpWidget(const SizedBox());
      unawaited(role.close());
    },
  );
}
