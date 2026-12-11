# Current transformation validation — 5 October 2026

| Check | Current result |
| --- | --- |
| Standalone Dart source analysis of lib, test and tool | No issues found |
| Dart formatting | Completed |
| Pure Dart planner/discovery and all package-template checks | Passed, including inclusive end-date/year/leap-day boundaries |
| Node catalogue tests | All 7 passed |
| Flutter dependency resolution for the new preference plugin | Not run; requires flutter pub get locally |
| Flutter widget/unit suite | Authored and statically analyzed; not executed for this version |
| Screenshots, browser release build, Android build/device, iOS build/device | Not executed for this version |
| Live Firebase/OAuth and emulator integration | Not executed for this version |

Source analysis used Dart 3.13.5, Flutter 3.47.6 framework/engine library sources, locked package source versions, and shared_preferences 2.5.5 source. This is source/type validation, not a Flutter build or dependency-solver result.

The standalone domain executable validates costs, overlaps, bounded days/travelers, stop identities, midnight limits, currencies, search/filter/recommendation behavior and every bundled package schedule. The current addition validates inclusive one-day, year-boundary and leap-day end dates. Seven Node tests validate the supplied catalogue and all package schedules.

New tests in theme_preferences_test.dart cover restoration into a fresh container, unknown preferences, delayed startup versus a manual choice, failed save rollback, and rapid changes written in order. New travel_cards_test.dart covers loaded destination/package cards at widths 320/800/1440, light/dark appearance and text scales 1/2. Existing auth/form/navigation/planner tests remain. These Flutter-dependent tests have not run here, so layout and persistence-on-device passes are not claimed.

Automatic approval review rejected Flutter SDK startup because it attempted to access a cloud instance metadata endpoint. Flutter runtime tooling was not retried through an alternate route. The safe source and pure-domain checks above were completed instead.

On a configured development machine, resolve dependencies and run flutter analyze, flutter test and flutter run. Check real registration/login/logout and restored sessions, Google OAuth, wishlist changes, itinerary create/edit/delete and overlaps, booking retry/cancel, visit/profile updates, both themes/system brightness and preference after restart. Check small phones, landscape, keyboard-open forms, larger text, offline failures and image fallbacks. A device/API test is needed to verify plugin registration and live Firebase configuration.

Older validation reports describe earlier versions. Their test/build results do not establish execution of this transformation. No live backend data, auth providers or deployed rules were modified during this work.
