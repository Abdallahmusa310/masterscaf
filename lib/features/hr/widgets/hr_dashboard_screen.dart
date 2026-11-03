import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/pull_refresh.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/widgets/check_in_card.dart';
import 'package:masterscaf/features/dashboard/widgets/daily_overview.dart';
import 'package:masterscaf/features/holiday/widgets/next_holiday_card.dart';
import 'package:masterscaf/features/hr/widgets/pending_accounts_tile.dart';
import 'package:masterscaf/features/leave/widgets/pending_leave_tile.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

class HrDashboardScreen extends StatelessWidget {
  const HrDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        top: false,
        child: PullRefresh(
          child: CustomScrollView(
            slivers: [
              const SharedSliverAppBar(showBack: false),
              SliverPadding(
                padding: EdgeInsets.all(20.w),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // HR also checks in and out, like everyone else.
                    const CheckInCard(),
                    const NextHolidayCard(),
                    SizedBox(height: 16.h),
                    const PendingAccountsTile(),
                    SizedBox(height: 12.h),
                    const PendingLeaveTile(),
                    SizedBox(height: 20.h),
                    DailyOverview(
                      title: context.tr(
                        LocaleKeys.attendance_check_in_today_title,
                      ),

                      employeeBasePath: AppConstants.hrStaff,
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
