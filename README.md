# Travel Mate

A Flutter travel companion app for discovering destinations, saving places, planning itineraries, and sending booking requests. It includes Firebase authentication and Firestore-backed travel features.

## Features

- Discover destinations and travel packages
- View destination details and photo galleries
- Sign up and sign in with email/password or Google
- Save destinations to wishlists and record visited places
- Create and manage private trip itineraries
- Customize package plans and send or cancel booking requests
- Edit your profile and profile photo
- Switch between light, dark, and system appearance
- Admin dashboard for managing listings and reviewing user and booking records

## Built with

- Flutter and Dart
- Firebase Authentication
- Cloud Firestore
- Firebase Cloud Messaging
- Riverpod for state management
- GoRouter for navigation
- Shared Preferences for saved appearance settings

## Run locally

1. Clone this repository:

   ```bash
   git clone https://github.com/shubhdhruv222-crypto/Travel-mate.git
   ```

2. Open the project folder in Android Studio or VS Code.
3. Install the Flutter dependencies:

   ```bash
   flutter pub get
   ```

4. Configure Firebase for your own project. Review `BACKEND_SETUP.md` and update the generated Firebase configuration for your platforms as needed.
5. Start the app on a connected device or emulator:

   ```bash
   flutter run
   ```

## Notes

- Prices and ratings in the bundled sample catalogue are demonstration data.
- Booking actions submit requests; they do not process payments or confirm reservations.
- See `BACKEND_SETUP.md` for Firebase setup. `UPGRADE.md` documents the earlier planner and catalogue upgrade.
