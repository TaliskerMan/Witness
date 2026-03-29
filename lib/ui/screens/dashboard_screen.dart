import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holf - Unlocked'),
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Lock Vault',
            onPressed: () {
              context.read<AppState>().lockVault();
            },
          ),
        ],
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sidebar
          Container(
            width: 250,
            color: Theme.of(context).colorScheme.surface,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: [
                _SidebarItem(icon: Icons.vpn_key, title: 'Passwords', isActive: true),
                _SidebarItem(icon: Icons.note, title: 'Secure Notes', isActive: false),
                _SidebarItem(icon: Icons.credit_card, title: 'Credit Cards', isActive: false),
                const Divider(color: Colors.white24, height: 32),
                _SidebarItem(icon: Icons.settings, title: 'Settings', isActive: false),
              ],
            ),
          ),
          // Main Content
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24.0),
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('All Items', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  Card(
                    color: Theme.of(context).colorScheme.surface,
                    child: const ListTile(
                      leading: Icon(Icons.computer),
                      title: Text('Development Server SSH Key'),
                      subtitle: Text('chuck@10.0.0.42'),
                    ),
                  ),
                  Card(
                    color: Theme.of(context).colorScheme.surface,
                    child: const ListTile(
                      leading: Icon(Icons.web),
                      title: Text('Github Account'),
                      subtitle: Text('chuck@nordheim.online'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool isActive;

  const _SidebarItem({
    required this.icon,
    required this.title,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: isActive ? Theme.of(context).colorScheme.primary : Colors.grey),
      title: Text(
        title,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.grey,
          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isActive,
      onTap: () {},
    );
  }
}
