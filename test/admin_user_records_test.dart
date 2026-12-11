import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/features/admin/data/admin_repository.dart';
import 'package:travel_mate/features/admin/presentation/admin_booking_card.dart';
import 'package:travel_mate/features/admin/presentation/admin_user_records.dart';
import 'admin_work_test.dart' show row;

class ReviewRepository extends Fake implements AdminRepository {
  String? path, decision;
  @override
  Future<void> reviewBooking(AdminRecord record, String status) async {
    path = record.reference.path;
    decision = status;
  }
}

void main() {
  final user = row('users/u1', {
    'displayName': 'Shubh',
    'email': 'traveler@example.com',
  });
  final destination = row('destinations/goa', {
    'name': 'Goa beaches',
    'country': 'India',
    'active': true,
    'budgetPerDay': 2500,
    'budgetCurrency': 'INR',
    'description': 'A coastal holiday.',
  });

  testWidgets(
    'wishlist resolves names and supports search and missing listings',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminAccessProvider.overrideWith((ref) => Stream.value(true)),
            adminRecordsProvider.overrideWith(
              (ref, section) => Stream.value([destination]),
            ),
            adminUserRecordsProvider.overrideWith(
              (ref, key) => Stream.value([
                row('users/u1/wishlist/goa', {'destinationId': 'goa'}),
                row('users/u1/wishlist/deleted', {'destinationId': 'deleted'}),
              ]),
            ),
          ],
          child: MaterialApp(
            home: AdminUserRecordsScreen(
              user: user,
              initialSection: 'wishlist',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Goa beaches'), findsOneWidget);
      expect(find.text('Saved place unavailable'), findsOneWidget);
      expect(find.textContaining('Reference:'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Goa');
      await tester.pumpAndSettle();
      expect(find.text('Saved place unavailable'), findsNothing);
      await tester.tap(find.text('View destination'));
      await tester.pumpAndSettle();
      expect(find.text('A coastal holiday.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final status in ['requested', 'approved', 'rejected', 'cancelled', '']) {
    testWidgets('booking controls reflect $status status', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminAccessProvider.overrideWith((ref) => Stream.value(true)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AdminBookingCard(
                  userName: 'Shubh',
                  record: row('users/u1/bookings/b1', {
                    'packageTitle': 'Goa break',
                    'status': status,
                  }),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Approve request'),
        status == 'requested' ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Reject request'),
        status == 'requested' ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Cancel request'),
        ['requested', 'approved'].contains(status)
            ? findsOneWidget
            : findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final action in {
    'Approve': 'approved',
    'Reject': 'rejected',
    'Cancel': 'cancelled',
  }.entries) {
    testWidgets('user bookings ${action.key} confirms the selected request', (
      tester,
    ) async {
      final repository = ReviewRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminAccessProvider.overrideWith((ref) => Stream.value(true)),
            adminRepositoryProvider.overrideWithValue(repository),
            adminUserRecordsProvider.overrideWith(
              (ref, key) => Stream.value([
                row('users/u1/bookings/b1', {
                  'packageTitle': 'Goa break',
                  'status': 'requested',
                  'travelers': 2,
                }),
              ]),
            ),
          ],
          child: MaterialApp(
            home: AdminUserRecordsScreen(
              user: user,
              initialSection: 'bookings',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('${action.key} request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${action.key} request'));
      await tester.pumpAndSettle();
      expect(repository.decision, isNull);
      await tester.tap(find.text('Confirm ${action.key}'));
      await tester.pumpAndSettle();
      expect(repository.path, 'users/u1/bookings/b1');
      expect(repository.decision, action.value);
      expect(find.text('Booking ${action.value}.'), findsOneWidget);
    });
  }

  testWidgets('mobile user tabs and itinerary stops remain usable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          adminAccessProvider.overrideWith((ref) => Stream.value(true)),
          adminRecordsProvider.overrideWith((ref, section) => Stream.value([])),
          adminUserRecordsProvider.overrideWith(
            (ref, key) => Stream.value(
              key.section == 'itineraries'
                  ? [
                      row('users/u1/itineraries/t1', {
                        'title': 'Summer break',
                        'destination': 'Goa',
                        'dayCount': 3,
                        'travelers': 2,
                      }),
                    ]
                  : [],
            ),
          ),
          adminTripStopsProvider.overrideWith(
            (ref, path) => Stream.value([
              row('$path/stops/s1', {
                'day': 1,
                'name': 'Beach walk',
                'startMinutes': 540,
                'durationMinutes': 60,
              }),
            ]),
          ),
        ],
        child: MaterialApp(home: AdminUserRecordsScreen(user: user)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('View itinerary'));
    await tester.pumpAndSettle();
    expect(find.text('Day 1 • Beach walk'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bookings'));
    await tester.pumpAndSettle();
    expect(find.text('No bookings saved yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('dashboard review follows live changes to the selected booking', (
    tester,
  ) async {
    final updates = StreamController<List<AdminRecord>>();
    final booking = row('users/u1/bookings/b1', {
      'packageTitle': 'Goa break',
      'status': 'requested',
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          adminAccessProvider.overrideWith((ref) => Stream.value(true)),
          adminRecordsProvider.overrideWith(
            (ref, section) =>
                section == 'bookings' ? updates.stream : Stream.value([user]),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (c) => TextButton(
                onPressed: () => showDialog<void>(
                  context: c,
                  builder: (_) => AdminBookingReviewDialog(record: booking),
                ),
                child: const Text('Open review'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open review'));
    await tester.pump();
    updates.add([booking]);
    await tester.pumpAndSettle();
    expect(find.text('Shubh'), findsOneWidget);
    expect(find.text('Approve request'), findsOneWidget);
    updates.add([
      row(booking.reference.path, {...booking.data, 'status': 'approved'}),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Approve request'), findsNothing);
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Cancel request'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(updates.close());
  });

  testWidgets(
    'user records deny non-admin access without reading private data',
    (tester) async {
      var queried = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminAccessProvider.overrideWith((ref) => Stream.value(false)),
            adminUserRecordsProvider.overrideWith((ref, key) {
              queried = true;
              return Stream.value([]);
            }),
          ],
          child: MaterialApp(home: AdminUserRecordsScreen(user: user)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Admin access required.'), findsOneWidget);
      expect(queried, isFalse);
    },
  );

  testWidgets('failed user records can retry in place', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          adminAccessProvider.overrideWith((ref) => Stream.value(true)),
          adminUserRecordsProvider.overrideWith(
            (ref, key) => ++attempts == 1
                ? Stream.error(StateError('Try again'))
                : Stream.value([]),
          ),
        ],
        child: MaterialApp(home: AdminUserRecordsScreen(user: user)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('No trips saved yet.'), findsOneWidget);
  });
}
