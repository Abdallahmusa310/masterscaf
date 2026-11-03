import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

class LeaveApproval {
  const LeaveApproval({
    required this.step,
    required this.decision,
    required this.decidedAt,
    this.note,
    this.isAuto = false,
  });

  final String step; // manager | hr
  final String decision; // approved | rejected
  final String? note;
  final DateTime decidedAt;

  /// true when the database job passed the manager step on its own
  /// (no manager decision within the deadline). HR still decides finally.
  final bool isAuto;

  factory LeaveApproval.fromJson(Map<String, dynamic> json) => LeaveApproval(
    step: json['step'] as String,
    decision: json['decision'] as String,
    note: json['note'] as String?,
    decidedAt: DateTime.parse(json['decided_at'] as String).toLocal(),
    isAuto: (json['is_auto'] as bool?) ?? false,
  );
}

class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.employeeId,
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.comment,
    required this.needsManager,
    required this.status,
    required this.createdAt,
    this.approvals = const [],
    this.employeeName,
    this.employeeCode,
  });

  final String id;
  final String employeeId;
  final DateTime startDate;
  final DateTime endDate;
  final int days;
  final String comment;
  final bool needsManager;

  /// pending_hr | pending_manager | approved | rejected | cancelled
  final String status;
  final DateTime createdAt;
  final List<LeaveApproval> approvals;

  /// Only filled by queries that embed the employee (HR / manager views).
  final String? employeeName;
  final String? employeeCode;

  bool get isPending => status == 'pending_hr' || status == 'pending_manager';

  LeaveApproval? approvalFor(String step) {
    for (final a in approvals) {
      if (a.step == step) return a;
    }
    return null;
  }

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'] as Map?;
    final approvals =
        ((json['approvals'] as List?) ?? const [])
            .map(
              (a) =>
                  LeaveApproval.fromJson(Map<String, dynamic>.from(a as Map)),
            )
            .toList()
          ..sort((a, b) => a.decidedAt.compareTo(b.decidedAt));
    return LeaveRequest(
      id: json['id'] as String,
      employeeId: json['employee_id'] as String,
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      days: json['days'] as int,
      comment: json['comment'] as String,
      needsManager: json['needs_manager'] as bool,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      approvals: approvals,
      employeeName: employee?['name'] as String?,
      employeeCode: employee?['employee_code'] as String?,
    );
  }
}

class LeaveBalance {
  const LeaveBalance({
    required this.total,
    required this.approved,
    required this.pending,
    required this.remaining,
  });

  final int total;
  final int approved;
  final int pending;
  final int remaining;

  factory LeaveBalance.fromJson(Map<String, dynamic> json) => LeaveBalance(
    total: json['total_days'] as int,
    approved: json['approved_days'] as int,
    pending: json['pending_days'] as int,
    remaining: json['remaining_days'] as int,
  );
}

// The labels below are read when a screen builds. Every screen that shows them
// also uses context.tr(...), so it rebuilds (and re-reads them) when the
// language changes.

/// What the employee sees: only Accepted / Processing / Rejected (+ Cancelled).
StatusInfo leaveStatusInfo(String status) => switch (status) {
  'approved' => StatusInfo(
    LocaleKeys.leave_status_accepted.tr(),
    Appcolors.successBg,
    Appcolors.successFg,
  ),
  'rejected' => StatusInfo(
    LocaleKeys.leave_status_rejected.tr(),
    Appcolors.errorBg,
    Appcolors.errorFg,
  ),
  'cancelled' => StatusInfo(
    LocaleKeys.leave_status_cancelled.tr(),
    Appcolors.neutralBg,
    Appcolors.textSecondary,
  ),
  _ => StatusInfo(
    LocaleKeys.leave_status_processing.tr(),
    Appcolors.warningBg,
    Appcolors.warningFg,
  ),
};

/// Dates follow the app language (month names) but always use 0-9 digits.
String leaveRangeLabel(DateTime start, DateTime end) {
  if (start == end) {
    return westernDigits(DateFormat('EEE, d MMM yyyy').format(start));
  }
  return westernDigits(
    '${DateFormat('d MMM').format(start)} – ${DateFormat('d MMM yyyy').format(end)}',
  );
}

/// What HR and managers see: the real stage of the request.
StatusInfo leaveStaffStatusInfo(String status) => switch (status) {
  'pending_hr' => StatusInfo(
    LocaleKeys.leave_waiting_hr.tr(),
    Appcolors.warningBg,
    Appcolors.warningFg,
  ),
  'pending_manager' => StatusInfo(
    LocaleKeys.leave_status_waiting_manager.tr(),
    Appcolors.infoBg,
    Appcolors.infoFg,
  ),
  _ => leaveStatusInfo(status),
};
