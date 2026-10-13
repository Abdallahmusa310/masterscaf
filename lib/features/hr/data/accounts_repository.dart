import 'package:supabase_flutter/supabase_flutter.dart';

class PendingAccount {
  const PendingAccount({
    required this.id,
    required this.name,
    required this.email,
    this.departmentName,
  });

  final String id;
  final String name;
  final String email;
  final String? departmentName;
}

class AccountsRepository {
  AccountsRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<PendingAccount>> fetchPending() async {
    // "!department_id" tells PostgREST which relationship to use
    // (profiles <-> departments has two: department_id and manager_id).
    final rows = await _client
        .from('profiles')
        .select('id, name, email, department:departments!department_id(name)')
        .eq('status', 'pending')
        .order('created_at');
    return (rows as List).map((r) {
      final dept = r['department'] as Map<String, dynamic>?;
      return PendingAccount(
        id: r['id'] as String,
        name: r['name'] as String,
        email: r['email'] as String,
        departmentName: dept?['name'] as String?,
      );
    }).toList();
  }

  /// status: 'active' or 'rejected'. RLS only lets HR do this.
  Future<void> setStatus(String id, String status) async {
    final updated = await _client
        .from('profiles')
        .update({'status': status})
        .eq('id', id)
        .select('id');
    if ((updated as List).isEmpty) {
      throw StateError('Update blocked (no rows changed).');
    }
  }
}
