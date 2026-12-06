import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../models/app_user.dart';
import '../models/event.dart';
import '../models/seat.dart';
import '../models/ticket.dart';
import 'qr_codec.dart';

class PurchaseException implements Exception {
  PurchaseException(this.message);
  final String message;
  @override
  String toString() => message;
}

class TransferException implements Exception {
  TransferException(this.message);
  final String message;
  @override
  String toString() => message;
}

enum ScanOutcome { valid, alreadyUsed, invalid }

class ScanResult {
  const ScanResult({
    required this.outcome,
    required this.title,
    this.detail,
    this.seatLabel,
    this.holderName,
  });

  final ScanOutcome outcome;
  final String title;
  final String? detail;
  final String? seatLabel;
  final String? holderName;
}

class TicketService {
  TicketService(this._db);

  final FirebaseFirestore _db;

  static const maxTransfers = 2;
  static const transferCutoff = Duration(hours: 6);

  CollectionReference<Map<String, dynamic>> get _tickets =>
      _db.collection('tickets');

  Stream<List<Ticket>> watchMyTickets(String uid) => _tickets
      .where('ownerId', isEqualTo: uid)
      .snapshots()
      .map((s) {
        final list = s.docs.map(Ticket.fromDoc).toList();
        list.sort((a, b) => a.eventStartsAt.compareTo(b.eventStartsAt));
        return list;
      });

  Stream<Ticket> watchTicket(String id) =>
      _tickets.doc(id).snapshots().map(Ticket.fromDoc);

  Stream<List<Ticket>> watchEventTickets(String eventId) => _tickets
      .where('eventId', isEqualTo: eventId)
      .snapshots()
      .map((s) => s.docs.map(Ticket.fromDoc).toList());

