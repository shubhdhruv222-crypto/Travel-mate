# TravelMate: step-by-step Firebase setup

## 1. Open the project

Extract the ZIP and open the inner `travel_mate` folder in Android Studio. It contains `pubspec.yaml`.

Install/choose a Flutter SDK containing **Dart 3.12.2 or newer**. The original project already required this SDK. The existing Android Gradle and Kotlin toolchain is retained, with the missing Kotlin app plugin added. Use the JDK required by your installed Flutter/Gradle toolchain; the supplied Gradle compilation target is Java 17.

From the project root:

```sh
flutter doctor -v
flutter pub get
flutter analyze
flutter test
```

There is no build-runner step. Providers now use ordinary Riverpod declarations, so stale generated providers cannot break the build.

## 2. Choose the Firebase project

The uploaded configuration refers to **travelmate-app-shubh**. Continue with that project only if you have access to it.

To use a different project, install the Firebase CLI and FlutterFire CLI, then run:

```sh
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```

Select your project and the platforms you will actually run. This updates `lib/firebase_options.dart` and the platform configurations. Keep the included Firestore rules and indexes configuration in `firebase.json`.

The Android application id is `com.travelmate.travel_mate`. The iOS bundle id is `com.travelmate.travelMate`.

## 3. Enable authentication

Open Firebase Console → your project → Authentication → Sign-in method.

- Enable **Email/Password** and save. Match the app's signup requirement in Firebase Authentication → Settings → Password policy: at least 8 characters, an uppercase letter and a number.
- Enable **Google**, choose the project support email and save.
- For Flutter Web, add your development/hosting domain under Authentication → Settings → Authorized domains. Add `localhost` explicitly if it is absent.

### Android Google sign-in

The uploaded `android/app/google-services.json` has **no OAuth clients**, so replacing this file after configuring Google is necessary.

In the Android folder, obtain your development certificate fingerprints:

```sh
# macOS/Linux
chmod +x gradlew
./gradlew signingReport
```

```powershell
# Windows PowerShell, while inside android
.\gradlew.bat signingReport
```

Copy the debug **SHA-1** and **SHA-256** into Firebase Console → Project settings → your Android app. Save, enable Google sign-in if not already enabled, and download a fresh `google-services.json`. Replace `android/app/google-services.json`, then rebuild. Release builds need their own signing fingerprints and signing configuration before distribution.

### iOS Google sign-in

The upload does not include a GoogleService-Info.plist or complete Google OAuth setup for iOS. On macOS, download the plist for the registered iOS app, add it to the Runner target in Xcode, and configure the Google reversed-client-id URL scheme and client id following the official plugin instructions:

https://pub.dev/packages/google_sign_in_ios#ios-integration

Run FlutterFire configuration for iOS and resolve platform dependencies on macOS before testing. Android/Chrome are the intended first verification targets for this rebuild. iOS compilation was not verified here.

## 4. Create Firestore

Firebase Console → Firestore Database → Create database. Choose **production mode** and an appropriate region.

Do not put passwords in Firestore. Firebase Authentication owns credentials. The database stores profiles, catalogues, wishlists, booking requests, personal itineraries and visit records.

The layout is:

| Path | Purpose | Client writes |
| --- | --- | --- |
| `destinations/{id}` | Active destination catalogue | No |
| `packages/{id}` | Active package catalogue and canonical prices | No |
| `users/{uid}` | Display name, optional phone and city, timestamps | Own profile only |
| `users/{uid}/wishlist/{destinationId}` | Saved destination ids | Own wishlist only |
| `users/{uid}/bookings/{requestId}` | Booking requests and estimates | Valid own requests and cancellation only |
| `users/{uid}/itineraries/{tripId}` | Personal itinerary and budget summary | Owner only |
| `users/{uid}/itineraries/{tripId}/stops/{stopId}` | Timed activities and estimated costs | Owner only; create/update with parent revision |
| `users/{uid}/visited/{destinationId}` | Visit date, personal rating, notes and spending | Owner only |

Catalogue queries explicitly filter `active == true`. No custom composite indexes are currently needed.

## 5. Install backend tools and deploy rules

Install Node.js 22 or newer. The Firebase emulator also requires Java 21 or newer. Dependency versions and security overrides are documented in `backend/SECURITY.md`. From the project root:

```sh
cd backend
npm ci
npx firebase login
npx firebase deploy --config ../firebase.json --project travelmate-app-shubh --only firestore:rules,firestore:indexes
```

Substitute your project id if you changed it in step 2. Review the rules before deployment, particularly if that Firebase project already serves another app. Deployment changes the database rules for the selected project.

The rules reject cross-user access, catalogue edits, forged prices, extra booking fields, invalid dates/traveler counts and client-created confirmed bookings. A request can transition from `requested` to `cancelled`; clients cannot restore, delete or modify its price.

