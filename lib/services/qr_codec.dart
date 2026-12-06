import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/ticket.dart';

/// What the QR code carries once decoded.
class QrPayload {
  const QrPayload({
    required this.ticketId,
    required this.version,
    required this.window,
    required this.mac,
  });

  final String ticketId;
  final int version;
  final int window;
  final String mac;
}

/// Builds and checks the rotating QR code.
///
/// Payload: `SM1|ticketId|version|window|mac`
///  - `version` rises on every transfer, so an old owner's code is dead.
///  - `window` is the current 30 second slot. A screenshot goes stale after
///    about a minute because the scanner only accepts the current slot and
///    one slot either side (clock drift).
///  - `mac` is an HMAC-SHA256 of the above, keyed with the ticket's secret.
///    Nobody can invent a valid code without the secret.
class QrCodec {
  static const int windowSeconds = 30;
  static const String prefix = 'SM1';

  static int windowFor(DateTime t) =>
      t.toUtc().millisecondsSinceEpoch ~/ 1000 ~/ windowSeconds;

  static int secondsLeftInWindow(DateTime t) {
    final elapsed = (t.toUtc().millisecondsSinceEpoch ~/ 1000) % windowSeconds;
    return windowSeconds - elapsed;
  }

  static String _mac(String secret, String ticketId, int version, int window) {
    final key = utf8.encode(secret);
    final msg = utf8.encode('$ticketId|$version|$window');
    final bytes = Hmac(sha256, key).convert(msg).bytes;
    return base64Url.encode(bytes.sublist(0, 9)).replaceAll('=', '');
  }

  static String encode(Ticket t, {DateTime? now}) {
    final w = windowFor(now ?? DateTime.now());
    return '$prefix|${t.id}|${t.version}|$w|${_mac(t.secret, t.id, t.version, w)}';
  }

  /// Returns null when the text is not a SeatMap code at all.
  static QrPayload? parse(String raw) {
    final parts = raw.trim().split('|');
    if (parts.length != 5 || parts[0] != prefix) return null;
    final version = int.tryParse(parts[2]);
    final window = int.tryParse(parts[3]);
    if (version == null || window == null || parts[1].isEmpty) return null;
    return QrPayload(
      ticketId: parts[1],
      version: version,
      window: window,
      mac: parts[4],
    );
  }

  /// True when the signature is right AND the code is fresh.
  static bool verify(
    QrPayload p,
    String secret, {
    DateTime? now,
    int tolerance = 1,
  }) {
    final current = windowFor(now ?? DateTime.now());
    if ((current - p.window).abs() > tolerance) return false;
    final expected = _mac(secret, p.ticketId, p.version, p.window);
    return _constantTimeEquals(expected, p.mac);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
