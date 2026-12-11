// lib/main.dart
import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';

import 'firebase_options.dart';
import 'core/notifications/notification_feedback.dart';
import 'core/startup/app_startup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  // Paint immediately. Backend and browser-storage work must never hide the UI.
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const AppStartup(
        initialize: initializeTravelMate,
        child: TravelMateApp(),
      ),
    ),
  );
  unawaited(container.read(themeModeProvider.notifier).restore());
}

Future<void> initializeTravelMate() async {
  // Screen orientation is optional and must not prevent web startup.
  unawaited(
    SystemChrome.setPreferredOrientations([]).catchError((Object error) {
      debugPrint('Orientation preference unavailable: $error');
    }),
  );
  if (Firebase.apps.isEmpty) {
    final options = DefaultFirebaseOptions.currentPlatform;
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    await Firebase.initializeApp(
      options: projectId.isEmpty
          ? options
          : FirebaseOptions(
              apiKey: options.apiKey,
              appId: options.appId,
              messagingSenderId: options.messagingSenderId,
              projectId: projectId,
              authDomain: options.authDomain,
              storageBucket: options.storageBucket,
              iosBundleId: options.iosBundleId,
            ),
    );
  }
  if (const bool.fromEnvironment('USE_FIREBASE_EMULATORS')) {
    const configured = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
    final host = configured.isNotEmpty
        ? configured
        : (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
              ? '10.0.2.2'
              : 'localhost');
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  }
  // Notification permissions are independent of opening the app.
  unawaited(setupNotifications());
}

class TravelMateApp extends ConsumerWidget {
  const TravelMateApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'TravelMate',
      scaffoldMessengerKey: notificationMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      themeAnimationDuration: const Duration(milliseconds: 200),
      builder: (context, child) {
        final theme = Theme.of(context);
        final dark = theme.brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: theme.colorScheme.surface,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      routerConfig: router,
    );
  }
}

StreamSubscription<RemoteMessage>? _foregroundMessages;
StreamSubscription<String>? _tokenUpdates;

Future<void> setupNotifications() async {
  try {
    final messaging = FirebaseMessaging.instance;
    _foregroundMessages ??= FirebaseMessaging.onMessage.listen(
      handleForegroundNotification,
      onError: (Object error) =>
          debugPrint('FCM message listener failed: $error'),
    );
    _tokenUpdates ??= messaging.onTokenRefresh.listen(
      (token) => debugPrint('FCM token: $token'),
      onError: (Object error) => debugPrint('FCM token refresh failed: $error'),
    );

    final permission = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint('Notification permission: ${permission.authorizationStatus}');

    if (permission.authorizationStatus != AuthorizationStatus.authorized &&
        permission.authorizationStatus != AuthorizationStatus.provisional) {
      debugPrint('Notifications are not permitted. No FCM token requested.');
      return;
    }

    // Public Web Push certificate for this Firebase project, not a private key.
    const webPushKey = String.fromEnvironment(
      'FCM_WEB_VAPID_KEY',
      defaultValue:
          'BCOtHB9YFHueybaoZKvLdftwE18qluPbHe-eIxVLFeeiW-5IZBmHEQ3O_DNvtAcuhsJLe2rDJLnVUjxVep65byY',
    );
    if (kIsWeb && webPushKey.isEmpty) {
      debugPrint(
        'Web notification setup: supply the Firebase public Web Push key with '
        '--dart-define=FCM_WEB_VAPID_KEY=YOUR_PUBLIC_KEY. '
        'Find it in Firebase Console > Project settings > Cloud Messaging > '
        'Web Push certificates.',
      );
      return;
    }

    final token = await messaging.getToken(
      vapidKey: kIsWeb ? webPushKey : null,
    );
    if (token == null || token.isEmpty) {
      debugPrint('Notification setup failed: no FCM token was returned.');
    } else {
      debugPrint('FCM token: $token');
      debugPrint(
        'FCM ready: use this latest token in Firebase Send test message.',
      );
    }
  } catch (error) {
    debugPrint('Notification setup failed: $error');
  }
}