  Stream<List<Map<String, dynamic>>> watchEventScans(String eventId) => _db
      .collection('scans')
      .where('eventId', isEqualTo: eventId)
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()).toList());

  static String _newSecret() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(18, (_) => rnd.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  // ---------------------------------------------------------------------
  // BUY: held seat -> sold seat + one ticket per seat, in one transaction.
  // ---------------------------------------------------------------------
  Future<List<Ticket>> purchase({
    required Event event,
    required List<Seat> seats,
    required AppUser buyer,
  }) {
    return _db.runTransaction<List<Ticket>>((tx) async {
      final seatRefs = seats
          .map((s) => _db
              .collection('events')
              .doc(event.id)
              .collection('seats')
              .doc(s.id))
          .toList();

      final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final r in seatRefs) {
        snaps.add(await tx.get(r));
      }

      final now = DateTime.now();
      for (final s in snaps) {
        final seat = s.exists ? Seat.fromDoc(s) : null;
        if (seat == null || seat.stateFor(buyer.uid, now) != SeatState.mine) {
          throw PurchaseException(
            'Your hold on seat ${seat?.shortLabel ?? s.id} has expired. '
            'Please pick your seats again.',
          );
        }
      }

      final created = <Ticket>[];
      for (var i = 0; i < seats.length; i++) {
        final seat = Seat.fromDoc(snaps[i]);
        final ticketRef = _tickets.doc();
        final secret = _newSecret();
        tx.set(ticketRef, {
          'eventId': event.id,
          'eventName': event.name,
          'eventStartsAt': Timestamp.fromDate(event.startsAt),
          'seatId': seat.id,
          'seatLabel': seat.label,
          'price': seat.price,
          'ownerId': buyer.uid,
          'ownerName': buyer.name,
          'version': 1,
          'status': 'valid',
          'secret': secret,
          'transferCount': 0,
          'usedAt': null,
          'usedGate': null,
          'createdAt': FieldValue.serverTimestamp(),
        });
        tx.update(seatRefs[i], {
          'status': 'sold',
          'ticketId': ticketRef.id,
          'holdBy': FieldValue.delete(),
          'holdExpiresAt': FieldValue.delete(),
        });
        created.add(Ticket(
          id: ticketRef.id,
          eventId: event.id,
          eventName: event.name,
          eventStartsAt: event.startsAt,
          seatId: seat.id,
          seatLabel: seat.label,
          price: seat.price,
          ownerId: buyer.uid,
          ownerName: buyer.name,
          version: 1,
          status: TicketStatus.valid,
          secret: secret,
          transferCount: 0,
        ));
      }
      return created;
    });
  }

  // ---------------------------------------------------------------------
  // TRANSFER: old QR dies, a new one is born.
  // ---------------------------------------------------------------------
  Future<void> transfer({
    required String ticketId,
    required AppUser from,
    required String toEmail,
  }) async {
    // Queries are not allowed inside a transaction, so look the person up first.
    final lower = toEmail.trim().toLowerCase();
    final dir = await _db.collection('directory').doc(lower).get();
    if (!dir.exists) {
      throw TransferException('No SeatMap account uses that email.');
    }
    final toUid = dir.data()!['uid'] as String;
    final toName = (dir.data()!['name'] ?? '') as String;
    if (toUid == from.uid) {
      throw TransferException("That's your own account.");
    }

    await _db.runTransaction<void>((tx) async {
      final ref = _tickets.doc(ticketId);
      final snap = await tx.get(ref);
      if (!snap.exists) throw TransferException('Ticket not found.');
      final t = Ticket.fromDoc(snap);

      if (t.ownerId != from.uid) {
        throw TransferException('This ticket is not yours to transfer.');
      }
      if (t.isUsed) {
        throw TransferException('A used ticket cannot be transferred.');
      }
      if (t.transferCount >= maxTransfers) {
        throw TransferException(
            'This ticket has reached the limit of $maxTransfers transfers.');
      }
      if (DateTime.now().isAfter(t.eventStartsAt.subtract(transferCutoff))) {
        throw TransferException(
            'Transfers close ${transferCutoff.inHours} hours before the event.');
      }

      // New owner + version + secret. Any code made for the old version, or
      // signed with the old secret, no longer verifies at the door.
      tx.update(ref, {
        'ownerId': toUid,
        'ownerName': toName,
        'version': t.version + 1,
        'secret': _newSecret(),
        'transferCount': t.transferCount + 1,
      });
      tx.set(ref.collection('history').doc(), {
        'type': 'transfer',
        'fromUid': from.uid,
        'fromName': from.name,
        'toUid': toUid,
        'toName': toName,
        'newVersion': t.version + 1,
        'at': FieldValue.serverTimestamp(),
      });
    });
  }

  // ---------------------------------------------------------------------
  // SCAN: a ticket is valid exactly once.
  // ---------------------------------------------------------------------
  Future<ScanResult> scan({
    required String raw,
    required String eventId,
    required String staffId,
    required String gate,
  }) async {
    final payload = QrCodec.parse(raw);
    if (payload == null) {
      return const ScanResult(
        outcome: ScanOutcome.invalid,
        title: 'NOT A TICKET',
        detail: 'This is not a SeatMap QR code.',
      );
    }

    final ref = _tickets.doc(payload.ticketId);
    final hhmm = DateFormat('HH:mm');

    // The transaction is what makes "exactly once" true even when two gates
    // scan the same ticket at the same instant: one wins, the other retries
    // and sees status == used.
    return _db.runTransaction<ScanResult>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        return const ScanResult(
          outcome: ScanOutcome.invalid,
          title: 'INVALID',
          detail: 'No such ticket.',
        );
      }
      final t = Ticket.fromDoc(snap);

      if (t.eventId != eventId) {
        return const ScanResult(
          outcome: ScanOutcome.invalid,
          title: 'WRONG EVENT',
          detail: 'This ticket is for a different event.',
        );
      }
      if (payload.version != t.version) {
        return const ScanResult(
          outcome: ScanOutcome.invalid,
          title: 'OLD CODE',
          detail: 'This ticket was transferred. This code is void.',
        );
      }

      void logScan(String result) {
        tx.set(_db.collection('scans').doc(), {
          'ticketId': t.id,
          'eventId': eventId,
          'staffId': staffId,
          'gate': gate,
          'result': result,
          'at': FieldValue.serverTimestamp(),
        });
      }

      if (t.isUsed) {
        logScan('alreadyUsed');
        final when = t.usedAt != null ? hhmm.format(t.usedAt!) : 'earlier';
        return ScanResult(
          outcome: ScanOutcome.alreadyUsed,
          title: 'ALREADY USED',
          detail: 'Already used, at $when'
              '${t.usedGate != null ? ' · ${t.usedGate}' : ''}',
          seatLabel: t.seatLabel,
          holderName: t.ownerName,
        );
      }

      if (!QrCodec.verify(payload, t.secret)) {
        return const ScanResult(
          outcome: ScanOutcome.invalid,
          title: 'CODE EXPIRED',
          detail: 'Screenshot or copy. Ask the holder to open the live ticket.',
        );
      }

      tx.update(ref, {
        'status': 'used',
        'usedAt': FieldValue.serverTimestamp(),
        'usedGate': gate,
      });
      logScan('valid');
      return ScanResult(
        outcome: ScanOutcome.valid,
        title: 'VALID',
        detail: 'Let them in. Entry recorded.',
        seatLabel: t.seatLabel,
        holderName: t.ownerName,
      );
    });
  }
}
