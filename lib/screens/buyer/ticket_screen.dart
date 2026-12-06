import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/app_user.dart';
import '../../models/ticket.dart';
import '../../services/qr_codec.dart';
import '../../services/ticket_service.dart';
import '../../theme.dart';

/// The ticket the buyer shows at the door. The QR code changes every 30
/// seconds, so a screenshot of it is useless a minute later.
class TicketScreen extends StatefulWidget {
  const TicketScreen({super.key, required this.ticketId});

  final String ticketId;

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  late final Stream<Ticket> _stream;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _stream = context.read<TicketService>().watchTicket(widget.ticketId);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _transfer(Ticket t) async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => const _TransferDialog(),
    );
    if (email == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<TicketService>().transfer(
            ticketId: t.id,
            from: context.read<AppUser>(),
            toEmail: email,
          );
      messenger.showSnackBar(
        const SnackBar(content: Text('Ticket transferred. Your old QR code is now void.')),
      );
      if (mounted) Navigator.of(context).pop();
    } on TransferException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Transfer failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Your ticket', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
      ),
      body: StreamBuilder<Ticket>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            // After a transfer the old owner is no longer allowed to read it.
            return const _Message(
              icon: Icons.swap_horiz,
              text: 'This ticket now belongs to someone else.',
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final t = snap.data!;
          final now = DateTime.now();
          final secondsLeft = QrCodec.secondsLeftInWindow(now);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: Color(0xFF16264F),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('ADMIT ONE',
                              style: TextStyle(color: Color(0xFF7CF0C8), fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 1.4)),
                          const SizedBox(height: 4),
                          Text(t.eventName,
                              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(DateFormat('EEE d MMM yyyy · HH:mm').format(t.eventStartsAt),
                              style: const TextStyle(color: Color(0xFFC9D4EE), fontSize: 13)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          QrImageView(
                            data: QrCodec.encode(t, now: now),
                            size: 224,
                            padding: EdgeInsets.zero,
                            eyeStyle: QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: t.isUsed ? const Color(0xFFA4ACBF) : AppColors.navy,
                            ),
                            dataModuleStyle: QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: t.isUsed ? const Color(0xFFA4ACBF) : AppColors.navy,
                            ),
                          ),
                          if (t.isUsed)
                            Container(
                              width: 224,
                              height: 224,
                              color: Colors.white.withOpacity(0.75),
                              alignment: Alignment.center,
                              child: Transform.rotate(
                                angle: -0.25,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(color: const Color(0xFFC62F3B), width: 4),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text('USED',
                                      style: TextStyle(color: Color(0xFFC62F3B), fontSize: 30, fontWeight: FontWeight.w800)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!t.isUsed)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 44,
                              height: 44,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    value: secondsLeft / QrCodec.windowSeconds,
                                    strokeWidth: 5,
                                    backgroundColor: AppColors.line,
                                    color: secondsLeft <= 8 ? AppColors.coral : AppColors.blue,
                                  ),
                                  Text('$secondsLeft', style: const TextStyle(fontWeight: FontWeight.w800)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text('Live code. A new one appears in ${secondsLeft}s.',
                                  style: const TextStyle(color: AppColors.muted, fontSize: 13, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                    if (t.isUsed && t.usedAt != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                        child: Text(
                          'Scanned at ${DateFormat('HH:mm').format(t.usedAt!)}${t.usedGate != null ? ' · ${t.usedGate}' : ''}',
                          style: const TextStyle(color: Color(0xFFA3202B), fontWeight: FontWeight.w700),
                        ),
                      ),
                    const Divider(height: 1, indent: 20, endIndent: 20),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.seatLabel, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('HOLDER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: AppColors.muted)),
                                    Text(t.ownerName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('CODE VERSION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: AppColors.muted)),
                                  Text('v${t.version}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (!t.isUsed)
                FilledButton.icon(
                  onPressed: t.transferCount >= TicketService.maxTransfers ? null : () => _transfer(t),
                  icon: const Icon(Icons.swap_horiz),
                  label: Text(t.transferCount >= TicketService.maxTransfers
                      ? 'Transfer limit reached'
                      : 'Transfer ticket'),
                )
              else
                const Text("A used ticket can't be transferred.",
                    textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFA9B6D6))),
              const SizedBox(height: 10),
              Text(
                'Transfers used: ${t.transferCount} of ${TicketService.maxTransfers}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFA9B6D6), fontSize: 13),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 48),
            const SizedBox(height: 16),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _TransferDialog extends StatefulWidget {
  const _TransferDialog();

  @override
  State<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<_TransferDialog> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Transfer ticket'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: "Their SeatMap account email"),
          ),
          const SizedBox(height: 14),
          const Text(
            'Your current QR code will stop working the moment you confirm. '
            'They get a brand-new one. This cannot be undone.',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
          onPressed: () {
            final v = _email.text.trim();
            if (v.isNotEmpty) Navigator.pop(context, v);
          },
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}
