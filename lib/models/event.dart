import 'package:cloud_firestore/cloud_firestore.dart';

String rowLetter(int index) => String.fromCharCode(65 + index);

class SeatSection {
  const SeatSection({
    required this.id,
    required this.name,
    required this.price,
    required this.rows,
    required this.seatsPerRow,
    required this.color,
  });

  final String id;
  final String name;
  final int price; // RWF per seat
  final int rows;
  final int seatsPerRow;
  final int color; // ARGB int

  int get capacity => rows * seatsPerRow;

  factory SeatSection.fromMap(Map<String, dynamic> m) => SeatSection(
        id: m['id'] as String,
        name: m['name'] as String,
        price: (m['price'] as num).toInt(),
        rows: (m['rows'] as num).toInt(),
        seatsPerRow: (m['seatsPerRow'] as num).toInt(),
        color: (m['color'] as num).toInt(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'price': price,
        'rows': rows,
        'seatsPerRow': seatsPerRow,
        'color': color,
      };
}

class Event {
  const Event({
    required this.id,
    required this.name,
    required this.venue,
    required this.startsAt,
    required this.organiserId,
    required this.sections,
  });

  final String id;
  final String name;
  final String venue;
  final DateTime startsAt;
  final String organiserId;
  final List<SeatSection> sections;

  int get capacity => sections.fold(0, (sum, s) => sum + s.capacity);
  int get fromPrice =>
      sections.map((s) => s.price).reduce((a, b) => a < b ? a : b);

  factory Event.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return Event(
      id: d.id,
      name: m['name'] as String,
      venue: m['venue'] as String,
      startsAt: (m['startsAt'] as Timestamp).toDate(),
      organiserId: m['organiserId'] as String,
      sections: ((m['sections'] ?? []) as List)
          .map((e) => SeatSection.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'venue': venue,
        'startsAt': Timestamp.fromDate(startsAt),
        'organiserId': organiserId,
        'sections': sections.map((s) => s.toMap()).toList(),
      };
}
