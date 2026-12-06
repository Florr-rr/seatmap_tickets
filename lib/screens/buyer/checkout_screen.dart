import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/event.dart';
import '../../models/seat.dart';
import '../../services/payment_service.dart';
import '../../services/ticket_service.dart';
import '../../theme.dart';
import 'buyer_shell.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.event, required this.seats});

  final Event event;
  final List<Seat> seats;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

enum _Pay { momo, card }

class _CheckoutScreenState extends State<CheckoutScreen> {
  _Pay _method = _Pay.momo;
  bool _busy = false;
  String? _error;

  int get _total => widget.seats.fold(0, (sum, s) => sum + s.price);

  Future<void> _pay() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final buyer = context.read<AppUser>();
    try {
      final ok = await context.read<PaymentService>().charge(
            amount: _total,
            method: _method.name,
          );
      if (!ok) throw PurchaseException('The payment was not approved. No money was taken.');

      if (!mounted) return;
      final tickets = await context.read<TicketService>().purchase(
            event: widget.event,
            seats: widget.seats,
            buyer: buyer,
          );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => PurchaseSuccessScreen(count: tickets.length)),
      );
    } on PurchaseException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat('#,###');
    final e = widget.event;
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${DateFormat('EEE d MMM · HH:mm').format(e.startsAt)} · ${e.venue}',
                    style: const TextStyle(color: AppColors.muted)),
                const Divider(height: 28),
                for (final s in widget.seats)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(child: Text(s.label, style: const TextStyle(fontWeight: FontWeight.w600))),
                        Text(money.format(s.price), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                const Divider(height: 28),
                Row(
                  children: [
                    const Expanded(child: Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                    Text('${money.format(_total)} RWF', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text('Payment method', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _MethodTile(
            icon: Icons.phone_android,
            title: 'Mobile money',
            subtitle: 'Approve on your phone',
            selected: _method == _Pay.momo,
            onTap: () => setState(() => _method = _Pay.momo),
          ),
          const SizedBox(height: 10),
          _MethodTile(
            icon: Icons.credit_card,
            title: 'Debit or credit card',
            subtitle: 'Visa, Mastercard',
            selected: _method == _Pay.card,
            onTap: () => setState(() => _method = _Pay.card),
          ),
          const SizedBox(height: 14),
          const Text(
            'Demo mode: payment is simulated and no real money moves.',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFFFE9EA), borderRadius: BorderRadius.circular(16)),
              child: Text(_error!, style: const TextStyle(color: Color(0xFFA3202B), fontWeight: FontWeight.w600)),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: _busy ? null : _pay,
            child: _busy
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                      SizedBox(width: 12),
                      Text('Waiting for approval…'),
                    ],
                  )
                : Text('Pay ${money.format(_total)} RWF'),
          ),
        ),
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? AppColors.blue : AppColors.line, width: 2),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.navy),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                ],
              ),
            ),
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.blue : AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class PurchaseSuccessScreen extends StatelessWidget {
  const PurchaseSuccessScreen({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                child: const Icon(Icons.check, size: 60, color: AppColors.navy),
              ),
              const SizedBox(height: 28),
              const Text('Payment successful',
                  style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text(
                count == 1
                    ? 'Your ticket is ready. Show the QR code at the door.'
                    : 'Your $count tickets are ready. Show the QR codes at the door.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFA9B6D6), fontSize: 17, height: 1.4),
              ),
              const SizedBox(height: 36),
              FilledButton(
                onPressed: () {
                  buyerTab.value = 1;
                  Navigator.of(context).popUntil((r) => r.isFirst);
                },
                child: const Text('View my tickets'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
