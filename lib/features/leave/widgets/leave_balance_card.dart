import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

class LeaveBalanceCard extends StatelessWidget {
  const LeaveBalanceCard({super.key, required this.balance, this.title});

  final LeaveBalance balance;

  /// Falls back to the translated "Remaining this year" when null.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final b = balance;
    final used = b.approved + b.pending;
    final progress = b.total == 0 ? 0.0 : (used / b.total).clamp(0.0, 1.0);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Appcolors.white,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title ?? context.tr(LocaleKeys.leave_remaining_this_year),
            style: AppText.secondary,
          ),
          SizedBox(height: 4.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${b.remaining}', style: AppText.h1),
              SizedBox(width: 6.w),
              Padding(
                padding: EdgeInsets.only(bottom: 3.h),
                child: Text(
                  LocaleKeys.leave_of_total.plural(b.total),
                  style: AppText.secondary,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8.h,
              color: Appcolors.orange,
              backgroundColor: Appcolors.border,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            context.tr(
              LocaleKeys.leave_taken_pending,
              namedArgs: {
                'approved': '${b.approved}',
                'pending': '${b.pending}',
              },
            ),
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
