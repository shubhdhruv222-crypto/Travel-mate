import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_mate/core/notifications/notification_feedback.dart';

void main() {
  testWidgets(
    'Received foreground FCM message is visible and can be dismissed',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: notificationMessengerKey,
          home: const Scaffold(body: Text('Home')),
        ),
      );
      handleForegroundNotification(
        const RemoteMessage(
          messageId: 'received-1',
          notification: RemoteNotification(
            title: 'Trip reminder',
            body: 'Your journey starts tomorrow.',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Trip reminder'), findsOneWidget);
      expect(find.text('Your journey starts tomorrow.'), findsOneWidget);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.text('Trip reminder'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Received data message can provide its title and body', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: notificationMessengerKey,
        home: const Scaffold(),
      ),
    );
    handleForegroundNotification(
      const RemoteMessage(
        data: {'title': 'Booking update', 'body': 'Your request was received.'},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Booking update'), findsOneWidget);
    expect(find.text('Your request was received.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
