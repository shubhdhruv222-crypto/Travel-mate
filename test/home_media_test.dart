import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/features/home/presentation/widgets/home_header.dart';
import 'package:travel_mate/features/profile/data/profile_photo_repository.dart';
import 'package:travel_mate/features/profile/presentation/widgets/profile_photo.dart';
import 'package:travel_mate/features/travel/data/travel_repository.dart';
import 'package:travel_mate/features/travel/data/destination_photos.dart';

void main() {
  test(
    'Known destinations replace unrelated old photos with six distinct local views',
    () {
      for (final key in destinationPhotos.keys) {
        final identity = key.split('|');
        final place = destinationFromData('existing', {
          'name': identity[0],
          'country': identity[1],
          'imageUrl': 'https://example.com/unrelated.jpg',
          'rating': 4.5,
          'reviewCount': 10,
        });
        expect(place.galleryImages, hasLength(6));
        expect(place.galleryImages.toSet(), hasLength(6));
        expect(place.imageUrl, destinationPhotos[key]!.first.url);
        expect(
          place.galleryImages,
          isNot(contains('https://example.com/unrelated.jpg')),
        );
      }
      final unknown = destinationFromData('custom', {
        'name': 'Custom place',
        'country': 'India',
        'imageUrl': 'https://example.com/custom.jpg',
        'imageUrls': ['https://example.com/second.jpg'],
        'rating': 4,
        'reviewCount': 1,
      });
      expect(unknown.galleryImages, [
        'https://example.com/custom.jpg',
        'https://example.com/second.jpg',
      ]);
    },
  );

  testWidgets(
    'Both Home and Profile photo widgets refresh after a photo change',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          profilePhotoProvider('u1').overrideWith((ref) async => null),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Row(
                children: [
                  ProfilePhoto(uid: 'u1', initial: 'T', size: 40),
                  ProfilePhoto(uid: 'u1', initial: 'T'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('T'), findsNWidgets(2));
      final bytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aP9sAAAAASUVORK5CYII=',
      );
      container.updateOverrides([
        profilePhotoProvider('u1').overrideWith((ref) async => bytes),
      ]);
      container.invalidate(profilePhotoProvider('u1'));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNWidgets(2));
      for (final image in tester.widgetList<Image>(find.byType(Image))) {
        expect((image.image as MemoryImage).bytes, bytes);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final width in [320.0, 1000.0]) {
    testWidgets('Home search is in the header beside avatar at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? query;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: HomeHeader(
                greeting: 'Good morning',
                name: 'Traveller',
                search: controller,
                onSearch: (value) => query = value,
                avatar: const SizedBox(
                  key: ValueKey('avatar'),
                  width: 48,
                  height: 48,
                ),
              ),
            ),
          ),
        ),
      );
      final field = find.byKey(const ValueKey('home-search'));
      final avatar = find.byKey(const ValueKey('avatar'));
      expect(
        tester.getRect(field).right,
        lessThan(tester.getRect(avatar).left),
      );
      if (width > 720) {
        expect(
          tester.getRect(find.text('Where to next?')).right,
          lessThan(tester.getRect(field).left),
        );
      }
      await tester.enterText(field, 'Bali');
      await tester.tap(find.byTooltip('Search'));
      expect(query, 'Bali');
      expect(tester.takeException(), isNull);
    });
  }
}
