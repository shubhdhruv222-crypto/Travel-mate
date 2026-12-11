import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/core/startup/app_startup.dart';

void main() {
  const ready = MaterialApp(home: Scaffold(body: Text('App ready')));
  testWidgets(
    'startup paints while initialization is pending, then opens app',
    (tester) async {
      final pending = Completer<void>();
      await tester.pumpWidget(
        AppStartup(initialize: () => pending.future, child: ready),
      );
      expect(find.text('Getting your journey ready…'), findsOneWidget);
      expect(find.text('App ready'), findsNothing);
      pending.complete();
      await tester.pump();
      await tester.pump();
      expect(find.text('App ready'), findsOneWidget);
    },
  );
  testWidgets('failed initialization offers Retry and recovers', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      AppStartup(
        initialize: () async {
          if (++attempts == 1) throw StateError('test failure');
        },
        child: ready,
      ),
    );
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(attempts, 2);
    expect(find.text('App ready'), findsOneWidget);
  });
  testWidgets(
    'timeout keeps UI visible and Retry reuses pending Firebase work',
    (tester) async {
      var attempts = 0;
      final pending = Completer<void>();
      await tester.pumpWidget(
        AppStartup(
          timeout: const Duration(seconds: 1),
          initialize: () {
            attempts++;
            return pending.future;
          },
          child: ready,
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Retry'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(attempts, 1);
      pending.complete();
      await tester.pump();
      await tester.pump();
      expect(find.text('App ready'), findsOneWidget);
    },
  );
  testWidgets(
    'late initialization after disposal does not update disposed state',
    (tester) async {
      final pending = Completer<void>();
      await tester.pumpWidget(
        AppStartup(initialize: () => pending.future, child: ready),
      );
      await tester.pumpWidget(const SizedBox());
      pending.complete();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('loading screen leaves a browser deep link for the app router', (
    tester,
  ) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue =
        '/home/trips/trip-1';
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
    final pending = Completer<void>();
    await tester.pumpWidget(
      AppStartup(initialize: () => pending.future, child: ready),
    );
    expect(find.text('Getting your journey ready…'), findsOneWidget);
    expect(find.byType(Navigator), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    pending.complete();
    await tester.pump();
  });
}
