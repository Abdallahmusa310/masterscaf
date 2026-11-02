import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/widgets/role_shell.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

class ManagerShell extends StatelessWidget {
  const ManagerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    // context.tr (not const labels) so the tabs change when the language changes.
    return RoleShell(
      navigationShell: navigationShell,
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.groups_outlined),
          selectedIcon: const Icon(Icons.groups),
          label: context.tr(LocaleKeys.manager_nav_team),
        ),
        NavigationDestination(
          icon: const Icon(Icons.inbox_outlined),
          selectedIcon: const Icon(Icons.inbox),
          label: context.tr(LocaleKeys.manager_nav_requests),
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_outline),
          selectedIcon: const Icon(Icons.person),
          label: context.tr(LocaleKeys.manager_nav_profile),
        ),
      ],
    );
  }
}
