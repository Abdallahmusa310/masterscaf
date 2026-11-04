// lib/features/reports/data/attendance_detail_row.dart
class AttendanceDetailRow {
  const AttendanceDetailRow({
    required this.employeeId,
    required this.name,
    required this.workDate,
    required this.weekDay,
    required this.isAbsent,
    this.employeeCode,
    this.departmentName,
    this.checkIn,
    this.checkOut,
    this.lateMinutes,
    this.exception,
    this.workMinutes,
  });

  final String employeeId;
  final String name;
  final String? employeeCode;
  final String? departmentName;
  final DateTime workDate;
  final String weekDay;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int? lateMinutes;
  final bool isAbsent;
  final String? exception;
  final int? workMinutes;

  factory AttendanceDetailRow.fromJson(Map<String, dynamic> j) {
    DateTime? ts(Object? v) =>
        v == null ? null : DateTime.parse(v as String).toLocal();

    return AttendanceDetailRow(
      employeeId: j['employee_id'] as String,
      name: j['name'] as String,
      employeeCode: j['employee_code'] as String?,
      departmentName: j['department_name'] as String?,
      workDate: DateTime.parse(j['work_date'] as String),
      weekDay: (j['week_day'] as String?) ?? '',
      checkIn: ts(j['check_in']),
      checkOut: ts(j['check_out']),
      lateMinutes: (j['late_minutes'] as num?)?.toInt(),
      isAbsent: (j['is_absent'] as bool?) ?? false,
      exception: j['exception'] as String?,
      workMinutes: (j['work_minutes'] as num?)?.toInt(),
    );
  }
}
