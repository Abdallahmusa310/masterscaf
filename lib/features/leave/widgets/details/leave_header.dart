import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Employee (for HR / managers), dates, working days and the status badge.
class LeaveHeader extends StatelessWidget {
  const LeaveHeader({super.key, required this.request, required this.own});

  final LeaveRequest request;

  /// The owner sees 3 simple states; HR and managers see the real stage.
  final bool own;

  @override
  Widget build(BuildContext context) {
    final r = request;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (r.employeeName != null) ...[
          Text(r.employeeName!, style: AppText.title),
          Text(
            r.employeeCode ?? context.tr(LocaleKeys.leave_no_id),
            style: AppText.caption,
          ),
          SizedBox(height: 8.h),
        ],
        Text(leaveRangeLabel(r.startDate, r.endDate), style: AppText.h2),
        SizedBox(height: 4.h),
        Text(
          LocaleKeys.leave_working_days.plural(r.days),
          style: AppText.secondary,
        ),
        SizedBox(height: 8.h),
        StatusBadge(
          info: own
              ? leaveStatusInfo(r.status)
              : leaveStaffStatusInfo(r.status),
        ),
      ],
    );
  }
}
