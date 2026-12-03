import 'package:masterscaf/core/helper/localized_name.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MyProfile {
  const MyProfile({
    required this.name,
    required this.email,
    this.employeeCode,
    this.departmentNameEn,
    this.departmentNameAr,
  });

  final String name;
  final String email;
  final String? employeeCode;
  final String? departmentNameEn;
  final String? departmentNameAr;

  /// The department name in the current app language.
  String? get departmentName {
    final en = departmentNameEn;
    return en == null ? null : pickName(en, departmentNameAr);
  }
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
          'name, email, employee_code, '
          'department:departments!department_id(name, name_ar)',
        )
        .eq('id', uid)
        .single();
    final dept = row['department'] as Map<String, dynamic>?;
    return MyProfile(
      name: row['name'] as String,
      email: row['email'] as String,
      employeeCode: row['employee_code'] as String?,
      departmentNameEn: dept?['name'] as String?,
      departmentNameAr: dept?['name_ar'] as String?,
    );
  }

  /// Works for the signed-in user. No email is needed (forgot-password is postponed).
  Future<void> changePassword(String newPassword) async {
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }
}
