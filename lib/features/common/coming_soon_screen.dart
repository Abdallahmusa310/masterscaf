import 'package:flutter/material.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';

/// Temporary screen for tabs that are not built yet.
/// Includes Log out so you can still switch accounts while testing.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({
    super.key,
    required this.title,
    this.showLogout = false,
  });

  final String title;
  final bool showLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$title (coming soon)', style: AppText.secondary),
            if (showLogout)
              TextButton(
                onPressed: () => AuthRepository().signOut(),
                child: Text('Log out', style: AppText.link),
              ),
          ],
        ),
      ),
    );
  }
}
