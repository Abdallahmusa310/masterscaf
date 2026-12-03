import 'package:masterscaf/core/helper/localized_name.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PendingAccount {
  const PendingAccount({
    required this.id,
    required this.name,
    required this.email,
    this.departmentNameEn,
    this.departmentNameAr,
  });

  final String id;
  final String name;
  final String email;
  final String? departmentNameEn;
  final String? departmentNameAr;

  /// The department name in the current app language.
  String? get departmentName {
    final en = departmentNameEn;
    return en == null ? null : pickName(en, departmentNameAr);
  }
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
        .select(
          'id, name, email, department:departments!department_id(name, name_ar)',
        )
        .eq('status', 'pending')
        .order('created_at');
    return (rows as List).map((r) {
      final dept = r['department'] as Map<String, dynamic>?;
      return PendingAccount(
        id: r['id'] as String,
        name: r['name'] as String,
        email: r['email'] as String,
        departmentNameEn: dept?['name'] as String?,
        departmentNameAr: dept?['name_ar'] as String?,
      );
    }).toList();
  }

  /// How many sign-ups wait for HR (used by the HR dashboard tile).
  Future<int> countPending() async {
    final rows = await _client
        .from('profiles')
        .select('id')
        .eq('status', 'pending');
    return (rows as List).length;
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
