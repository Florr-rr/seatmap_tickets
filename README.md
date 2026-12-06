# Seat-Map Tickets

Flutter + Firebase (Auth, Firestore) app: event seat maps, live seat locking, rotating QR tickets, one-time door scanning, ticket transfer.

> **Status:** written but not yet compiled or run. Expect to fix small compile errors on first build.

## Set up

1. `flutter create seatmap_tickets` (project name must stay `seatmap_tickets`), then copy `lib/`, `test/`, `pubspec.yaml` and `firestore.rules` over it.
2. `flutter pub get`
3. Create a Firebase project, then run `flutterfire configure` in the project folder.
4. Firebase console: enable **Authentication → Email/Password**; create a **Firestore** database; paste `firestore.rules` into Rules and publish.
5. Android: set `minSdkVersion 21` or higher. iOS: add `NSCameraUsageDescription` to `ios/Runner/Info.plist`.
6. `flutter run`

## Try it

1. Sign up as **Organiser** → "Create demo event".
2. Sign up as **Buyer** on a second device/emulator → pick seats. A seat you hold shows as taken on the other device instantly.
3. Pay (simulated) → open the ticket. The QR changes every 30 s.
4. Organiser → event → "Start scanning" → scan the QR. Scan again: "Already used, at HH:mm".
5. Transfer the ticket to another buyer by email. The old QR is dead.

To make a door-staff account, sign up normally, then set `role` to `staff` on that user's document in `users/` in the Firebase console.

## How the hard parts work

- **Seat race:** every hold/buy is a Firestore transaction. A hold lasts 3 minutes and is checked lazily, so no cleanup job is needed.
- **No screenshots/copies:** QR = `SM1|ticketId|version|window|mac`, with a 30 s window and an HMAC keyed by a per-ticket secret. Transfer bumps `version` and replaces the secret.
- **Exactly-once entry:** scanning is a transaction that flips `valid → used`; the second scanner sees `used`.

## Known limits

- Payment is simulated; a real build would create tickets from a Cloud Function after the provider confirms.
- Staff can read ticket secrets; production should verify scans server-side.
- No offline scanning (Firestore transactions need a connection).
- Run `flutter test` for the QR tests.
