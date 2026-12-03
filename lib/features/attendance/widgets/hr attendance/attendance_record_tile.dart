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
/// It also shows how far the employee was from the place they are compared
/// with (company location or the work location set by HR).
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
              _DistanceLine(
                label: context.tr(LocaleKeys.attendance_details_check_in),
                distanceM: r.checkInDistanceM,
                inRange: r.checkInInRange,
                place: r.checkInPlace,
              ),
              if (out != null)
                _DistanceLine(
                  label: context.tr(LocaleKeys.attendance_details_check_out),
                  distanceM: r.checkOutDistanceM,
                  inRange: r.checkOutInRange,
                  place: r.checkOutPlace,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Check-in: 120 m away · Main office". Green inside the work area, red
/// outside it. Shows nothing when there is no distance and no in-range flag
/// (old records).
class _DistanceLine extends StatelessWidget {
  const _DistanceLine({
    required this.label,
    required this.distanceM,
    required this.inRange,
    this.place,
  });

  final String label;
  final num? distanceM;
  final bool? inRange;
  final String? place;

  String _distance(BuildContext context, num meters) {
    if (meters >= 1000) {
      return context.tr(
        LocaleKeys.hr_attendance_distance_km_away,
        namedArgs: {'value': westernDigits((meters / 1000).toStringAsFixed(1))},
      );
    }
    return context.tr(
      LocaleKeys.hr_attendance_distance_m_away,
      namedArgs: {'value': westernDigits('${meters.round()}')},
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = distanceM;
    final p = place;

    final parts = <String>[
      if (inRange == false) context.tr(LocaleKeys.hr_attendance_outside_area),
      if (m != null) _distance(context, m),
      if (p != null && p.isNotEmpty) p,
    ];
    if (parts.isEmpty) return const SizedBox.shrink();

    final color = switch (inRange) {
      true => Appcolors.successFg,
      false => Appcolors.errorFg,
      null => Appcolors.hint,
    };

    return Padding(
      padding: EdgeInsets.only(top: 4.h),
      child: Row(
        children: [
          Icon(Icons.place_outlined, size: 14.sp, color: color),
          SizedBox(width: 4.w),
          Expanded(
            child: Text(
              '$label: ${parts.join(' · ')}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
