import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Title + status badge + today's check-in / check-out times.
class TodaySummary extends StatelessWidget {
  const TodaySummary({super.key, required this.today});

  final AttendanceRecord? today;

  @override
  Widget build(BuildContext context) {
    final t = today;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              LocaleKeys.attendance_check_in_today_title.tr(),
              style: AppText.secondary,
            ),
            StatusBadge(info: _status(t)),
          ],
        ),
        SizedBox(height: 12.h),
        if (t == null)
          Text(
            LocaleKeys.attendance_check_in_not_checked_in.tr(),
            style: AppText.h1,
          )
        else
          Row(
            children: [
              _TimeColumn(
                label: LocaleKeys.attendance_check_in_check_in.tr(),
                value: formatTime(t.checkIn),
              ),
              _TimeColumn(
                label: LocaleKeys.attendance_check_in_check_out.tr(),
                value: t.checkOut == null ? '—' : formatTime(t.checkOut!),
              ),
            ],
          ),
      ],
    );
  }

  StatusInfo _status(AttendanceRecord? r) {
    if (r == null) {
      return StatusInfo(
        LocaleKeys.attendance_check_in_no_record.tr(),
        Appcolors.neutralBg,
        Appcolors.textSecondary,
      );
    }
    if (r.isCompleted) {
      return StatusInfo(
        LocaleKeys.attendance_check_in_completed.tr(),
        Appcolors.successBg,
        Appcolors.successFg,
      );
    }
    if (r.status == 'late') {
      return StatusInfo(
        LocaleKeys.attendance_check_in_late.tr(),
        Appcolors.warningBg,
        Appcolors.warningFg,
      );
    }
    return StatusInfo(
      LocaleKeys.attendance_check_in_checked_in.tr(),
      Appcolors.successBg,
      Appcolors.successFg,
    );
  }
}

class _TimeColumn extends StatelessWidget {
  const _TimeColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption),
          Text(value, style: AppText.h2),
        ],
      ),
    );
  }
}
