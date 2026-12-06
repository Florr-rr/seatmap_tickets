import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class AuthService {
  AuthService(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Stream<User?> get authChanges => _auth.authStateChanges();

  Stream<AppUser?> watchUser(String uid) =>
      _db.collection('users').doc(uid).snapshots().map(
            (d) => d.exists ? AppUser.fromDoc(d) : null,
          );

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Only buyer and organiser can be chosen here. Door staff are invited by an
  /// organiser later (role change is blocked by the security rules).
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = cred.user!.uid;
    final lower = email.trim().toLowerCase();

    final batch = _db.batch();
    batch.set(_db.collection('users').doc(uid), {
      'name': name,
      'email': lower,
      'role': role.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection('directory').doc(lower), {
      'uid': uid,
      'name': name,
    });
    await batch.commit();
  }

  Future<void> signOut() => _auth.signOut();
}
