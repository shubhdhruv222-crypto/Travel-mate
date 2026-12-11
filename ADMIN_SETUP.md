# TravelMate admin panel

Restart the app and sign in with **admin@gmail.com** using the password configured in Firebase Authentication. Admin sign-in opens **Your admin work** directly. You can also open **Profile → Admin panel** or `/#/admin`.

The panel includes a responsive desktop sidebar and mobile navigation; pending-work and catalogue-readiness cards; an earliest-departure booking review queue; quick add actions; recent admin activity; catalogue search, filters and sort; selected-item bulk publish/archive actions; live counts; searchable destinations and packages; add/edit forms with categories, groups, gallery, highlights, INR budgets, inclusions and day plans; publish/archive; permanent deletion of inactive listings; booking review (approve, reject, cancel); user-directory profile editing; user trips with saved stop details, destination-linked wishlists, visited-place memories, and per-user booking review.

Approving a booking records a review decision; it does not charge money, reserve inventory or issue tickets. Personal itineraries and booking history are preserved when deleting a catalogue listing. Firebase Authentication passwords and account deletion remain in Firebase Console.

## Permissions

Admin access requires both the Firebase Authentication boolean custom claim `admin: true` and a trusted `adminAccess/{uid}` document with `enabled: true`. Only privileged project tooling can write access grants. Disabling a grant immediately blocks admin operations even while an older signed ID token is cached. It cannot be assigned through profile writes or URL changes. Both the UI and deployed Firestore rules enforce access. Keep client Firebase configuration public as usual; never put service-account keys in the app.

From this project, authenticated as a Firebase project administrator:

```powershell
firebase login
node backend/admin-access.mjs --project travelmate-app-shubh --email admin@gmail.com
node backend/admin-access.mjs --project travelmate-app-shubh --email admin@gmail.com --apply
firebase deploy --project travelmate-app-shubh --only firestore:rules
```

The first Node command previews the exact account. `--apply` updates and verifies the claim while preserving other claims. The account must already exist in Firebase Authentication. Add `--revoke --apply` to remove admin access. Sign out and sign in again after a claim change, or open `/#/admin` and choose Refresh access. The live grant check blocks revoked admin operations immediately; sign out and sign in again to refresh the visible account state.

## Branding

`assets/branding/travelmate-logo.jpg` is the supplied logo. `web/favicon.png` and the web app icons are resized PNG copies. The favicon link includes a version parameter to invalidate old browser cache. The Google sign-in image is bundled locally as `assets/branding/google-g.png` from Google's official branding page: https://developers.google.com/identity/branding-guidelines

## Checks

```powershell
flutter analyze --no-pub
flutter test --no-pub --concurrency=1
cd backend
npm ci --ignore-scripts
npm run test:rules
```

Rules tests include ordinary-user denial, forged admin claim types, validated catalogue writes, inactive deletion, booking transition/price protection, collection-group access and profile privilege protection.

## Account handover

`backend/manage-admin-account.mjs` creates or updates the requested Firebase email/password account, preserves its UID/data if it already exists, verifies its password login and access to protected admin data, then disables the previous administrator. Passwords are read from stdin and are never stored in application source or printed in tool output.

For a future transfer, first preview the exact accounts:

```powershell
node backend/manage-admin-account.mjs --project travelmate-app-shubh --email NEW_ADMIN_EMAIL --previous-email PREVIOUS_ADMIN_EMAIL
```

Use a secure PowerShell credential prompt to supply a password when applying the transfer. Do not put passwords in source files, command-line arguments or committed scripts.

## Admin work and history

The default admin page shows outstanding booking reviews, unpublished listings, and actual recent saved changes. Selecting a task opens the relevant filtered management section. Admin section URLs are restorable, for example `/#/admin?section=bookings`.

Catalogue changes, booking reviews, profile edits, and their activity entries commit in the same transaction. Activity is private to active admins, uses server timestamps, and is append-only through client rules. Bulk operations are limited to 100 selected listings; missing/deleted records abort the transaction.


## User records and booking decisions

Open **Users**, then use the **Bookings** or **Wishlist** shortcut, or **View trips & activity** for all four tabs. Search within the selected user's records. Wishlist entries resolve the saved destination ID to its current catalogue name, country, publication state and daily budget. View destination opens a preview; Manage destination opens its catalogue editor. Removed destinations show an unavailable message while preserving the saved record. Trips open a read-only itinerary with ordered days, times, costs and notes; visited places show the traveler's date, rating, spending and note.

Bookings under a user and the main Bookings section share the same review controls. Requested bookings support Approve, Reject and Cancel; approved bookings support Cancel; rejected and cancelled bookings remain history. Each change requires confirmation, updates from Firestore, and writes the existing admin activity record atomically. Technical request identifiers are inside Request details. The dashboard's individual Review button opens that exact booking and follows live status changes. Its View queue action opens all pending requests.

This update uses existing admin read permissions and booking transition rules. No new Firebase deployment is needed when the existing admin rules are already deployed. Hot restart the Flutter application after pulling in these UI changes.
