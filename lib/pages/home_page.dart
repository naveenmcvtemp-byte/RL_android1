import 'package:flutter/material.dart';

import 'scanner_page.dart';

/// Screen 1: Home.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RL Playground')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Scan a tabletop layout with ArUco markers, then let a Q-Learning agent '
            'search for a better arrangement.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          _HomeCard(
            icon: Icons.document_scanner_outlined,
            title: 'Scan Layout',
            subtitle: 'Point the camera at the board',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ScannerPage()),
            ),
          ),
          const _HomeCard(
            icon: Icons.history,
            title: 'Training History',
            subtitle: 'Coming in a later milestone',
          ),
          const _HomeCard(
            icon: Icons.tune,
            title: 'RL Settings',
            subtitle: 'Coming in a later milestone',
          ),
        ],
      ),
    );
  }
}

class _HomeCard extends StatelessWidget {
  const _HomeCard({required this.icon, required this.title, required this.subtitle, this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        enabled: onTap != null,
        leading: Icon(icon, size: 32),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: onTap != null ? const Icon(Icons.chevron_right) : null,
        onTap: onTap,
      ),
    );
  }
}
