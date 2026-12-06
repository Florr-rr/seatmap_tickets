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