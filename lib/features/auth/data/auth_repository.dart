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

  /// The role and status always come from the database, never from the UI.
  /// The profile is created by a DB trigger as employee/pending.
  Future<AuthResponse> signUp({
    required String name,
    required String email,
    required String password,
    required String departmentId,
  }) {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'name': name.trim(), 'department_id': departmentId},
    );
  }

  Future<AppRole> fetchRole() async {
    final result = await _client.rpc('my_app_role');
    return roleFromString(result as String?);
  }

  /// pending | active | rejected | disabled (own profile only, enforced by RLS).
  Future<String> fetchAccountStatus() async {
    final uid = _client.auth.currentUser!.id;
    final row = await _client
        .from('profiles')
        .select('status')
        .eq('id', uid)
        .single();
    return row['status'] as String;
  }

  Future<void> signOut() => _client.auth.signOut();
}
