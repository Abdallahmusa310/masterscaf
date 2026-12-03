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

  /// Max time to wait for the role. Without a limit, a bad connection makes
  /// the token refresh retry for minutes and the splash screen never ends.
  /// After this the role load counts as failed and the status screen shows
  /// its retry button.
  static const _roleLoadTimeout = Duration(seconds: 8);

  final AuthRepository _repo = AuthRepository();
  late final StreamSubscription<AuthState> _sub;

  AppRole? _role;
  String? _roleOwner; // the user id that _role belongs to
  bool _booting = false;
  bool _loadingRole = false;
  bool _roleLoadFailed = false;

  // Guards against two problems:
  //  - the same user loading the role twice at the same time
  //  - an old (signed-out / other user) load finishing late and overwriting
  //    the role of the user who is signed in now
  String? _fetchingFor;
  int _epoch = 0;

  String? get _userId => Supabase.instance.client.auth.currentUser?.id;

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
        final uid = data.session?.user.id;
        if (uid == null) return;
        // A different user signed in: forget the previous user's role first.
        if (_roleOwner != null && _roleOwner != uid) _clear();
        _loadRole();
      case AuthChangeEvent.signedOut:
        _clear();
        notifyListeners();
      default:
        break;
    }
  }

  /// Forgets everything about the previous user and cancels any load in flight.
  void _clear() {
    _epoch++;
    _fetchingFor = null;
    _role = null;
    _roleOwner = null;
    _booting = false;
    _loadingRole = false;
    _roleLoadFailed = false;
  }

  Future<void> _loadRole() async {
    final uid = _userId;
    if (uid == null) return;
    if (_fetchingFor == uid) return; // already loading for this user

    _fetchingFor = uid;
    final epoch = ++_epoch;

    // Block the UI only while the role is still unknown.
    final blocking = _role == null;
    if (blocking) {
      _loadingRole = true;
      _roleLoadFailed = false;
      notifyListeners();
    }

    try {
      final role = await _repo.fetchRole().timeout(_roleLoadTimeout);
      if (epoch != _epoch) return; // signed out / switched user meanwhile
      _role = role;
      _roleOwner = uid;
      _roleLoadFailed = false;
    } catch (e) {
      if (epoch != _epoch) return;
      debugPrint('Role load failed: $e');
      if (_role == null) {
        _role = AppRole.none;
        _roleOwner = uid;
        _roleLoadFailed = true; // the status screen shows a retry
      }
    } finally {
      if (epoch == _epoch) {
        _fetchingFor = null;
        _loadingRole = false;
        _booting = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
