import 'package:flutter/material.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';

/// Temporary home for each role until the real screens are built.
class RolePlaceholderScreen extends StatelessWidget {
  const RolePlaceholderScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => AuthRepository().signOut(),
          ),
        ],
      ),
      body: Center(child: Text('$title home (coming soon)')),
    );
  }
}