## 6. Load the sample catalogue

The six original destinations and five original USD packages remain in `backend/catalog.json`. The upgrade adds eight Indian destinations, three INR packages, categories and day plans. Edit and validate this file if you want different sample listings. The seed script creates only missing ids. For an already-seeded database, run **npm run upgrade:catalog** using the same credentials; it fills only missing metadata and creates missing sample listings without overwriting existing fields. See UPGRADE.md for Windows commands.

For the hosted Firebase project, obtain a service-account JSON from Firebase Console → Project settings → Service accounts → Generate new private key. Keep it outside this project and never put it in the mobile app or ZIP. You need the project's permission to create/download such a key. Use an existing approved application-default credential instead if your project administrator provides one.

Windows PowerShell, from `backend`:

```powershell
$env:GOOGLE_APPLICATION_CREDENTIALS = 'C:\secure\travelmate-service-account.json'
$env:GCLOUD_PROJECT = 'travelmate-app-shubh'
$env:SEED_SAMPLE_CATALOG = 'true'
npm run seed
```

macOS/Linux, from `backend`:

```sh
export GOOGLE_APPLICATION_CREDENTIALS='/secure/travelmate-service-account.json'
export GCLOUD_PROJECT='travelmate-app-shubh'
export SEED_SAMPLE_CATALOG='true'
npm run seed
```

The explicit project id and sample-data switch help prevent writing to the wrong project. This command makes real catalogue writes. Existing prices and user records are preserved. If records already exist, the seed command skips them. The upgrade:catalog command fills absent discovery/day-plan fields. Use trusted administrator tooling or the Firebase Console to deliberately change existing fields.

## 7. Run and check the flows

Return to the project root:

```sh
flutter run
# Or, for Chrome:
flutter run -d chrome
```

Check these flows in order:

1. Sign up with an email/password; the app opens Home after authentication settles.
2. Edit your profile; restart the app and verify the saved name appears.
3. Save a destination; open Profile → Wishlist and verify it remains saved after restart.
4. Search in Explore and toggle Hot deals.
5. Open a package, choose a future date and traveler count, and request a booking.
6. Verify the request in My Bookings, then cancel it.
7. Sign out, sign in with another account, and verify it has separate profile, wishlist and booking data.
8. Use password reset with the email entered on Login.
9. Test Continue with Google after adding the correct platform OAuth configuration.

A booking request is not a confirmed flight/hotel reservation. No payment gateway is included. Real payments and supplier reservations require trusted server integrations, credentials and separate reconciliation logic.

## 8. Local Firebase emulators (optional)

You can develop without writing to the hosted project. Use Node 22+ and a Java runtime supported by the installed Firebase emulator. From `backend`, in one terminal:

```sh
npx firebase emulators:start --config ../firebase.json --project demo-travelmate --only auth,firestore
```

In a second terminal, from `backend`, seed the emulator:

```powershell
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080'
$env:GCLOUD_PROJECT = 'demo-travelmate'
npm run seed
```

Or on macOS/Linux:

```sh
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 GCLOUD_PROJECT=demo-travelmate npm run seed
```

From the Flutter project root, start Chrome using an explicit demo project id:

```sh
flutter run -d chrome --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=FIREBASE_PROJECT_ID=demo-travelmate
```

For an Android emulator, use the same emulator Dart defines; the app defaults to `10.0.2.2`. The debug Android manifest includes a development-only cleartext allowance for local emulator HTTP connections. A physical phone needs your computer's reachable LAN address, passed using `--dart-define=FIREBASE_EMULATOR_HOST=YOUR_COMPUTER_IP`, with an emulator binding/firewall configuration that permits that connection.

Use email/password accounts in the local Auth emulator. Real Google OAuth must be tested against a correctly configured Firebase project. Local emulator data is disposable unless you configure import/export separately.

Before running the hosted seed command again, clear `FIRESTORE_EMULATOR_HOST` and set the correct hosted project id.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Dart SDK version error | Use Flutter with Dart 3.12.2+; run `flutter doctor -v`. |
| Permission denied after login | Deploy `firestore.rules` to the same project used by `firebase_options.dart`. |
| No destinations/packages | Create Firestore, run the seed script, and check `active` flags. |
| Google login fails on Android | Enable Google, register signing SHA fingerprints, and download fresh `google-services.json`. |
| Google popup blocked or unauthorized domain | Allow popups and add the development/hosting domain in Authentication settings. |
| Package price changed | Reopen the package so the current catalogue price is used. |
| Network error during booking | Restore connectivity and retry the same request in the open booking sheet; its id is reused. |
| Profile cannot load | Check Firestore access and network, then use Retry on Profile. |
| Release build has no network | Internet permission is now in the main Android manifest; rebuild the app. |
| Build fails in Android Studio | Run `flutter doctor -v`, `flutter pub get`, then capture the first complete build error. |
