import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/event.dart';
import '../../services/auth_service.dart';
import '../../services/event_service.dart';
import '../../theme.dart';
import 'dashboard_screen.dart';

/// Home for organisers and door staff. Organisers see their own events;
/// staff see every event (they are invited to scan any of them).
class OrganiserShell extends StatelessWidget {
  const OrganiserShell({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AppUser>();
    final events = context.read<EventService>();
    final stream = user.isOrganiser ? events.watchOrganiserEvents(user.uid) : events.watchEvents();

    return Scaffold(
      appBar: AppBar(
        title: Text(user.isOrganiser ? 'My events' : 'Door scanning'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthService>().signOut(),
          ),
        ],
      ),
      floatingActionButton: user.isOrganiser
          ? FloatingActionButton.extended(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await events.createDemoEvent(user);
                  messenger.showSnackBar(const SnackBar(content: Text('Demo event created.')));
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text('Could not create event: $e')));
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Create demo event'),
            )
          : null,
      body: StreamBuilder<List<Event>>(
        stream: stream,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Could not load events.\n${snap.error}', textAlign: TextAlign.center));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('No events yet.\nTap "Create demo event" to add one.',
                    textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 16)),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final e = list[i];
              return ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: AppColors.line),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(e.venue),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => DashboardScreen(event: e)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
