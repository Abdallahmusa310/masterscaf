import 'package:supabase_flutter/supabase_flutter.dart';

class MyProfile {
  const MyProfile({
    required this.name,
    required this.email,
    this.employeeCode,
    this.departmentName,
  });

  final String name;
  final String email;
  final String? employeeCode;
  final String? departmentName;
}

class ProfileRepository {
  ProfileRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<String> fetchMyName() async {
    final uid = _client.auth.currentUser!.id;
    final row = await _client
        .from('profiles')
        .select('name')
        .eq('id', uid)
        .single();
    return row['name'] as String;
  }

  Future<MyProfile> fetchMyProfile() async {
    final uid = _client.auth.currentUser!.id;
    // "!department_id" picks the right relationship (profiles <-> departments has two).
    final row = await _client
        .from('profiles')
        .select(
          'name, email, employee_code, department:departments!department_id(name)',
        )
        .eq('id', uid)
        .single();
    final dept = row['department'] as Map<String, dynamic>?;
    return MyProfile(
      name: row['name'] as String,
      email: row['email'] as String,
      employeeCode: row['employee_code'] as String?,
      departmentName: dept?['name'] as String?,
    );
  }

  /// Works for the signed-in user. No email is needed (forgot-password is postponed).
  Future<void> changePassword(String newPassword) async {
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }
}
