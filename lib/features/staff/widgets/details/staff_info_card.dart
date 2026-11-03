import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/staff/data/staff_member.dart';

/// Employee id, email and department.
class StaffInfoCard extends StatelessWidget {
  const StaffInfoCard({super.key, required this.member});

  final StaffMember member;

  @override
  Widget build(BuildContext context) {
    final m = member;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Appcolors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        children: [
          _InfoRow(
            'profile.employee_id'.tr(),
            m.employeeCode ?? 'profile.not_assigned'.tr(),
          ),
          _InfoRow('profile.email'.tr(), m.email),
          _InfoRow('profile.department'.tr(), m.departmentName ?? '—'),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppText.secondary),
          SizedBox(width: 12.w),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppText.bodyBold,
            ),
          ),
        ],
      ),
    );
  }
}
