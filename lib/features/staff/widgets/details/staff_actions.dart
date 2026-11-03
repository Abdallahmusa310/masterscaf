import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/features/staff/data/staff_member.dart';

/// HR actions: edit details and enable / disable the account.
/// [canToggleStatus] is false for the HR user's own account.
class StaffActions extends StatelessWidget {
  const StaffActions({
    super.key,
    required this.member,
    required this.busy,
    required this.canToggleStatus,
    required this.onEdit,
    required this.onToggleStatus,
  });

  final StaffMember member;
  final bool busy;
  final bool canToggleStatus;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final disabled = member.isDisabled;
    return Column(
      children: [
        Sharedboutton(
          text: 'staff_details.edit_details'.tr(),
          color: Appcolors.white,
          bordercolor: Appcolors.border,
          colortext: Appcolors.black,
          width: double.infinity,
          height: 48.h,
          fontsize: 15.sp,
          onTap: busy ? null : onEdit,
        ),
        if (canToggleStatus) ...[
          SizedBox(height: 10.h),
          Sharedboutton(
            text: disabled
                ? 'staff_details.enable_account'.tr()
                : 'staff_details.disable_account'.tr(),
            color: Appcolors.white,
            bordercolor: disabled ? Appcolors.border : Appcolors.error,
            colortext: disabled ? Appcolors.black : Appcolors.error,
            width: double.infinity,
            height: 48.h,
            fontsize: 15.sp,
            isLoading: busy,
            loaderColor: Appcolors.orange,
            onTap: onToggleStatus,
          ),
        ],
      ],
    );
  }
}
