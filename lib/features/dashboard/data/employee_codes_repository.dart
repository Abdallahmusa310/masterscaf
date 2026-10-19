// lib/features/dashboard/data/employee_codes_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class EmployeeCodesRepository {
  EmployeeCodesRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<Map<String, String>> fetch() async {
    final rows = await _client.from('profiles').select('id, employee_code');
    return {
      for (final r in rows)
        if (r['employee_code'] != null)
          r['id'] as String: r['employee_code'] as String,
    };
  }
}
