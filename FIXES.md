# TravelMate corrections — 4 October 2026

## What changed

- Replaced the obsolete counter test (`MyApp` does not exist) with TravelMate startup tests and a narrow-phone navigation regression test. Authentication tests share a reusable fake repository and do not contact Firebase.
- Added the explicit Flutter 3.44.0 minimum required by the locked dependencies and the supplied AGP 9 legacy-Kotlin configuration. Dart remains 3.12.2 or newer.
- Fixed suggested planner stops after shortening a trip: days are clamped to the new trip length, and the suggested start reserves both a 30-minute gap and 120 minutes before midnight.
- The itinerary date picker now accepts the same 2000–2099 range as itinerary validation; reopening an older/far-future valid saved trip no longer puts its date outside the picker range.
- Made the five bottom-navigation items share the available width and truncate long labels instead of overflowing. The Home greeting also truncates long names, and Profile statistics share the row width and wrap labels.
- Android Google sign-in configuration failures (ApiException 10) now explain the SHA/OAuth setup rather than suggesting a network problem.
- The delivered archive excludes local SDK paths, IDE state, generated plugin registrants, build output and dependency caches. Flutter recreates these for your computer.

## Open and run

1. Extract this ZIP into a fresh folder. Open the inner `travel_mate` folder (the one with `pubspec.yaml`) in Android Studio.
2. Use Flutter 3.44.0 or newer, including Dart 3.12.2 or newer. Validation here used Flutter 3.47.6 / Dart 3.13.5.
3. Run these commands from that folder:

```sh
flutter doctor -v
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port=5001
```

For Android, start your emulator or connect your phone, then run `flutter devices` and `flutter run -d DEVICE_ID`. Use Java 17 or newer compatible with your Flutter/Gradle installation. Do not copy the original `android/local.properties`; Flutter generates the SDK paths for your machine.

## Firebase setup still needed on your account

The project contains existing Android, iOS and web Firebase options. Their presence does not enable providers or deploy rules.

### Android Continue with Google

The supplied `android/app/google-services.json` has empty OAuth client lists. To enable native Google sign-in:

1. Enable Google in Firebase Console → Authentication → Sign-in method.
2. In Project settings → Your apps, select Android package `com.travelmate.travel_mate`.
3. Obtain the signing fingerprints. In the project's `android` folder on Windows, run `./gradlew.bat signingReport` after Flutter has generated local SDK settings. Register the debug SHA-1 and SHA-256 in Firebase; register your release fingerprints separately when releasing.
4. Download the updated `google-services.json` and replace `android/app/google-services.json`.
5. Run `flutter clean`, `flutter pub get`, and rebuild. A hot reload cannot apply native OAuth configuration.

### Chrome

Enable Email/Password and Google providers. Add `localhost` to Firebase Authentication's authorized domains. Run Chrome with the command above. No Android SHA fingerprint is required for the browser popup flow.

### Firestore

Create the Firestore database, publish the supplied `firestore.rules` and indexes, and seed/upgrade the sample catalogue using `BACKEND_SETUP.md` / `UPGRADE.md`. Missing deployment or account access can still cause permission errors or empty listings. Do not change rules to allow public writes.

### iOS and desktop

iOS requires macOS/Xcode, the correct Firebase plist and Google URL scheme as described in `BACKEND_SETUP.md`. Windows, macOS and Linux Firebase app options have not been supplied; use Chrome or Android for this project, or configure those additional platforms with FlutterFire before running them.

## Validation

See `VALIDATION.md` for the checks actually completed on this corrected version and the device/account checks that remain.
