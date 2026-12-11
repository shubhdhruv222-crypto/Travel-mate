import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

final notificationMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Only displays messages actually received from FCM; no local test simulation.
void handleForegroundNotification(RemoteMessage message) {
  final title =
      message.notification?.title ??
      message.data['title']?.toString() ??
      'TravelMate';
  final body =
      message.notification?.body ?? message.data['body']?.toString() ?? '';
  debugPrint(
    'FCM message received: ${message.messageId ?? "(no ID)"} — $title',
  );
  final messenger = notificationMessengerKey.currentState;
  if (messenger == null) return;
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 10),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          if (body.isNotEmpty) Text(body),
        ],
      ),
      action: SnackBarAction(
        label: 'Dismiss',
        onPressed: messenger.hideCurrentSnackBar,
      ),
    ),
  );
}
