import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// One attendance record in the HR list.
class AttendanceRecordTile extends StatelessWidget {
  const AttendanceRecordTile({
    super.key,
    required this.record,
    required this.onTap,
  });

  final AttendanceRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final out = r.checkOut;
    final worked = r.worked;

    final times = (r.isCompleted && out != null && worked != null)
        ? '${formatTime(r.checkIn)} → ${formatTime(out)} · ${formatDuration(worked)}'
        : '${formatTime(r.checkIn)} → —';

    final date = westernDigits(
      DateFormat(
        'EEE, d MMM',
        context.locale.toString(),
      ).format(DateTime.parse(r.workDate)),
    );
    final code = r.employeeCode ?? context.tr(LocaleKeys.hr_attendance_no_id);
    final radius = BorderRadius.circular(14.r);

    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(r.employeeName ?? '—', style: AppText.bodyBold),
                  ),
                  StatusBadge(info: statusInfo(r)),
                ],
              ),
              SizedBox(height: 2.h),
              Text('$code · $date', style: AppText.caption),
              SizedBox(height: 4.h),
              Row(
                children: [
                  Expanded(child: Text(times, style: AppText.secondary)),
                  if (r.wasEdited)
                    Text(
                      context.tr(LocaleKeys.hr_attendance_edited),
                      style: AppText.caption.copyWith(color: Appcolors.infoFg),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
