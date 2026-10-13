import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';

final _timeFormat = DateFormat('hh:mm a');

String formatTime(DateTime t) => _timeFormat.format(t);

String formatDuration(Duration d) =>
    '${d.inHours}h ${d.inMinutes.remainder(60).toString().padLeft(2, '0')}m';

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
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (r.workDate == today) {
      return const StatusInfo(
        'In progress',
        Appcolors.infoBg,
        Appcolors.infoFg,
      );
    }
    return const StatusInfo(
      'Missing check-out',
      Appcolors.errorBg,
      Appcolors.errorFg,
    );
  }
  if (r.status == 'late') {
    return const StatusInfo('Late', Appcolors.warningBg, Appcolors.warningFg);
  }
  return const StatusInfo('Present', Appcolors.successBg, Appcolors.successFg);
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
