import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/widgets/role_shell.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

class EmployeeShell extends StatelessWidget {
  const EmployeeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return RoleShell(
      navigationShell: navigationShell,
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home),
          label: LocaleKeys.employee_nav_home.tr(),
        ),
        NavigationDestination(
          icon: const Icon(Icons.history),
          label: LocaleKeys.employee_nav_attendance.tr(),
        ),
        NavigationDestination(
          icon: const Icon(Icons.beach_access_outlined),
          selectedIcon: const Icon(Icons.beach_access),
          label: LocaleKeys.employee_nav_leave.tr(),
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_outline),
          selectedIcon: const Icon(Icons.person),
          label: LocaleKeys.employee_nav_profile.tr(),
        ),
      ],
    );
  }
}
