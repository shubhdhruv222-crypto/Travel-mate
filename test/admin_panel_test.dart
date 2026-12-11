import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:travel_mate/features/bookings/presentation/screens/bookings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/features/admin/data/admin_repository.dart';
import 'package:travel_mate/features/admin/presentation/admin_screen.dart';
import 'package:travel_mate/features/admin/presentation/listing_editor.dart';
import 'package:travel_mate/features/travel/data/travel_repository.dart';

class RecordingAdmin extends Fake implements AdminRepository {
  Map<String, dynamic>? saved;
  @override
  Future<void> saveListing(
    String section,
    String id,
    Map<String, dynamic> data, {
    required bool create,
  }) async {
    saved = {...data, 'id': id};
  }
}

void main() {
  testWidgets(
    'non-admin cannot see management controls or trigger admin queries',
    (tester) async {
      var queried = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminAccessProvider.overrideWith((ref) => Stream.value(false)),
            adminRecordsProvider.overrideWith((ref, section) {
              queried = true;
              return Stream.value([]);
            }),
          ],
          child: const MaterialApp(home: AdminScreen()),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Admin access required'), findsOneWidget);
      expect(find.text('Add destination'), findsNothing);
      expect(queried, false);
    },
  );
  for (final width in [390.0, 1200.0]) {
    testWidgets('admin sections and add button work at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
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
          child: const MaterialApp(home: AdminScreen()),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Your admin work'), findsOneWidget);
      await tester.tap(find.text('Destinations').first);
      await tester.pump();
      await tester.pump();
      expect(find.text('Add destination'), findsOneWidget);
      await tester.tap(find.text('Add destination'));
      await tester.pumpAndSettle();
      expect(find.byType(ListingEditor), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'destination form saves selected tags, INR amounts and custom cover',
    (tester) async {
      final repo = RecordingAdmin();
      tester.view.physicalSize = const Size(1200, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [adminRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: ListingEditor(section: 'destinations'),
          ),
        ),
      );
      Future<void> fill(String label, String text) async {
        final input = find.widgetWithText(TextFormField, label);
        await tester.ensureVisible(input);
        await tester.enterText(input, text);
      }

      await fill('Listing ID', 'new_river');
      await fill('Place name', 'River Town');
      await fill('Country', 'India');
      await fill('Description', 'A quiet riverside destination.');
      await fill('Cover photo HTTPS URL', 'https://example.com/river.jpg');
      await tester.ensureVisible(find.widgetWithText(FilterChip, 'River'));
      await tester.tap(find.widgetWithText(FilterChip, 'River'));
      await tester.ensureVisible(find.text('Save listing'));
      await tester.tap(find.text('Save listing'));
      await tester.pump();
      expect(repo.saved?['id'], 'new_river');
      expect(repo.saved?['budgetCurrency'], 'INR');
      expect(repo.saved?['categories'], ['river']);
      expect(repo.saved?['customImage'], true);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'admin cover URLs override curated photos only when explicitly enabled',
    () {
      final destination = destinationFromData('d1', {
        'name': 'Santorini',
        'country': 'Greece',
        'imageUrl': 'https://example.com/new.jpg',
        'imageUrls': ['https://example.com/gallery.jpg'],
        'customImage': true,
        'rating': 4.8,
        'reviewCount': 1,
      });
      expect(destination.imageUrl, 'https://example.com/new.jpg');
      expect(destination.imageUrls, ['https://example.com/gallery.jpg']);
    },
  );
  for (final status in ['approved', 'rejected']) {
    testWidgets('user booking card explains the $status admin decision', (
      tester,
    ) async {
      final booking = BookingModel('b1', {
        'packageTitle': 'River weekend',
        'destination': 'India',
        'status': status,
        'travelers': 2,
        'totalPrice': 10000,
        'departureDate': Timestamp.fromDate(DateTime(2027, 1, 1)),
        'currency': 'INR',
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookingRequestCard(
              booking: booking,
              cancelling: false,
              onCancel: () {},
            ),
          ),
        ),
      );
      expect(
        find.text(
          status == 'approved' ? 'Request approved' : 'Request declined',
        ),
        findsOneWidget,
      );
      expect(find.text('Cancel request'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
