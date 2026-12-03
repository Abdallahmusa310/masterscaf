import 'package:masterscaf/features/staff/data/staff_member.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StaffRepository {
  StaffRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  // "!department_id" picks the right relationship (profiles <-> departments has two).
  static const _select =
      'id, name, email, employee_code, role, status, department_id, '
      'department:departments!department_id(name, name_ar)';

  /// RLS decides who is returned: HR sees everyone, a manager sees their department.
  Future<List<StaffMember>> fetchStaff() async {
    final rows = await _client
        .from('profiles')
        .select(_select)
        .inFilter('status', ['active', 'disabled'])
        .order('name');
    return (rows as List)
        .map((r) => StaffMember.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<StaffMember> fetchOne(String id) async {
    final row = await _client
        .from('profiles')
        .select(_select)
        .eq('id', id)
        .single();
    return StaffMember.fromJson(Map<String, dynamic>.from(row));
  }

  /// HR only (RLS). An empty employee code clears it.
  Future<void> updateDetails(
    String id, {
    String? employeeCode,
    String? departmentId,
  }) async {
    final code = employeeCode?.trim();
    await _update(id, {
      'employee_code': (code == null || code.isEmpty) ? null : code,
      'department_id': departmentId,
    });
  }

  /// status: 'active' or 'disabled'. HR only (RLS).
  Future<void> setStatus(String id, String status) =>
      _update(id, {'status': status});

  Future<void> _update(String id, Map<String, dynamic> values) async {
    final updated = await _client
        .from('profiles')
        .update(values)
        .eq('id', id)
        .select('id');
    if ((updated as List).isEmpty) {
      throw StateError('Update blocked (no rows changed).');
    }
  }
}
