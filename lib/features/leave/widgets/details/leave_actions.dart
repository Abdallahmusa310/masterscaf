import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Approve + Reject (when it is my turn to decide) or Cancel (my own pending
/// request).
class LeaveActions extends StatelessWidget {
  const LeaveActions({
    super.key,
    required this.canDecide,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onCancel,
  });

  final bool canDecide;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    if (!canDecide) {
      return Sharedboutton(
        text: context.tr(LocaleKeys.leave_cancel_request),
        color: Appcolors.white,
        bordercolor: Appcolors.error,
        colortext: Appcolors.error,
        width: double.infinity,
        height: 48.h,
        fontsize: 15.sp,
        isLoading: busy,
        loaderColor: Appcolors.orange,
        onTap: onCancel,
      );
    }

    return Column(
      children: [
        Sharedboutton(
          text: context.tr(LocaleKeys.leave_approve),
          color: Appcolors.orange,
          width: double.infinity,
          height: 52.h,
          fontsize: 16.sp,
          isLoading: busy,
          onTap: onApprove,
        ),
        SizedBox(height: 10.h),
        Sharedboutton(
          text: context.tr(LocaleKeys.leave_reject),
          color: Appcolors.white,
          bordercolor: Appcolors.error,
          colortext: Appcolors.error,
          width: double.infinity,
          height: 48.h,
          fontsize: 15.sp,
          onTap: busy ? null : onReject,
        ),
      ],
    );
  }
}
