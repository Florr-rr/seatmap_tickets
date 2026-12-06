import 'package:flutter_test/flutter_test.dart';
import 'package:seatmap_tickets/models/ticket.dart';
import 'package:seatmap_tickets/services/qr_codec.dart';

Ticket _ticket({int version = 0, String secret = 'secret-one'}) => Ticket(
      id: 't1',
      eventId: 'e1',
      eventName: 'Show',
      eventStartsAt: DateTime(2030),
      seatId: 'A-A-1',
      seatLabel: 'Section A · Row A · Seat 1',
      price: 100,
      ownerId: 'u1',
      ownerName: 'Ann',
      version: version,
      status: TicketStatus.valid,
      secret: secret,
      transferCount: 0,
    );

void main() {
  final now = DateTime.utc(2030, 1, 1, 12, 0, 5);

  test('a fresh code verifies', () {
    final raw = QrCodec.encode(_ticket(), now: now);
    final p = QrCodec.parse(raw)!;
    expect(QrCodec.verify(p, 'secret-one', now: now), isTrue);
  });

  test('a screenshot goes stale after a couple of windows', () {
    final raw = QrCodec.encode(_ticket(), now: now);
    final p = QrCodec.parse(raw)!;
    final later = now.add(const Duration(seconds: 100));
    expect(QrCodec.verify(p, 'secret-one', now: later), isFalse);
  });

  test('one window of clock drift is tolerated', () {
    final raw = QrCodec.encode(_ticket(), now: now);
    final p = QrCodec.parse(raw)!;
    expect(QrCodec.verify(p, 'secret-one', now: now.add(const Duration(seconds: 30))), isTrue);
  });

  test('a code signed with another secret is rejected (transfer replaces the secret)', () {
    final raw = QrCodec.encode(_ticket(), now: now);
    final p = QrCodec.parse(raw)!;
    expect(QrCodec.verify(p, 'secret-two', now: now), isFalse);
  });

  test('a tampered version is rejected', () {
    final raw = QrCodec.encode(_ticket(version: 0), now: now);
    final forged = raw.replaceFirst('|0|', '|1|');
    final p = QrCodec.parse(forged)!;
    expect(QrCodec.verify(p, 'secret-one', now: now), isFalse);
  });

  test('garbage is not parsed', () {
    expect(QrCodec.parse('hello'), isNull);
    expect(QrCodec.parse('SM1|a|b|c|d'), isNull);
  });
}
