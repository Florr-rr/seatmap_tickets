import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'models/app_user.dart';
import 'screens/auth/login_screen.dart';
import 'screens/buyer/buyer_shell.dart';
import 'screens/organiser/organiser_shell.dart';
import 'services/auth_service.dart';
import 'services/event_service.dart';
import 'services/payment_service.dart';
import 'services/seat_service.dart';
import 'services/ticket_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final db = FirebaseFirestore.instance;
  runApp(
    MultiProvider(
      providers: [
        Provider(create: (_) => AuthService(FirebaseAuth.instance, db)),
        Provider(create: (_) => EventService(db)),
        Provider(create: (_) => SeatService(db)),
        Provider(create: (_) => TicketService(db)),
        Provider(create: (_) => PaymentService()),
      ],
      child: const SeatMapApp(),
    ),
  );
}

class SeatMapApp extends StatelessWidget {
  const SeatMapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Seatly',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const AuthGate(),
      // The user is provided above the Navigator so pushed screens can read it.
      builder: (context, child) => _UserScope(child: child!),
    );
  }
}

/// Shows login, or the buyer or organiser app, depending on who is signed in.
class AuthGate extends StatelessWidget {
const AuthGate({super.key});

@override
Widget build(BuildContext context) {
final auth =