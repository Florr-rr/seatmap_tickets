import 'package:cloud_firestore/cloud_firestore.dart';

enum TicketStatus { valid, used }

class Ticket {
  const Ticket({
    required this.id,
    required this.eventId,
    required this.eventName,
    required this.eventStartsAt,
    required this.seatId,
    required this.seatLabel,
    required this.price,
    required this.ownerId,
    required this.ownerName,
    required this.version,
    required this.status,
    required this.secret,
    required this.transferCount,
    this.usedAt,
    this.usedGate,
  });

  final String id;
  final String eventId;
  final String eventName;
  final DateTime eventStartsAt;
  final String seatId;
  final String seatLabel;
  final int price;
  final String ownerId;
  final String ownerName;

  /// Goes up by one on every transfer. A QR made for an older version is dead.
  final int version;
  final TicketStatus status;

  /// Per-ticket key used to sign the rotating QR code. Replaced on transfer.
  final String secret;
  final int transferCount;
  final DateTime? usedAt;
  final String? usedGate;

  bool get isUsed => status == TicketStatus.used;

  factory Ticket.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return Ticket(
      id: d.id,
      eventId: m['eventId'] as String,
      eventName: m['eventName'] as String,
      eventStartsAt: (m['eventStartsAt'] as Timestamp).toDate(),
      seatId: m['seatId'] as String,
      seatLabel: m['seatLabel'] as String,
      price: (m['price'] as num).toInt(),
      ownerId: m['ownerId'] as String,
      ownerName: (m['ownerName'] ?? '') as String,
      version: (m['version'] as num).toInt(),
      status: m['status'] == 'used' ? TicketStatus.used : TicketStatus.valid,
      secret: m['secret'] as String,
      transferCount: (m['transferCount'] as num?)?.toInt() ?? 0,
      usedAt: (m['usedAt'] as Timestamp?)?.toDate(),
      usedGate: m['usedGate'] as String?,
    );
  }
}
