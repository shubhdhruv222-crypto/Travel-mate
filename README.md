
# TravelMate

A Flutter travel companion with Firebase authentication, destination discovery, saved places, itinerary planning and booking requests.

This version adds a shared light/dark/system design system, persistent appearance settings, a redesigned discovery home, responsive destination and package cards, richer destination details and a day-by-day trip timeline. See **TRANSFORMATION.md** for the audit and implementation report and **VALIDATION.md** for current verification results.

Open the `travel_mate` folder containing `pubspec.yaml` in Android Studio. Use your existing Flutter run configuration with `lib/main.dart` as the Dart entrypoint and select a device/emulator. Run `flutter pub get` before launching to install the added shared_preferences plugin. Existing Firebase configuration is included; retain your own configuration if you have changed it.

Existing features remain: email/password and Google sign-in, registration, password reset, profile editing, Firestore wishlists, visited-place memories, customizable package plans, private itineraries and booking request/cancellation. Prices and ratings in the bundled sample catalogue are demonstration data. Bookings are requests and do not process payment or confirm a reservation.

This design update requires no new Firestore collections or rule changes. For initial Firebase installation, use **BACKEND_SETUP.md**. **UPGRADE.md** describes the earlier planner/catalogue upgrade; its database deployment steps are only needed if your backend does not already support those existing features.

# Travel-mate
A Flutter app for discovering destinations and planning trips, with Firebase integration.