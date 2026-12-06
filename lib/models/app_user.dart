import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { buyer, organiser, staff }

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;

  /// Organisers and door staff both use the scanner.
  bool get canScan => role == UserRole.staff || role == UserRole.organiser;
  bool get isOrganiser => role == UserRole.organiser;

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return AppUser(
      uid: d.id,
      name: (m['name'] ?? '') as String,
      email: (m['email'] ?? '') as String,
      role: UserRole.values.firstWhere(
        (r) => r.name == m['role'],
        orElse: () => UserRole.buyer,
      ),
    );
  }
}
