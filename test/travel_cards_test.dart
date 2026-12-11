import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/core/theme/app_theme.dart';
import 'package:travel_mate/core/widgets/travel_ui.dart';
import 'package:travel_mate/features/home/domain/models/destination_model.dart';
import 'package:travel_mate/features/home/domain/models/package_model.dart';
import 'package:travel_mate/features/home/presentation/widgets/destination_card.dart';
import 'package:travel_mate/features/home/presentation/widgets/package_card.dart';
import 'package:travel_mate/features/travel/domain/travel_preferences.dart';

void main() {
  const place = DestinationModel(
    id: 'place',
    name: 'A long destination name in the mountains',
    country: 'India',
    region: 'Himachal Pradesh',
    imageUrl: '',
    rating: 4.7,
    reviewCount: 10,
    description:
        'A scenic place to explore on your next journey with friends and family.',
    categories: [PlaceCategory.mountains, PlaceCategory.trekking],
    budgetPerDay: 2500,
    budgetCurrency: 'INR',
  );
  const package = PackageModel(
    id: 'package',
    title: 'A thoughtfully planned mountain getaway with friends',
    destination: 'Himachal Pradesh, India',
    imageUrl: '',
    pricePerPerson: 12000,
    currency: 'INR',
    durationDays: 4,
    rating: 4.5,
    includes: [],
  );
  for (final width in [320.0, 800.0, 1440.0]) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('Travel cards fit width $width, dark $dark, text $scale', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? AppTheme.dark : AppTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) => ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      SizedBox(
                        height: destinationCardExtent(context),
                        child: const DestinationCard(
                          destination: place,
                          width: null,
                        ),
                      ),
                      const PackageCard(package: package),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          await tester.ensureVisible(find.text('View plan'));
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('INR / person'), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
