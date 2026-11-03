import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/staff/data/staff_member.dart';

/// Avatar with initials, name, and the role / account-status badges.
class StaffHeader extends StatelessWidget {
  const StaffHeader({super.key, required this.member});

  final StaffMember member;

  String get _initials {
    final parts = member.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final m = member;
    return Column(
      children: [
        CircleAvatar(
          radius: 36.r,
          backgroundColor: Appcolors.black,
          child: Text(
            _initials,
            style: AppText.h2.copyWith(color: Appcolors.orange),
          ),
        ),
        SizedBox(height: 12.h),
        Text(m.name, textAlign: TextAlign.center, style: AppText.h2),
        SizedBox(height: 6.h),
        Wrap(
          spacing: 8.w,
          children: [
            StatusBadge(
              info: m.isHr
                  ? StatusInfo(
                      'profile.role_hr'.tr(),
                      Appcolors.infoBg,
                      Appcolors.infoFg,
                    )
                  : StatusInfo(
                      'profile.role_employee'.tr(),
                      Appcolors.neutralBg,
                      Appcolors.textSecondary,
                    ),
            ),
            StatusBadge(
              info: m.isDisabled
                  ? StatusInfo(
                      'staff_details.disabled'.tr(),
                      Appcolors.errorBg,
                      Appcolors.errorFg,
                    )
                  : StatusInfo(
                      'staff_details.active'.tr(),
                      Appcolors.successBg,
                      Appcolors.successFg,
                    ),
            ),
          ],
        ),
      ],
    );
  }
}
