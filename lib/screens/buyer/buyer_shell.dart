import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import 'events_screen.dart';
import 'my_tickets_screen.dart';

/// Lets other screens (for example the purchase success screen) switch tabs.
final ValueNotifier<int> buyerTab = ValueNotifier<int>(0);

class BuyerShell extends StatelessWidget {
  const BuyerShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: buyerTab,
      builder: (context, index, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(index == 0 ? 'Events' : 'My tickets'),
            actions: [
              IconButton(
                tooltip: 'Sign out',
                icon: const Icon(Icons.logout),
                onPressed: () => context.read<AuthService>().signOut(),
              ),
            ],
          ),
          body: IndexedStack(
            index: index,
            children: const [EventsScreen(), MyTicketsScreen()],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (i) => buyerTab.value = i,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Events'),
              NavigationDestination(icon: Icon(Icons.confirmation_number_outlined), selectedIcon: Icon(Icons.confirmation_number), label: 'Tickets'),
            ],
          ),
        );
      },
    );
  }
}
