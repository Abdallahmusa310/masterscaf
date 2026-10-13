import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Single source of truth for "who is signed in and what role".
/// The router listens to it and redirects automatically.
class AuthSession extends ChangeNotifier {
  AuthSession._() {
    // True only when the app opens with a saved session and the role is unknown yet.
    _booting = hasSession;
    if (hasSession) _loadRole();
    _sub = Supabase.instance.client.auth.onAuthStateChange.listen(_onAuthEvent);
  }

  static final AuthSession instance = AuthSession._();

  final AuthRepository _repo = AuthRepository();
  late final StreamSubscription<AuthState> _sub;

  AppRole? _role;
  bool _booting = false;
  bool _loadingRole = false;
  bool _roleLoadFailed = false;
  bool _fetching = false;

  bool get hasSession => _repo.session != null;
  bool get booting => _booting;
  bool get loadingRole => _loadingRole;
  bool get roleLoadFailed => _roleLoadFailed;
  AppRole get role => _role ?? AppRole.none;

  String get homeRoute => switch (role) {
    AppRole.hr => AppConstants.hrHome,
    AppRole.manager => AppConstants.managerHome,
    AppRole.employee => AppConstants.employeeHome,
    AppRole.none => AppConstants.pendingScreen,
  };

  /// UX routing only. Real permissions are enforced by RLS in the database.
  bool canOpen(String location) {
    bool under(String base) =>
        location == base || location.startsWith('$base/');

    // Shared "my ..." screens are open to every active role.
    if (role != AppRole.none && under(AppConstants.myRoot)) return true;

    return switch (role) {
      AppRole.employee => under(AppConstants.employeeHome),
      AppRole.manager =>
        under(AppConstants.managerHome) || under(AppConstants.employeeHome),
      AppRole.hr =>
        under(AppConstants.hrHome) || under(AppConstants.employeeHome),
      AppRole.none => under(AppConstants.pendingScreen),
    };
  }

  /// Re-reads the role quietly (used by the "Check again" button).
  Future<void> refresh() => _loadRole();

  void _onAuthEvent(AuthState data) {
    switch (data.event) {
      case AuthChangeEvent.initialSession:
      case AuthChangeEvent.signedIn:
        if (data.session != null) _loadRole();
      case AuthChangeEvent.signedOut:
        _role = null;
        _booting = false;
        _loadingRole = false;
        _roleLoadFailed = false;
        notifyListeners();
      default:
        break;
    }
  }

  Future<void> _loadRole() async {
    if (_fetching) return;
    _fetching = true;

    // Block the UI only while the role is still unknown.
    final blocking = _role == null;
    if (blocking) {
      _loadingRole = true;
      _roleLoadFailed = false;
      notifyListeners();
    }

    try {
      _role = await _repo.fetchRole();
      _roleLoadFailed = false;
    } catch (_) {
      if (_role == null) {
        _role = AppRole.none;
        _roleLoadFailed = true; // the status screen shows a retry
      }
    } finally {
      _fetching = false;
      _loadingRole = false;
      _booting = false;
      notifyListeners();
    }
  }
}
