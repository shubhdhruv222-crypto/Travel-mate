# Backend dependency update — 2 October 2026

The original lockfile reproduced 23 npm audit findings: 12 moderate, 10 high and 1 critical. The updated lockfile reports zero known vulnerabilities across production and development dependencies using the npm advisory database on this date. This is a dependency audit result, not a guarantee that the entire app has no security defects.

Direct dependencies are pinned to firebase-admin 14.5.0, firebase-tools 15.32.1, firebase 12.19.0 and @firebase/rules-unit-testing 5.0.2. Four targeted overrides address vulnerable transitive dependencies still selected by the upstream packages:

| Dependency | Selected version | Scope |
| --- | --- | --- |
| @grpc/grpc-js | 1.14.5 | Includes the older copy pinned by the Firebase JavaScript SDK |
| @opentelemetry/core | 2.11.0 | @google-cloud/pubsub 5.3.1 only |
| basic-ftp | 6.2.1 | Transitive FTP client |
| uuid | 11.1.1 | Global fallback retains CommonJS support. universal-analytics keeps its already patched uuid 14.0.2. Replaces the version-scoped gaxios override that did not survive installation on the user's machine. |

Recheck these overrides when upgrading the upstream packages. Do not remove them without rerunning npm audit and the emulator tests. The OpenTelemetry, FTP and UUID overrides cross upstream major-version ranges; the supported TravelMate workflows were tested, but unrelated Firebase CLI features were not exhaustively tested.

To repair an already extracted project from the earlier archive, run `npm.cmd pkg set overrides.uuid=11.1.1 overrides.universal-analytics.uuid=14.0.2`, then `npm.cmd install` and `npm.cmd audit` from backend. This adds the global override and the patched analytics exception while retaining the other security overrides. There is no need to repeat a clean installation after a successful install just to launch the app.

Requirements: Node.js 22 or newer; Java 21 or newer for the Firebase emulator. The seed command itself does not need Java.

The global UUID repair was checked with npm 12.2.0: installation and clean-install lockfile validation succeeded, npm ls uuid had no invalid packages, npm audit reported zero findings, and all 16 backend tests passed with the resolved dependency versions. Install-script policy warnings also occurred during this check; the seed and Firestore workflows passed without blanket script approval.

From this folder on Windows:

```powershell
npm.cmd ci
npm.cmd audit
npm.cmd test
npm.cmd run test:rules
```

The upgraded suite runs 7 catalogue tests, 18 security-rule tests and a seed/upgrade integration test. It verifies that all 22 sample listings are created, existing administrator edits survive repeated seeding, and the upgrade fills absent metadata while retaining edited titles, descriptions and prices. The rules suite covers itineraries, visits, INR bookings and a full 60-stop atomic save. All integration writes use the isolated demo-travelmate emulator project.

Installation deprecation warnings and install-script policy notices are separate from npm vulnerability findings. Do not approve unknown install scripts wholesale. If an installation fails, inspect the named package and error first.

Keep the existing service-account environment variables in your terminal and run `npm.cmd run upgrade:catalog` to add the new sample listings and missing metadata. Then return to the Flutter project root and run `flutter run -d chrome --web-port=5001`. See UPGRADE.md.
