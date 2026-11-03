import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Employee (for HR / managers), the day, and the status badge.
class AttendanceHeader extends StatelessWidget {
  const AttendanceHeader({super.key, required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final day = DateFormat(
      'EEEE, d MMM yyyy',
      context.locale.toString(),
    ).format(DateTime.parse(r.workDate));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (r.employeeName != null) ...[
          Text(r.employeeName!, style: AppText.title),
          Text(
            r.employeeCode ?? LocaleKeys.attendance_details_no_id.tr(),
            style: AppText.caption,
          ),
          SizedBox(height: 8.h),
        ],
        Text(westernDigits(day), style: AppText.h2),
        SizedBox(height: 8.h),
        StatusBadge(info: statusInfo(r)),
      ],
    );
  }
}
