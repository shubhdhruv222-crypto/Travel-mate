import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/core/widgets/destination_gallery.dart';

void main() {
  testWidgets(
    'Gallery keeps advancing without pause controls and disposes its timer',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 280,
              child: DestinationGallery(images: ['', ''], label: 'Destination'),
            ),
          ),
        ),
      );
      expect(find.text('1 / 2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.byTooltip('Pause slideshow'), findsNothing);
      expect(find.byTooltip('Play slideshow'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('1 / 2'), findsOneWidget);
      await tester.tap(find.byTooltip('Next photo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('2 / 2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
      expect(tester.takeException(), isNull);
    },
  );
}
