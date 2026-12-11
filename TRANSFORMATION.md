# TravelMate transformation — 5 October 2026

## Audit findings and decisions

The existing app uses Riverpod and GoRouter, Firebase Authentication (email/password and Google), Cloud Firestore, cached remote catalogue photos, and owner-scoped profiles, wishlist, bookings, visited records and itineraries with stops. Firebase Storage is not currently integrated. There are no bundled destination photo assets; photos come from catalogue imageUrl fields. Authentication has validation, loading/error handling and duplicate-submit guards. Planner saves use revision checks, transactions and bounded days/stops; booking retries preserve request identifiers. These flows were retained.

The earlier presentation used fixed light colors throughout, tightly packed package cards and a large block of exploration filters. Trip list entries opened directly into the editor. There was no persisted appearance setting or recently viewed history. Those were the main redesign targets. Android configuration and Firebase files were inspected and preserved. Android Google OAuth still depends on registered signing fingerprints and a suitable google-services.json; the included configuration has no Android OAuth client entry. No console settings, signing keys, deployed rules or live user data were changed.

## Implemented

- Centralized semantic ThemeData for light and dark appearance across screens, forms, dialogs and navigation. System mode follows device brightness; Profile offers Light/Dark/System. SharedPreferencesAsync persists the choice locally. Startup restores it before the app appears; storage failure falls back safely. Writes are serialized, and failed saves roll back to the last persisted choice.
- Redesigned home with greeting, real search, featured/trending/recommended/hidden-gem destinations, category chips, create-trip action, upcoming trip and ready-made packages. Recommendations retain the existing wishlist/visit scoring and use live catalogue data. Recently explored history is limited to eight entries in the current session and resets on account change.
- Responsive destination cards with cached image, name, location, description, category, rating, daily estimate and favorite action. Package cards switch between vertical and horizontal presentation and wrap metadata/actions on smaller screens. Card height accommodates device text scaling.
- Exploration keeps all original category/group/currency/budget/sort/hot-deal/hide-visited filters inside an expandable panel. Search can be cleared. Results use an adaptive one/two/three-column grid; reset and empty results remain functional.
- Destination details use a pinned SliverAppBar, hero photo transitions, a bottom Add to Trip/save action area, visit record action, related destinations and practical catalogue information. Copy destination info writes name/location/description to the clipboard. Optional highlights, attractions, activities and travelTips fields display when present; missing fields are accepted. No fabricated reviews or live booking inventory were added.
- My Trips now supports title/destination/group search, budget progress and a read-only overview with dated day sections and timed activity cards. Activities can be searched and customized in the existing editor. The editor adds an inclusive end-date picker; it updates the existing 1–30 dayCount field. Existing add/edit/delete activity and trip flows remain.
- Profile retains Firebase name/email editing, statistics, saved places, trips, visits, support/privacy information and logout; it now shows the available authentication photo and appearance controls.
- Shared image placeholders/fallbacks, themed empty states, clearer service error messages, 180–200 ms image/favorite/theme transitions, accessible icon tooltips, wider touch targets and adaptive bottom navigation/desktop rail. Tabs are mounted on first visit rather than all at launch.
- Optional numeric destination metadata tolerates malformed/missing values. Planner loading checks that the second header still exists and recalculates totals from loaded stops rather than trusting stale stored estimates.
- Const constructor/literal checks were enabled and safe constant widgets restored by Dart fixes.

## Compatibility

Firebase configuration, Firestore rules/indexes, authentication repository, routes, and backend catalogue remain compatible. No Firestore migration is required. End dates derive from startDate and dayCount. Newly supported descriptive fields are optional. Theme selection is a device preference, not user data stored in Firestore. Package prices and INR/USD remain separate with no currency conversion.

One new dependency is declared: shared_preferences ^2.5.5. Run flutter pub get locally to resolve its platform packages and regenerate plugin registration. The archive retains the previous lockfile as a baseline; dependency resolution for this addition was not executed with Flutter here. Flutter SDK >=3.44 and Dart >=3.12.2 remain required by this project.

## Handoff

Extract and open the complete inner travel_mate project rather than copying only login/register files. Use lib/main.dart in your Flutter run configuration. Appearance lives under Profile. Trips open into the new timeline; use Edit or Customize to modify the plan. Existing Firebase setup documentation remains available. Read VALIDATION.md before treating this version as device-verified.
