import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';

/// One employee's status for one day (from the get_daily_attendance function).
class DailyRow {
  const DailyRow({
    required this.employeeId,
    required this.name,
    required this.dayStatus,
    required this.deductionFlag,
    required this.missingCheckOut,
    this.checkIn,
    this.checkOut,
  });

  final String employeeId;
  final String name;

  /// present | late | on_leave | off_day | absent
  final String dayStatus;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final bool deductionFlag;
  final bool missingCheckOut;

  bool get isPresent => dayStatus == 'present' || dayStatus == 'late';

  factory DailyRow.fromJson(Map<String, dynamic> json) {
    DateTime? parse(Object? v) =>
        v == null ? null : DateTime.parse(v as String).toLocal();
    return DailyRow(
      employeeId: json['employee_id'] as String,
      name: json['name'] as String,
      dayStatus: json['day_status'] as String,
      checkIn: parse(json['check_in']),
      checkOut: parse(json['check_out']),
      deductionFlag: (json['deduction_flag'] as bool?) ?? false,
      missingCheckOut: (json['missing_check_out'] as bool?) ?? false,
    );
  }
}

StatusInfo dayStatusInfo(DailyRow r) => switch (r.dayStatus) {
  'present' => const StatusInfo(
    'Present',
    Appcolors.successBg,
    Appcolors.successFg,
  ),
  'late' => const StatusInfo('Late', Appcolors.warningBg, Appcolors.warningFg),
  'absent' => const StatusInfo('Absent', Appcolors.errorBg, Appcolors.errorFg),
  'on_leave' => const StatusInfo(
    'On leave',
    Appcolors.infoBg,
    Appcolors.infoFg,
  ),
  'off_day' => const StatusInfo(
    'Off day',
    Appcolors.neutralBg,
    Appcolors.textSecondary,
  ),
  _ => const StatusInfo('—', Appcolors.neutralBg, Appcolors.textSecondary),
};
