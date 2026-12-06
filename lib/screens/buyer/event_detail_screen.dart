import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/event.dart';
import '../../theme.dart';
import 'seat_map_screen.dart';

class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key, required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat('#,###');
    return Scaffold(
      appBar: AppBar(title: Text(event.name)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _InfoTile(
            icon: Icons.calendar_month,
            title: DateFormat('EEEE, d MMMM yyyy').format(event.startsAt),
            subtitle: 'Show starts ${DateFormat('HH:mm').format(event.startsAt)}',
          ),
          const SizedBox(height: 10),
          _InfoTile(icon: Icons.place_outlined, title: event.venue, subtitle: 'Kigali, Rwanda'),
          const SizedBox(height: 24),
          const Text('Sections', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          for (final s in event.sections)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Container(width: 12, height: 40, decoration: BoxDecoration(color: Color(s.color), borderRadius: BorderRadius.circular(6))),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        Text('${s.capacity} seats', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                      ],
                    ),
                  ),
                  Text('${money.format(s.price)} RWF', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SeatMapScreen(event: event)),
            ),
            child: const Text('Select seats'),
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: const Color(0xFFE3EEFB), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: const Color(0xFF0050AD)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
