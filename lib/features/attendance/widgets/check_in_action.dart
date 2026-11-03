import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// The main button: Check in, Check out, or the worked total when done.
class CheckInAction extends StatelessWidget {
  const CheckInAction({
    super.key,
    required this.today,
    required this.busy,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  final AttendanceRecord? today;
  final bool busy;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;

  @override
  Widget build(BuildContext context) {
    final t = today;

    if (t == null) {
      return _button(
        LocaleKeys.attendance_check_in_button.tr(),
        Appcolors.orange,
        onCheckIn,
      );
    }
    if (!t.isCompleted) {
      return _button(
        LocaleKeys.attendance_check_in_checkout_button.tr(),
        Appcolors.black,
        onCheckOut,
      );
    }

    final worked = t.worked;
    if (worked == null) return const SizedBox.shrink();
    return Center(
      child: Text(
        LocaleKeys.attendance_check_in_total.tr(
          namedArgs: {'duration': formatDuration(worked)},
        ),
        style: AppText.title,
      ),
    );
  }

  Widget _button(String text, Color color, VoidCallback onTap) {
    return Sharedboutton(
      text: text,
      color: color,
      width: double.infinity,
      height: 64.h,
      isLoading: busy,
      onTap: onTap,
    );
  }
}
