import 'package:masterscaf/core/helper/localized_name.dart';

class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.employeeCode,
    this.departmentId,
    this.departmentNameEn,
    this.departmentNameAr,
  });

  final String id;
  final String name;
  final String email;
  final String role; // employee | hr
  final String status; // active | disabled
  final String? employeeCode;
  final String? departmentId;
  final String? departmentNameEn;
  final String? departmentNameAr;

  bool get isDisabled => status == 'disabled';
  bool get isHr => role == 'hr';

  /// The department name in the current app language.
  String? get departmentName {
    final en = departmentNameEn;
    return en == null ? null : pickName(en, departmentNameAr);
  }

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    final dept = json['department'] as Map<String, dynamic>?;
    return StaffMember(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      status: json['status'] as String,
      employeeCode: json['employee_code'] as String?,
      departmentId: json['department_id'] as String?,
      departmentNameEn: dept?['name'] as String?,
      departmentNameAr: dept?['name_ar'] as String?,
    );
  }
}
