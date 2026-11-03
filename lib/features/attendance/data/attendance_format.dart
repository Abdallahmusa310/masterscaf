import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// 08:05 PM (am/pm follow the app language, digits are always 0-9).
/// The format is created on every call so it follows the current language.
String formatTime(DateTime t) => westernDigits(DateFormat('hh:mm a').format(t));

/// 2h 05m / 2 س 05 د
String formatDuration(Duration d) => LocaleKeys.format_duration.tr(
  namedArgs: {
    'hours': '${d.inHours}',
    'minutes': d.inMinutes.remainder(60).toString().padLeft(2, '0'),
  },
);

class StatusInfo {
  const StatusInfo(this.text, this.background, this.foreground);

  final String text;
  final Color background;
  final Color foreground;
}

/// Status label for a record. An open record from a past day is a missing check-out
/// (HR can fix it). Open record of today is still in progress.
StatusInfo statusInfo(AttendanceRecord r) {
  if (!r.isCompleted) {
    // Compared with the date string from the server: always the 'en' locale,
    // otherwise Arabic digits would make it never equal.
    final today = DateFormat('yyyy-MM-dd', 'en').format(DateTime.now());
    if (r.workDate == today) {
      return StatusInfo(
        LocaleKeys.status_in_progress.tr(),
        Appcolors.infoBg,
        Appcolors.infoFg,
      );
    }
    return StatusInfo(
      LocaleKeys.status_missing_check_out.tr(),
      Appcolors.errorBg,
      Appcolors.errorFg,
    );
  }
  if (r.status == 'late') {
    return StatusInfo(
      LocaleKeys.status_late.tr(),
      Appcolors.warningBg,
      Appcolors.warningFg,
    );
  }
  return StatusInfo(
    LocaleKeys.status_present.tr(),
    Appcolors.successBg,
    Appcolors.successFg,
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.info});

  final StatusInfo info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: info.background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        info.text,
        style: AppText.badge.copyWith(color: info.foreground),
      ),
    );
  }
}
