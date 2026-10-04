import 'package:supabase_flutter/supabase_flutter.dart';

enum AppRole { hr, manager, employee, none }

AppRole roleFromString(String? value) => switch (value) {
  'hr' => AppRole.hr,
  'manager' => AppRole.manager,
  'employee' => AppRole.employee,
  _ => AppRole.none, // pending, rejected or disabled account
};

class AuthRepository {
  AuthRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Session? get session => _client.auth.currentSession;

  Future<AppRole> signIn({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return fetchRole();
  }

  /// Asks the database for the role. The UI never decides permissions.
  Future<AppRole> fetchRole() async {
    final result = await _client.rpc('my_app_role');
    return roleFromString(result as String?);
  }

  Future<void> signOut() => _client.auth.signOut();
}
