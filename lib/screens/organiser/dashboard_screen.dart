import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/event.dart';
import '../../models/ticket.dart';
import '../../services/ticket_service.dart';
import '../../theme.dart';
import 'scanner_screen.dart';

/// Live sales and door numbers for one event. Everything updates on its own.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final svc = context.read<TicketService>();
    final money = NumberFormat('#,###');

    return Scaffold(
      appBar: AppBar(title: Text(event.name)),
      body: StreamBuilder<List<Ticket>>(
        stream: svc.watchEventTickets(event.id),
        builder: (context, tSnap) {
          return StreamBuilder<List<Map<String, dynamic>>>(
            stream: svc.watchEventScans(event.id),
            builder: (context, sSnap) {
              if (tSnap.hasError) return Center(child: Text('${tSnap.error}'));
              if (!tSnap.hasData) return const Center(child: CircularProgressIndicator());
              final tickets = tSnap.data!;
              final scans = sSnap.data ?? const <Map<String, dynamic>>[];

              final sold = tickets.length;
              final revenue = tickets.fold<int>(0, (s, t) => s + t.price);
              final entered = tickets.where((t) => t.isUsed).length;
              final rejected = scans.where((s) => s['result'] != 'valid').length;

              // Sales per section, from the seat id prefix ("B-C-5" -> "B").
              final perSection = <String, int>{};
              for (final t in tickets) {
                final sec = t.seatId.split('-').first;
                perSection[sec] = (perSection[sec] ?? 0) + 1;
              }

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text('${DateFormat('EEE d MMM · HH:mm').format(event.startsAt)} · ${event.venue}',
                      style: const TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: _Stat(label: 'Sold', value: '$sold / ${event.capacity}')),
                    const SizedBox(width: 12),
                    Expanded(child: _Stat(label: 'Revenue', value: '${money.format(revenue)} RWF')),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _Stat(label: 'Entered', value: '$entered')),
                    const SizedBox(width: 12),
                    Expanded(child: _Stat(label: 'Rejected scans', value: '$rejected', warn: rejected > 0)),
                  ]),
                  const SizedBox(height: 24),
                  const Text('Sales by section', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  for (final s in event.sections)
                    _SectionBar(
                      name: s.name,
                      color: Color(s.color),
                      sold: perSection[s.id] ?? 0,
                      capacity: s.capacity,
                    ),
                ],
              );
            },
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Start scanning'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ScannerScreen(event: event)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.warn = false});

  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: warn ? AppColors.coral : AppColors.navy)),
          ),
        ],
      ),
    );
  }
}

class _SectionBar extends StatelessWidget {
  const _SectionBar({required this.name, required this.color, required this.sold, required this.capacity});

  final String name;
  final Color color;
  final int sold;
  final int capacity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
              Text('$sold / $capacity', style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: capacity == 0 ? 0 : sold / capacity,
              minHeight: 10,
              backgroundColor: AppColors.line,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
