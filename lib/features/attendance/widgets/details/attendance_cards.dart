import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/widgets/info_card.dart';
import 'package:masterscaf/core/widgets/open_map.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/widgets/attendance_location_info.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Check-in, check-out and total hours.
class AttendanceTimesCard extends StatelessWidget {
  const AttendanceTimesCard({super.key, required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final r = record;
    return InfoCard(
      children: [
        InfoRow(
          LocaleKeys.attendance_details_check_in.tr(),
          formatTime(r.checkIn),
        ),
        InfoRow(
          LocaleKeys.attendance_details_check_out.tr(),
          r.checkOut == null ? '—' : formatTime(r.checkOut!),
        ),
        InfoRow(
          LocaleKeys.attendance_details_total_hours.tr(),
          r.worked == null ? '—' : formatDuration(r.worked!),
        ),
      ],
    );
  }
}

/// How far the check-in / check-out was from the place the employee is
/// compared with (company location or the work location assigned by HR).
/// The coordinates stay behind the "View on map" link.
class AttendanceLocationsCard extends StatelessWidget {
  const AttendanceLocationsCard({super.key, required this.record});

  final AttendanceRecord record;

  VoidCallback? _mapTap(BuildContext context, double? lat, double? lng) {
    if (lat == null || lng == null) return null;
    return () => openMapWithFeedback(context, lat, lng);
  }

  @override
  Widget build(BuildContext context) {
    final r = record;
    return InfoCard(
      children: [
        AttendanceLocationInfo(
          title: LocaleKeys.attendance_details_check_in_location.tr(),
          distanceM: r.checkInDistanceM,
          inRange: r.checkInInRange,
          place: r.checkInPlace,
          onViewMap: _mapTap(context, r.checkInLat, r.checkInLng),
        ),
        if (r.checkOut != null) ...[
          SizedBox(height: 12.h),
          AttendanceLocationInfo(
            title: LocaleKeys.attendance_details_check_out_location.tr(),
            distanceM: r.checkOutDistanceM,
            inRange: r.checkOutInRange,
            place: r.checkOutPlace,
            onViewMap: _mapTap(context, r.checkOutLat, r.checkOutLng),
          ),
        ],
      ],
    );
  }
}

/// Where the record came from, and whether HR edited it.
class AttendanceMetaCard extends StatelessWidget {
  const AttendanceMetaCard({super.key, required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      children: [
        InfoRow(LocaleKeys.attendance_details_source.tr(), record.source),
        if (record.wasEdited)
          InfoRow(
            LocaleKeys.attendance_details_edited.tr(),
            LocaleKeys.attendance_details_by_hr.tr(),
          ),
      ],
    );
  }
}
