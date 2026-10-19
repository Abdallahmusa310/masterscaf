// lib/features/reports/data/attendance_report_row.dart
class AttendanceReportRow {
  const AttendanceReportRow({
    required this.employeeId,
    required this.name,
    this.employeeCode,
    this.departmentName,
    required this.workingDays,
    required this.attendedDays,
    required this.lateDays,
    required this.absentDays,
    required this.leaveDays,
    required this.missingCheckouts,
    required this.workedMinutes,
  });

  final String employeeId;
  final String name;
  final String? employeeCode;
  final String? departmentName;
  final int workingDays;
  final int attendedDays;
  final int lateDays;
  final int absentDays;
  final int leaveDays;
  final int missingCheckouts;
  final int workedMinutes;

  static int _int(Object? v) => (v as num?)?.toInt() ?? 0;

  factory AttendanceReportRow.fromJson(Map<String, dynamic> j) {
    return AttendanceReportRow(
      employeeId: j['employee_id'] as String,
      name: j['name'] as String,
      employeeCode: j['employee_code'] as String?,
      departmentName: j['department_name'] as String?,
      workingDays: _int(j['working_days']),
      attendedDays: _int(j['attended_days']),
      lateDays: _int(j['late_days']),
      absentDays: _int(j['absent_days']),
      leaveDays: _int(j['leave_days']),
      missingCheckouts: _int(j['missing_checkouts']),
      workedMinutes: _int(j['worked_minutes']),
    );
  }
}
