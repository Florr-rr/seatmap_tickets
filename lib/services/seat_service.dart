import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/seat.dart';

class SeatTakenException implements Exception {
  SeatTakenException(this.seatIds);

  final List<String> seatIds;

  @override
  String toString() => 'Seat taken: ${seatIds.join(', ')}';
}

/// The seat race.
///
/// Two buyers tapping the same seat at the same moment both run a Firestore
/// TRANSACTION. Firestore retries the loser, which then sees the seat as held
/// by the winner and throws [SeatTakenException]. Everyone else sees the lock
/// instantly because [watchSeats] is a live stream.
class SeatService {
  SeatService(this._db);

  final FirebaseFirestore _db;

  static const holdDuration = Duration(minutes: 3);
  static const maxSeats = 4;

  CollectionReference<Map<String, dynamic>> _seats(String eventId) =>
      _db.collection('events').doc(eventId).collection('seats');

  Stream<List<Seat>> watchSeats(String eventId) =>
      _seats(eventId).snapshots().map((s) => s.docs.map(Seat.fromDoc).toList());

  /// Holds seats for [holdDuration]. All or nothing: if any seat is taken,
  /// nothing is held and [SeatTakenException] says which ones.
  Future<DateTime> holdSeats({
    required String eventId,
    required List<String> seatIds,
    required String uid,
  }) {
    return _db.runTransaction<DateTime>((tx) async {
      final refs = seatIds.map((id) => _seats(eventId).doc(id)).toList();

      // Firestore needs every read to happen before any write.
      final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final r in refs) {
        snaps.add(await tx.get(r));
      }

      final now = DateTime.now();
      final taken = <String>[];
      for (final s in snaps) {
        if (!s.exists) {
          taken.add(s.id);
          continue;
        }
        if (Seat.fromDoc(s).stateFor(uid, now) == SeatState.taken) {
          taken.add(s.id);
        }
      }
      if (taken.isNotEmpty) throw SeatTakenException(taken);

      final expires = now.add(holdDuration);
      for (final r in refs) {
        tx.update(r, {
          'status': 'held',
          'holdBy': uid,
          'holdExpiresAt': Timestamp.fromDate(expires),
        });
      }
      return expires;
    });
  }

  /// Gives back seats this user holds. Seats held by someone else, or already
  /// sold, are left alone, so calling this twice is harmless.
  Future<void> releaseSeats({
    required String eventId,
    required List<String> seatIds,
    required String uid,
  }) {
    return _db.runTransaction<void>((tx) async {
      final refs = seatIds.map((id) => _seats(eventId).doc(id)).toList();
      final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final r in refs) {
        snaps.add(await tx.get(r));
      }
      for (var i = 0; i < refs.length; i++) {
        final s = snaps[i];
        if (!s.exists) continue;
        final data = s.data()!;
        if (data['status'] == 'held' && data['holdBy'] == uid) {
          tx.update(refs[i], {
            'status': 'available',
            'holdBy': FieldValue.delete(),
            'holdExpiresAt': FieldValue.delete(),
          });
        }
      }
    });
  }
}
