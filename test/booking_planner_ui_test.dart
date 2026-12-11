import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:travel_mate/features/home/domain/models/package_model.dart';
import 'package:travel_mate/features/travel/presentation/travel_actions.dart';
import 'package:travel_mate/core/theme/app_theme.dart';
import 'package:travel_mate/core/widgets/planner_button_style.dart';
import 'package:travel_mate/features/bookings/presentation/screens/bookings_screen.dart';
import 'package:travel_mate/features/travel/data/travel_repository.dart';

void main() {
  testWidgets('Booking sheet fits scaled text and keeps date validation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const package = PackageModel(
      id: 'mountains',
      title: 'Mountain escape',
      destination: 'Himachal Pradesh, India',
      imageUrl: '',
      pricePerPerson: 12000,
      currency: 'INR',
      durationDays: 3,
      rating: 4.5,
      includes: ['Hotel', 'Local travel'],
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(body: BookingSheet(package: package)),
        ),
      ),
    );
    await tester.pump();
    await tester.ensureVisible(find.byTooltip('Add traveler'));
    await tester.tap(find.byTooltip('Add traveler'));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    await tester.ensureVisible(find.text('Request booking'));
    await tester.tap(find.text('Request booking'));
    await tester.pump();
    expect(find.text('Choose a departure date.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for (final dark in [false, true]) {
    testWidgets(
      'Booking card and pressed planner button fit narrow scaled text, dark $dark',
      (tester) async {
        tester.view.physicalSize = const Size(320, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var cancels = 0;
        var plans = 0;
        final booking = BookingModel('booking_reference_with_long_identifier', {
          'packageTitle': 'A mountain getaway with friends',
          'destination': 'Himachal Pradesh, India',
          'status': 'requested',
          'travelers': 2,
          'totalPrice': 24000,
          'currency': 'INR',
          'departureDate': Timestamp.fromDate(
            DateTime.now().add(const Duration(days: 10)),
          ),
        });
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: BookingRequestCard(
                  booking: booking,
                  cancelling: false,
                  onCancel: () => cancels++,
                ),
              ),
              bottomNavigationBar: Builder(
                builder: (context) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: FilledButton.icon(
                    clipBehavior: Clip.antiAlias,
                    style: plannerButtonStyle(context),
                    onPressed: () => plans++,
                    icon: const Icon(Icons.add),
                    label: const Text('Plan a trip'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Cancel request'));
        await tester.tap(find.text('Cancel request'));
        await tester.pumpAndSettle();
        expect(cancels, 1);
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Plan a trip')),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(plans, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
