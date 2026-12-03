import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/widgets/app_transitions.dart';
import 'package:masterscaf/features/attendance/widgets/attendance_details_screen.dart';
import 'package:masterscaf/features/attendance/widgets/attendance_history_screen.dart';
import 'package:masterscaf/features/attendance/widgets/hr_attendance_screen.dart';
import 'package:masterscaf/features/attendance/widgets/reports_screen.dart';
import 'package:masterscaf/features/audit/widgets/audit_log_screen.dart';
import 'package:masterscaf/features/auth/auth_screen.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/data/auth_session.dart';
import 'package:masterscaf/features/auth/pending/pending_screen.dart';
import 'package:masterscaf/features/employee/widgets/employee_home_screen.dart';
import 'package:masterscaf/features/employee/widgets/employee_shell.dart';
import 'package:masterscaf/features/hr/widgets/hr_dashboard_screen.dart';
import 'package:masterscaf/features/hr/widgets/hr_shell.dart';
import 'package:masterscaf/features/hr/widgets/new_accounts_screen.dart';
import 'package:masterscaf/features/leave/widgets/leave_details_screen.dart';
import 'package:masterscaf/features/leave/widgets/leave_requests_screen.dart';
import 'package:masterscaf/features/leave/widgets/leave_screen.dart';
import 'package:masterscaf/features/leave/widgets/new_leave_request_screen.dart';
import 'package:masterscaf/features/location/work_location_sscreen.dart';
import 'package:masterscaf/features/manager/widgets/manager_shell.dart';
import 'package:masterscaf/features/manager/widgets/manager_team_screen.dart';
import 'package:masterscaf/features/profile/widgets/profile_screen.dart';
import 'package:masterscaf/features/setting/widgets/settings_screen.dart';
import 'package:masterscaf/features/splash/splash_screen.dart';
import 'package:masterscaf/features/staff/widgets/staff_details_screen.dart';
import 'package:masterscaf/features/staff/widgets/staff_list_screen.dart';

/// A page with the app's standard transition (for pages with no parameters).
GoRouterPageBuilder _page(Widget child) =>
    (context, state) => appPage(state: state, child: child);

/// A tab page (no transition between tabs).
GoRoute _tab(String path, Widget child) => GoRoute(
  path: path,
  pageBuilder: (context, state) => NoTransitionPage(child: child),
);

/// Employee details (full screen) + one attendance record and one leave
/// request of that employee. [canManage] (HR only) enables editing.
GoRoute _staffDetailsRoute({required String base, required bool canManage}) =>
    GoRoute(
      path: '$base/:id',
      pageBuilder: (context, state) => appPage(
        state: state,
        child: StaffDetailsScreen(
          employeeId: state.pathParameters['id']!,
          basePath: base,
          canManage: canManage,
        ),
      ),
      routes: [
        GoRoute(
          path: 'attendance/:recordId',
          pageBuilder: (context, state) => appPage(
            state: state,
            child: AttendanceDetailsScreen(
              id: state.pathParameters['recordId']!,
              canEdit: canManage,
            ),
          ),
        ),
        GoRoute(
          path: 'leave/:requestId',
          pageBuilder: (context, state) => appPage(
            state: state,
            child: LeaveDetailsScreen(id: state.pathParameters['requestId']!),
          ),
        ),
      ],
    );

/// One leave request (the owner cancels it, HR / the manager decide it).
GoRoute _leaveDetailsRoute() => GoRoute(
  path: ':id',
  pageBuilder: (context, state) => appPage(
    state: state,
    child: LeaveDetailsScreen(id: state.pathParameters['id']!),
  ),
);

/// "New request" and "request details" pages of my leave (the first
/// route must be 'new', so it is not read as an id).
List<RouteBase> _leaveSubRoutes() => [
  GoRoute(path: 'new', pageBuilder: _page(const NewLeaveRequestScreen())),
  _leaveDetailsRoute(),
];

