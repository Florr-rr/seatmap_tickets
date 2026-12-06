import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/event.dart';
import '../models/seat.dart';

class EventService {
  EventService(this._db);

  final FirebaseFirestore _db;

  Stream<List<Event>> watchEvents() => _db
      .collection('events')
      .orderBy('startsAt')
      .snapshots()
      .map((s) => s.docs.map(Event.fromDoc).toList());

  /// No orderBy here on purpose: it would need a composite index.
  Stream<List<Event>> watchOrganiserEvents(String organiserId) => _db
      .collection('events')
      .where('organiserId', isEqualTo: organiserId)
      .snapshots()
      .map((s) {
        final list = s.docs.map(Event.fromDoc).toList();
        list.sort((a, b) => a.startsAt.compareTo(b.startsAt));
        return list;
      });

  /// Creates a ready-to-sell demo event with 210 seats so the app can be
  /// tried straight away. The real "create event" form comes later.
  Future<Event> createDemoEvent(AppUser organiser) async {
    const sections = [
      SeatSection(id: 'A', name: 'Floor A · Premium', price: 45000, rows: 5, seatsPerRow: 10, color: 0xFFF5B83D),
      SeatSection(id: 'B', name: 'Floor B · Standard', price: 30000, rows: 6, seatsPerRow: 10, color: 0xFF0066D6),
      SeatSection(id: 'C', name: 'Floor C · Value', price: 20000, rows: 6, seatsPerRow: 10, color: 0xFF2ECC9A),
      SeatSection(id: 'D', name: 'Balcony', price: 12000, rows: 4, seatsPerRow: 10, color: 0xFF7C8CF8),
    ];
    final now = DateTime.now();
    final startsAt = DateTime(now.year, now.month, now.day, 19, 30)
        .add(const Duration(days: 14));

    final ref = _db.collection('events').doc();
    final event = Event(
      id: ref.id,
      name: 'Kigali Jazz Nights',
      venue: 'Grand Hall, Kigali',
      startsAt: startsAt,
      organiserId: organiser.uid,
      sections: sections,
    );
    await ref.set(event.toMap());

    // Firestore allows 500 writes per batch.
    var batch = _db.batch();
    var count = 0;
    for (final sec in sections) {
      for (var r = 0; r < sec.rows; r++) {
        for (var n = 1; n <= sec.seatsPerRow; n++) {
          final row = rowLetter(r);
          final seat = Seat(
            id: Seat.idFor(sec.id, row, n),
            sectionId: sec.id,
            sectionName: sec.name,
            row: row,
            number: n,
            price: sec.price,
            status: SeatStatus.available,
          );
          batch.set(ref.collection('seats').doc(seat.id), seat.toNewDoc());
          count++;
          if (count == 400) {
            await batch.commit();
            batch = _db.batch();
            count = 0;
          }
        }
      }
    }
    if (count > 0) await batch.commit();
    return event;
  }
}
