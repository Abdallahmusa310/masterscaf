import 'package:intl/intl.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';

class LeaveApproval {
  const LeaveApproval({
    required this.step,
    required this.decision,
    required this.decidedAt,
    this.note,
  });

  final String step; // hr | manager
  final String decision; // approved | rejected
  final String? note;
  final DateTime decidedAt;

  factory LeaveApproval.fromJson(Map<String, dynamic> json) => LeaveApproval(
    step: json['step'] as String,
    decision: json['decision'] as String,
    note: json['note'] as String?,
    decidedAt: DateTime.parse(json['decided_at'] as String).toLocal(),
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

/// What the employee sees: only Accepted / Processing / Rejected (+ Cancelled).
StatusInfo leaveStatusInfo(String status) => switch (status) {
  'approved' => const StatusInfo(
    'Accepted',
    Appcolors.successBg,
    Appcolors.successFg,
  ),
  'rejected' => const StatusInfo(
    'Rejected',
    Appcolors.errorBg,
    Appcolors.errorFg,
  ),
  'cancelled' => const StatusInfo(
    'Cancelled',
    Appcolors.neutralBg,
    Appcolors.textSecondary,
  ),
  _ => const StatusInfo('Processing', Appcolors.warningBg, Appcolors.warningFg),
};

String leaveRangeLabel(DateTime start, DateTime end) {
  if (start == end) return DateFormat('EEE, d MMM yyyy').format(start);
  return '${DateFormat('d MMM').format(start)} – ${DateFormat('d MMM yyyy').format(end)}';
}

/// What HR and managers see: the real stage of the request.
StatusInfo leaveStaffStatusInfo(String status) => switch (status) {
  'pending_hr' => const StatusInfo(
    'Waiting for HR',
    Appcolors.warningBg,
    Appcolors.warningFg,
  ),
  'pending_manager' => const StatusInfo(
    'Waiting for manager',
    Appcolors.infoBg,
    Appcolors.infoFg,
  ),
  _ => leaveStatusInfo(status),
};
