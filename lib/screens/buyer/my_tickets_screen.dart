import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/ticket.dart';
import '../../services/ticket_service.dart';
import '../../theme.dart';
import 'ticket_screen.dart';

class MyTicketsScreen extends StatelessWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AppUser>().uid;
    return StreamBuilder<List<Ticket>>(
      stream: context.read<TicketService>().watchMyTickets(uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('Could not load tickets.\n${snap.error}', textAlign: TextAlign.center));
        }
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final tickets = snap.data!;
        if (tickets.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text('No tickets yet.\nPick an event and choose your seats.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 16)),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: tickets.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (context, i) => _TicketCard(ticket: tickets[i]),
        );
      },
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TicketScreen(ticketId: t.id)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: t.isUsed ? AppColors.muted : const Color(0xFF16264F),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.eventName,
                            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(DateFormat('EEE d MMM · HH:mm').format(t.eventStartsAt),
                            style: const TextStyle(color: Color(0xFFC9D4EE), fontSize: 13)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: t.isUsed ? Colors.white : AppColors.mint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(t.isUsed ? 'Used' : 'Valid',
                        style: const TextStyle(color: AppColors.navy, fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(t.seatLabel, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  const Icon(Icons.qr_code_2, size: 36),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
