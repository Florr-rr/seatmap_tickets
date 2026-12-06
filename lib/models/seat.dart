import 'package:cloud_firestore/cloud_firestore.dart';

enum SeatStatus { available, held, sold }

/// How a seat looks to ONE user right now.
enum SeatState { free, mine, taken }

class Seat {
  const Seat({
    required this.id,
    required this.sectionId,
    required this.sectionName,
    required this.row,
    required this.number,
    required this.price,
    required this.status,
    this.holdBy,
    this.holdExpiresAt,
    this.ticketId,
  });

  final String id;
  final String sectionId;
  final String sectionName;
  final String row;
  final int number;
  final int price;
  final SeatStatus status;
  final String? holdBy;
  final DateTime? holdExpiresAt;
  final String? ticketId;

  /// Document id, e.g. "B-C-5" (section B, row C, seat 5).
  static String idFor(String sectionId, String row, int number) =>
      '$sectionId-$row-$number';

  String get label => '$sectionName · Row $row · Seat $number';
  String get shortLabel => '$row$number';

  /// A hold only counts until it expires. Expiry is checked lazily, here and
  /// inside the hold transaction, so no server job is needed to free seats.
  SeatState stateFor(String uid, DateTime now) {
    if (status == SeatStatus.sold) return SeatState.taken;
    final live = status == SeatStatus.held &&
        holdExpiresAt != null &&
        holdExpiresAt!.isAfter(now);
    if (live) return holdBy == uid ? SeatState.mine : SeatState.taken;
    return SeatState.free;
  }

  factory Seat.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return Seat(
      id: d.id,
      sectionId: m['sectionId'] as String,
      sectionName: m['sectionName'] as String,
      row: m['row'] as String,
      number: (m['number'] as num).toInt(),
      price: (m['price'] as num).toInt(),
      status: SeatStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => SeatStatus.available,
      ),
      holdBy: m['holdBy'] as String?,
      holdExpiresAt: (m['holdExpiresAt'] as Timestamp?)?.toDate(),
      ticketId: m['ticketId'] as String?,
    );
  }

  Map<String, dynamic> toNewDoc() => {
        'sectionId': sectionId,
        'sectionName': sectionName,
        'row': row,
        'number': number,
        'price': price,
        'status': 'available',
      };
}
