# Testing Firebase notifications in Chrome

The project public Web Push certificate is configured in `setupNotifications()` in `lib/main.dart`. You can run the usual main.dart Chrome configuration in Android Studio without additional arguments.

1. Stop the running app completely and run it on Chrome again. Allow notifications if prompted.
2. Copy the complete `FCM token:` value from Android Studio's Run panel.
3. In Firebase Console > Messaging, create a Firebase Notification message, enter a title and body, select Send test message and paste the token.
4. Switch to another browser tab or minimize Chrome before sending to test background notifications. Foreground messages show an in-app banner and print `FCM message received:` in the Run panel. Keep TravelMate focused for a first delivery test to avoid depending on Windows notification display settings.

`web/firebase-messaging-sw.js` is automatically registered by Firebase Messaging when a token is requested. It uses the existing production Firebase web configuration. Firebase displays notification payloads in the background; no duplicate manual notification display handler is registered.

The worker must be served as JavaScript, not the app HTML fallback, over HTTPS or localhost. It does not support the FIREBASE_PROJECT_ID emulator override; test Cloud Messaging against the configured Firebase project.

To use a different Firebase project's public key, configure `--dart-define=FCM_WEB_VAPID_KEY=YOUR_PUBLIC_KEY` under Run > Edit Configurations > main.dart > Additional run args. Obtain the public key from that project's Project settings > Cloud Messaging > Web configuration > Web Push certificates, and update the Firebase configuration in both Dart and the service worker to match.

Android testing does not require a VAPID key. The existing Android registration flow remains unchanged.

Official documentation: https://firebase.google.com/docs/cloud-messaging/flutter/get-started and https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages

## Diagnose delivery

- After restarting, wait for `FCM ready:` and copy the latest `FCM token:` from that run. A previous run may use a different Chrome profile/origin/token.
- Send a token-targeted test while TravelMate is focused. Look for both an in-app banner and `FCM message received:`.
- If the banner/log appears, delivery to the app works. If background Windows popups are missing, check Chrome/site notifications and Windows notification settings separately.
- If setup logs an error, fix that error before resending. A Completed campaign is not evidence that this app instance received a message.
