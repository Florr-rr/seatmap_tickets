import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
final _name = TextEditingController();
final _email = TextEditingController();
final _password = TextEditingController();
bool _signUp = false;
UserRole _role = UserRole.buyer;
bool _busy = false;
String? _error;

@override
void dispose() {
_name.dispose();
_email.dispose();
_password.dispose();
super.dispose();
}

Future<void> _submit() async {
setState(() {
_busy = true;
_error = null;
});
final auth = context.read<AuthService>();
try {
if (_signUp) {
if (_name.text.trim().isEmpty) {
throw FirebaseAuthException(code: 'name', message: 'Please enter your name.');
}
await auth.signUp(
name: _name.text.trim(),