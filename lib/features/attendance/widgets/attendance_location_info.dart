import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// 56 m / 1.1 km, in the app language (digits are always 0-9).
String formatDistance(BuildContext context, int meters) {
  if (meters < 1000) {
    return context.tr(
      LocaleKeys.attendance_distance_meters,
      namedArgs: {'value': '$meters'},
    );
  }
  return context.tr(
    LocaleKeys.attendance_distance_km,
    namedArgs: {'value': (meters / 1000).toStringAsFixed(1)},
  );
}

/// One check-in or check-out: how far it was from the place the employee is compared with
/// (the company location, or the work location assigned by HR), instead of raw coordinates.
/// The numbers are stored by the database at the moment of the check-in / check-out.
class AttendanceLocationInfo extends StatelessWidget {
  const AttendanceLocationInfo({
    super.key,
    required this.title,
    required this.distanceM,
    required this.inRange,
    this.place,
    this.onViewMap,
  });

  /// "Check-in location" / "Check-out location".
  final String title;

  /// null = no company or work location was set at that time.
  final int? distanceM;
  final bool? inRange;

  /// Name of the work location, null = the company location.
  final String? place;

  /// Optional: opens the point on a map (the raw coordinates stay behind this link).
  final VoidCallback? onViewMap;

  @override
  Widget build(BuildContext context) {
    final distance = distanceM;
    final inside = inRange;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.caption),
        SizedBox(height: 4.h),
        if (distance == null)
          Text(
            context.tr(LocaleKeys.attendance_distance_unknown),
            style: AppText.secondary,
          )
        else
          Row(
            children: [
              Expanded(
                child: Text(
                  place == null
                      ? context.tr(
                          LocaleKeys.attendance_distance_from_company,
                          namedArgs: {
                            'distance': formatDistance(context, distance),
                          },
                        )
                      : context.tr(
                          LocaleKeys.attendance_distance_from_place,
                          namedArgs: {
                            'distance': formatDistance(context, distance),
                            'place': place!,
                          },
                        ),
                  style: AppText.bodyBold,
                ),
              ),
              if (inside != null) ...[
                SizedBox(width: 8.w),
                StatusBadge(
                  info: inside
                      ? StatusInfo(
                          context.tr(LocaleKeys.attendance_distance_inside),
                          Appcolors.successBg,
                          Appcolors.successFg,
                        )
                      : StatusInfo(
                          context.tr(LocaleKeys.attendance_distance_outside),
                          Appcolors.warningBg,
                          Appcolors.warningFg,
                        ),
                ),
              ],
            ],
          ),
        if (onViewMap != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onViewMap,
              icon: Icon(
                Icons.map_outlined,
                size: 18.sp,
                color: Appcolors.orange,
              ),
              label: Text(
                context.tr(LocaleKeys.attendance_details_view_on_map),
                style: AppText.link,
              ),
            ),
          ),
      ],
    );
  }
}
