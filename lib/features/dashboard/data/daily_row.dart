import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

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

/// The label is read when a screen builds; the screens that show it also use
/// context.tr(...), so they rebuild when the language changes.
StatusInfo dayStatusInfo(DailyRow r) => switch (r.dayStatus) {
  'present' => StatusInfo(
    LocaleKeys.status_present.tr(),
    Appcolors.successBg,
    Appcolors.successFg,
  ),
  'late' => StatusInfo(
    LocaleKeys.status_late.tr(),
    Appcolors.warningBg,
    Appcolors.warningFg,
  ),
  'absent' => StatusInfo(
    LocaleKeys.status_absent.tr(),
    Appcolors.errorBg,
    Appcolors.errorFg,
  ),
  'on_leave' => StatusInfo(
    LocaleKeys.status_on_leave.tr(),
    Appcolors.infoBg,
    Appcolors.infoFg,
  ),
  'off_day' => StatusInfo(
    LocaleKeys.status_off_day.tr(),
    Appcolors.neutralBg,
    Appcolors.textSecondary,
  ),
  _ => const StatusInfo('—', Appcolors.neutralBg, Appcolors.textSecondary),
};
