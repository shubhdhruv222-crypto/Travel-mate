# Booking, Profile, and Planner UI update

## Updated Dart structure

- `lib/features/bookings/presentation/screens/bookings_screen.dart`: modern request list and reusable `BookingRequestCard`. Status, departure, travelers, estimated total, selectable reference and request notice remain visible.
- `lib/features/travel/presentation/travel_actions.dart`: package booking sheet adds a destination photo, inclusion chips, clearer pricing and full-width request action. Existing `_book`, favorite writes, request IDs, retry rules, date limits, traveler limits and repository calls are preserved.
- `lib/features/profile/presentation/screens/profile_screen.dart`: account header, grouped travel links, settings, appearance controls, help and sign-out. Existing profile editing, providers and navigation remain connected. My bookings now opens the existing Booking screen.
- `lib/features/profile/presentation/widgets/editable_profile_avatar.dart`: tappable avatar opens a photo-library picker or removes the selected photo. Shows progress and handles cancel, permission/plugin failures and invalid images.
- `lib/features/profile/data/profile_photo_repository.dart`: account-isolated device persistence, image validation/normalization and interrupted Android picker recovery when Profile opens. Existing Firebase photo URL or initials remain the fallback.
- `lib/core/widgets/planner_button_style.dart`: explicit horizontal/vertical padding, minimum height, rounded clipped ripple and standard elevation with a pressed state.
- `lib/features/planner/presentation/itineraries_screen.dart`: Plan a trip now lives in a dedicated safe bottom action area.
- `lib/features/planner/presentation/itinerary_editor_screen.dart`: add/save actions use the shared button style; the day-plan heading wraps independently of Add stop.

## Dependencies and platform setup

Added `image_picker: ^1.2.3` and resolved its dependencies in `pubspec.lock`. Added the iOS photo-library purpose description and macOS user-selected file entitlement. Gallery selection uses the existing Android manifest; broad storage permissions are not added. Setup follows https://pub.dev/packages/image_picker.

## Photo persistence

Selected photos persist per Firebase UID on this device, including after restarting. They do not sync across devices and are cleared if app data is cleared. This avoids introducing a Firebase Storage service or changing Firestore documents/rules. The picker clearly describes device-local persistence. Original images over 10 MB or normalized images over 2 MB are rejected; selected images are decoded and stored as PNG thumbnails rather than relying on temporary picker paths.

## Validation scope

Widget coverage includes narrow-screen Booking cards, cancellation callbacks, scaled text in light/dark mode, planner buttons while pressed, booking-sheet traveler adjustment/date validation and local photo account isolation/removal/corruption fallback. Existing authentication, navigation, planner and theme tests are retained.

Live Firebase operations and Android/iOS native picker permission flows still require device verification. No Firebase rules or deployment changes are required.
