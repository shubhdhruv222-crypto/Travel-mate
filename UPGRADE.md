> This document describes the earlier planner/catalogue upgrade. The current design update is documented in TRANSFORMATION.md and VALIDATION.md. It adds shared_preferences and requires flutter pub get, but no additional database migration if the existing backend is already deployed.

# TravelMate upgrade — browser first

## What has been added

- **My Trips:** create/edit/delete a personal itinerary with dates, 1–30 days, 1–20 travelers, travel group, INR/USD currency and a group budget.
- **Timed stops:** choose a catalogue place or your own activity, day, start time, duration, per-person cost and notes. Up to 60 stops. Save validation catches overlapping stops and midnight overflow.
- **Budget tracking:** accommodation/package base, transport, food and activity estimates, multiplied by the number of travelers. Over-budget plans display the shortfall. Changing currency resets amounts after confirmation; no exchange-rate conversion is performed.
- **Ready-made plans:** every supplied package has a day-by-day plan. “Customize as my itinerary” creates an independent editable copy.
- **Visited places:** record a visit date, personal rating, memory/tips and amount spent. Edit/remove records under Profile → Visited places.
- **Discovery:** popular/hot spots, underrated places and hidden gems; mountains, trekking, sightseeing, beach, river, heritage, wildlife, city and food filters.
- **Sort:** recommended, rating, popularity, budget ascending/descending and name. Daily-budget filters apply to places; package prices cover the whole package per traveler. Currencies are kept separate.
- **Personal recommendations:** saved-place categories raise similar places; previously visited places rank lower. This is a transparent rule-based recommendation system.
- **Catalogue:** all original six destinations and five packages remain. Eight Indian destinations and three INR package templates were added.
- Your existing sign-in, Google sign-in, password reset, profile, wishlist and booking-request/cancellation features remain.

Sample ratings, popularity counts, grouping, costs, photos and package inclusions are project demonstration data. These plans do not provide live prices, availability, weather, permits, route optimization or ticketing. Add current estimates and travel time yourself.

## 1. Apply the update

Stop the running Flutter app with **Ctrl+C**. Keep a copy of your current source files before replacing them.

Extract the ZIP. In your existing project, merge/replace the updated **lib**, **test**, **tool**, and **backend** source folders, plus **firestore.rules**, **analysis_options.yaml** and the documentation. Do not copy node_modules or build folders.

Keep your own Firebase configuration if you changed it: **lib/firebase_options.dart**, **android/app/google-services.json**, and any iOS GoogleService-Info.plist. Keep your private service-account JSON outside the project. The earlier planner upgrade introduced no new Flutter package; the current appearance update adds shared_preferences.

You can instead open the extracted travel_mate folder as a new project, after copying your current Firebase configuration into it.

## 2. Publish the new database rules

The new planner and visited screens require the updated rules.

In **Firebase Console → travelmate-app-shubh → Firestore Database → Rules**, replace the editor contents with this update's **firestore.rules** and click **Publish**.

Alternatively, from the project root in PowerShell:

```powershell
npm.cmd --prefix .\backend ci
.\backend\node_modules\.bin\firebase.cmd login
.\backend\node_modules\.bin\firebase.cmd deploy --config .\firebase.json --project travelmate-app-shubh --only firestore:rules,firestore:indexes
```

The rules apply to the selected Firebase project's database. Use the project you have configured in the Flutter app.

## 3. Upgrade the catalogue

Run from the **project root**, not from android. This command adds missing listings and fills missing discovery/day-plan fields. It preserves existing titles, prices, catalogue fields and user data. Repeating it makes no further changes once all fields exist.

Use the real service-account file already downloaded into your private folder:

```powershell
$keys = @(Get-ChildItem "$env:USERPROFILE\travelmate-private" -Filter '*.json' -File)
if ($keys.Count -ne 1) { throw 'Choose your actual service-account JSON; this folder must contain exactly one JSON for this command.' }
$env:GOOGLE_APPLICATION_CREDENTIALS = $keys[0].FullName
$env:GCLOUD_PROJECT = 'travelmate-app-shubh'
$env:SEED_SAMPLE_CATALOG = 'true'
Test-Path $env:GOOGLE_APPLICATION_CREDENTIALS
npm.cmd --prefix .\backend run upgrade:catalog
```

Test-Path must print **True**. If your JSON is elsewhere, set GOOGLE_APPLICATION_CREDENTIALS to its actual full filename instead. Do not upload or paste the JSON contents.

If dependencies are already installed and working, the catalogue command does not require reinstalling them.

## 4. Run in Chrome

From **E:\study material\sem-5\flutter\project\travel_mate** (the folder containing pubspec.yaml):

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port=5001
```

If port 5001 is occupied, stop the previous Flutter terminal with Ctrl+C or use port 5002. Firebase Authentication → Settings → Authorized domains must include **localhost**. Enable Email/Password and Google as described in BACKEND_SETUP.md.

The analyzer excludes backend dependencies, so firebase-tools template files are no longer treated as app Dart code. In Android Studio, you may also mark backend/node_modules as an Excluded directory. Do not edit dependency templates.

## 5. Five-minute college demonstration

1. Sign in. Open Explore; choose **Hidden gems**, then clear it and choose **Mountains**.
2. Set currency **INR**, budget low-to-high and a maximum daily budget. Save a destination to the wishlist.
3. Open a place → **Plan this trip**. Set 3 days, 2 travelers and a group budget.
4. Add two stops with different times and costs. Show the group estimate and an over-budget warning. Save and reopen from My Trips to demonstrate persistence.
5. Open a package → expand its day plan → **Customize as my itinerary**. Change a stop and save your copy.
6. Open a destination → **Mark as visited**. Enter a past date, rating and note; show it under Profile → Visited places.
7. Show the existing Wishlist and booking request/cancellation. Sign in as a second account to show separate records.

A completed itinerary does not automatically claim that a place was visited; you record the actual visit separately.

## Android and iOS after the browser demo

The current appearance update adds the shared_preferences plugin; flutter pub get regenerates platform registration. Keep the existing Android signing/Firebase setup, start a device/emulator, then run flutter devices and flutter run -d DEVICE_ID. Google sign-in needs your app's SHA-1/SHA-256 registered and updated google-services.json.

iOS builds require macOS/Xcode and the configured Firebase plist and Google URL scheme. Follow BACKEND_SETUP.md, then test on an iOS simulator/device. Android/iOS builds are separate verification steps, not established by a successful browser run.

## Data and validation notes

New collections: users/{uid}/itineraries/{tripId}, its stops subcollection, and users/{uid}/visited/{destinationId}. Private records are owner-scoped. Planner writes use a revision number and a transaction; stale edits require reopening the trip. Saving requires a usable network connection. Stop overlap and aggregate estimates are validated/calculated in the app; Firestore rules enforce ownership, field types, limits, individual stop times and revision advancement. A personal itinerary is user-authored planning data, not a trusted payment quote.

One visit record is stored per catalogue destination. Updating it replaces the recorded date/notes rather than adding a multi-visit journal entry. Itinerary deletion removes its stops through the app.

