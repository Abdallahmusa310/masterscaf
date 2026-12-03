import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/initials_avatar.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/dashboard/data/daily_row.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// One employee in the day's list: avatar, name, times and status.
class DailyRowTile extends StatelessWidget {
  const DailyRowTile({super.key, required this.row, required this.onTap});

  final DailyRow row;
  final VoidCallback onTap;

  /// Times from attendance_format keep the app language (am/pm) but use
  /// 0-9 digits.
  String _t(DateTime d) => westernDigits(formatTime(d));

  String _times(BuildContext context) {
    final checkIn = row.checkIn;
    final checkOut = row.checkOut;
    if (checkIn == null) return context.tr(LocaleKeys.daily_no_check_in);
    if (checkOut == null) {
      return context.tr(
        LocaleKeys.daily_in_time,
        namedArgs: {'time': _t(checkIn)},
      );
    }
    return context.tr(
      LocaleKeys.daily_in_out,
      namedArgs: {'checkin': _t(checkIn), 'checkout': _t(checkOut)},
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              InitialsAvatar(name: row.name, radius: 18, style: AppText.badge),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.name, style: AppText.bodyBold),
                    Text(_times(context), style: AppText.caption),
                    if (row.missingCheckOut)
                      Text(
                        context.tr(LocaleKeys.daily_missing_check_out),
                        style: AppText.caption.copyWith(
                          color: Appcolors.errorFg,
                        ),
                      ),
                  ],
                ),
              ),
              StatusBadge(info: dayStatusInfo(row)),
            ],
          ),
        ),
      ),
    );
  }
}
