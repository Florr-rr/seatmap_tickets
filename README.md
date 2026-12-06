![Seatly poster](poster.png)

# Seatly

Pick your exact seat, lock it live for everyone, and get a QR ticket that can't be copied. Seatly is a ticketing app for event buyers, organisers and door staff.

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)
![Provider](https://img.shields.io/badge/State-Provider-5C6BC0)

## Download

[Download the APK](https://github.com/Florr-rr/seatmap_tickets/releases/latest)

Open the link on your Android phone, download `app-debug.apk`, and allow installs from your browser or file manager when Android asks.

## Features

**Buyers**
- Sign up and log in with email and password
- Browse events and see sections with their prices
- Live seat map: a seat taken by anyone locks for everyone
- 3-minute seat hold with a countdown, up to 4 seats per order
- Checkout with simulated payment (mobile money or card)
- Ticket with a QR code that changes every 30 seconds, so a screenshot stops working
- Transfer a ticket to another account: the old QR becomes void and a new one is issued

**Organisers and door staff**
- Dashboard with sold/capacity, revenue, entered, rejected scans and sales per section
- Create a demo event
- Camera scanner with gate selection
- Green "Valid" result on the first scan and red "Already used, at time and gate" on any repeat

## Screenshots

**Buyer**

<img src="screenshots/login.jpg" width="200"> <img src="screenshots/event_details.jpg" width="200"> <img src="screenshots/seatmap.jpg" width="200"> <img src="screenshots/checkout.png" width="200">

<img src="screenshots/payment_success.png" width="200"> <img src="screenshots/my_tickets.png" width="200"> <img src="screenshots/live_qr.png" width="200"> <img src="screenshots/used_ticket.png" width="200">

**Organiser and door staff**

<img src="screenshots/organiser_dashboard.jpg" width="200"> <img src="screenshots/scanner_valid.jpg" width="200">

## How it is built

- **Framework:** Flutter (Dart)
- **Backend:** Firebase Authentication (email and password) and Cloud Firestore
- **State management:** Provider
- **Seat locking and scanning:** Firestore transactions, so two people can never take the same seat, and a ticket can be scanned as valid only once
- **QR codes:** signed with a per-ticket secret and a 30-second time window, with a version number that increases on every transfer
- **Payment:** simulated for the demo, no real money moves

### Folder structure

```
lib/
  main.dart            App entry point, providers and the sign-in gate
  theme.dart           Colours and app theme
  firebase_options.dart
  models/              AppUser, Event, Seat, Ticket
  services/            Auth, events, seats, tickets, payment, QR codec
  screens/
    auth/              Login and sign-up
    buyer/             Events, event details, seat map, checkout, tickets
    organiser/         Dashboard and scanner
test/                  QR codec tests
firestore.rules        Firestore security rules
```

## Run it yourself

1. Install [Flutter](https://docs.flutter.dev/get-started/install) and clone the repo:
   ```
   git clone https://github.com/Florr-rr/seatmap_tickets.git
   cd seatmap_tickets
   flutter pub get
   ```
2. Create your own Firebase project, then enable **Authentication → Email/Password** and create a **Cloud Firestore** database.
3. Connect the app to your project:
   ```
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
4. In the Firestore **Rules** tab, paste the contents of `firestore.rules` and publish.
5. Run the app:
   ```
   flutter run
   ```
   Or in Chrome: `flutter run -d chrome` (the camera scanner needs a phone).
6. Build the APK:
   ```
   flutter build apk --debug
   ```

**Try it:**
1. Sign up as an **Organiser** and tap **Create demo event**.
2. Sign up as a **Buyer** on another device, pick seats, and pay.
3. Open the ticket to see the live QR.
4. On the organiser phone, open the event, tap **Start scanning**, and scan the buyer's QR.
5. Scan it a second time to see the red "Already used" result.

To make a door-staff account, set `role` to `staff` on that user's document in Firestore.

## Author

Florence Uwase, 28941