final GoRouter router = GoRouter(
  initialLocation: AppConstants.splashScreen,
  refreshListenable: AuthSession.instance,
  redirect: _redirect,
  // Unknown path / bad link: go through the splash, which sends the user
  // to the right place for their state, instead of the default error page.
  onException: (context, state, router) {
    debugPrint('Unknown route: ${state.uri}');
    router.go(AppConstants.splashScreen);
  },
  routes: [
    GoRoute(
      path: AppConstants.splashScreen,
      builder: (BuildContext context, GoRouterState state) {
        return const Splashscreen();
      },
    ),
    // Login and sign up are one screen: switching between them happens
    // inside AuthScreen (no page transition). Both paths stay valid.
    GoRoute(
      path: AppConstants.loginScreen,
      pageBuilder: _page(const AuthScreen()),
    ),
    GoRoute(
      path: AppConstants.signUpScreen,
      pageBuilder: _page(const AuthScreen(initialMode: AuthMode.signUp)),
    ),
    GoRoute(
      path: AppConstants.pendingScreen,
      pageBuilder: _page(const PendingScreen()),
    ),

    // Employee area: Home, Attendance, Leave, Profile.
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => EmployeeShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [_tab(AppConstants.employeeHome, const EmployeeHomeScreen())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppConstants.employeeAttendance,
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: AttendanceHistoryScreen()),
              routes: [
                GoRoute(
                  path: ':id',
                  pageBuilder: (context, state) => appPage(
                    state: state,
                    child: AttendanceDetailsScreen(
                      id: state.pathParameters['id']!,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppConstants.employeeLeave,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: LeaveScreen(basePath: AppConstants.employeeLeave),
              ),
              routes: _leaveSubRoutes(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [_tab(AppConstants.employeeProfile, const ProfileScreen())],
        ),
      ],
    ),

    // Department manager area: Team, Requests, Profile.
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => ManagerShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [_tab(AppConstants.managerHome, const ManagerTeamScreen())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppConstants.managerRequests,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: LeaveRequestsScreen(
                  basePath: AppConstants.managerRequests,
                ),
              ),
              routes: [_leaveDetailsRoute()],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [_tab(AppConstants.managerProfile, const ProfileScreen())],
        ),
      ],
    ),

    // HR area: Dashboard, Staff, Attendance, Reports, Profile.
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => HrShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [_tab(AppConstants.hrHome, const HrDashboardScreen())],
        ),
        StatefulShellBranch(
          routes: [_tab(AppConstants.hrStaff, const StaffListScreen())],
        ),
        StatefulShellBranch(
          routes: [_tab(AppConstants.hrAttendance, const HrAttendanceScreen())],
        ),
        StatefulShellBranch(
          routes: [_tab(AppConstants.hrReports, const ReportsScreen())],
        ),
        StatefulShellBranch(
          routes: [_tab(AppConstants.hrProfile, const ProfileScreen())],
        ),
      ],
    ),

    // Full-screen pages (outside the tabs).
    GoRoute(
      path: AppConstants.hrAccounts,
      pageBuilder: _page(const NewAccountsScreen()),
    ),

    // HR: settings (work hours, leave days, weekend, holidays).
    GoRoute(
      path: AppConstants.hrSettings,
      pageBuilder: _page(const SettingsScreen()),
    ),
    GoRoute(
      path: AppConstants.hrWorkLocations,
      pageBuilder: _page(const WorkLocationsScreen()),
    ),
    // HR: audit log (read-only).
    GoRoute(
      path: AppConstants.hrAudit,
      pageBuilder: _page(const AuditLogScreen()),
    ),

    _staffDetailsRoute(base: AppConstants.hrStaff, canManage: true),
    _staffDetailsRoute(base: AppConstants.managerTeamBase, canManage: false),

    // HR: one attendance record (editable), opened from the Attendance tab.
    GoRoute(
      path: '${AppConstants.hrAttendance}/:id',
      pageBuilder: (context, state) => appPage(
        state: state,
        child: AttendanceDetailsScreen(
          id: state.pathParameters['id']!,
          canEdit: true,
        ),
      ),
    ),

    // HR: leave requests to review (opened from the dashboard card).
    GoRoute(
      path: AppConstants.hrLeave,
      pageBuilder: _page(
        const LeaveRequestsScreen(
          basePath: AppConstants.hrLeave,
          showBack: true,
        ),
      ),
      routes: [_leaveDetailsRoute()],
    ),

    // "My attendance" for manager and HR (employees use their Attendance tab).
    GoRoute(
      path: AppConstants.myAttendance,
      pageBuilder: _page(
        const AttendanceHistoryScreen(
          detailsBasePath: AppConstants.myAttendance,
        ),
      ),
      routes: [
        GoRoute(
          path: ':id',
          pageBuilder: (context, state) => appPage(
            state: state,
            child: AttendanceDetailsScreen(id: state.pathParameters['id']!),
          ),
        ),
      ],
    ),

    // "My leave" for manager and HR (employees use their Leave tab).
    GoRoute(
      path: AppConstants.myLeave,
      pageBuilder: _page(
        const LeaveScreen(basePath: AppConstants.myLeave, showBack: true),
      ),
      routes: _leaveSubRoutes(),
    ),
  ],
);

String? _redirect(BuildContext context, GoRouterState state) {
  final session = AuthSession.instance;
  final loc = state.matchedLocation;

  // The splash is never redirected away: it plays until its progress line is
  // full and the session is ready, then opens the app itself
  // (see Splashscreen._tryOpen), and this redirect picks the destination.
  if (loc == AppConstants.splashScreen) return null;

  final authRoutes = <String>{
    AppConstants.loginScreen,
    AppConstants.signUpScreen,
  };
  final publicRoutes = <String>{AppConstants.splashScreen, ...authRoutes};

  // App just opened with a saved session and the role is still loading:
  // stay on the splash, so the login screen never flashes.
  if (session.booting) {
    return loc == AppConstants.splashScreen ? null : AppConstants.splashScreen;
  }

  // Signed out: only splash / login / sign up.
  if (!session.hasSession) {
    return publicRoutes.contains(loc) ? null : AppConstants.loginScreen;
  }

  // Just signed in from the login screen and waiting for the role.
  if (session.loadingRole) {
    return publicRoutes.contains(loc) ? null : AppConstants.splashScreen;
  }

  // Pending / rejected / disabled account: status screen only.
  if (session.role == AppRole.none) {
    return loc == AppConstants.pendingScreen
        ? null
        : AppConstants.pendingScreen;
  }

  // Active user: leave auth screens, and stay inside the allowed area.
  if (publicRoutes.contains(loc) || loc == AppConstants.pendingScreen) {
    return session.homeRoute;
  }
  if (!session.canOpen(loc)) return session.homeRoute;
  return null;
}
