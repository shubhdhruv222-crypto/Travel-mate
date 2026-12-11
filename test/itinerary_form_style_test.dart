import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/core/theme/app_theme.dart';
import 'package:travel_mate/features/auth/domain/models/user_model.dart';
import 'package:travel_mate/features/auth/presentation/providers/auth_provider.dart';
import 'package:travel_mate/features/planner/data/planner_repository.dart';
import 'package:travel_mate/features/planner/domain/itinerary_model.dart';
import 'package:travel_mate/features/planner/presentation/itinerary_editor_screen.dart';
import 'package:travel_mate/features/planner/presentation/widgets/planner_form_widgets.dart';

class _Planner extends Fake implements PlannerRepository {
  Itinerary? saved;
  @override
  String newId(String uid) => 'new-trip';
  @override
  Future<void> save(String uid, Itinerary trip) async {
    saved = trip;
  }
}

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'Itinerary fields and selected choices stay clear at narrow width and large text, dark $dark',
      (tester) async {
        tester.view.physicalSize = const Size(320, 850);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = _Planner();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentUserProvider.overrideWithValue(
                const UserModel(uid: 'u1', email: 'a@example.com'),
              ),
              plannerRepositoryProvider.overrideWithValue(repository),
            ],
            child: MaterialApp(
              theme: dark ? AppTheme.dark : AppTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.7)),
                child: child!,
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const ItineraryEditorScreen(),
                      ),
                    ),
                    child: const Text('Create'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Create'));
        await tester.pumpAndSettle();
        final titleLabel = find.text('Trip title');
        final titleField = find.descendant(
          of: find.widgetWithText(PlannerFieldLabel, 'Trip title'),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(titleLabel);
        expect(
          tester.getRect(titleLabel).bottom,
          lessThan(tester.getRect(titleField).top),
        );
        await tester.enterText(titleField, 'Friends in Goa');
        final destinationField = find.descendant(
          of: find.widgetWithText(PlannerFieldLabel, 'Where are you going?'),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(destinationField);
        await tester.enterText(destinationField, 'Goa');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Friends'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Friends'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<PlannerChoice>(
                find.widgetWithText(PlannerChoice, 'Friends'),
              )
              .selected,
          isTrue,
        );
        expect(
          tester
              .widget<PlannerChoice>(find.widgetWithText(PlannerChoice, 'Solo'))
              .selected,
          isFalse,
        );
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text('Save itinerary'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save itinerary'));
        await tester.pumpAndSettle();
        expect(repository.saved?.travelStyle, 'friends');
        expect(repository.saved?.title, 'Friends in Goa');
        expect(repository.saved?.destination, 'Goa');
        expect(repository.saved?.status, 'planned');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
