import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/widgets/check_in_card.dart';
import 'package:masterscaf/features/dashboard/widgets/daily_overview.dart';
import 'package:masterscaf/features/leave/widgets/pending_leave_tile.dart';

class HrDashboardScreen extends StatelessWidget {
  const HrDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14.r);
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            const SharedSliverAppBar(showBack: true),
            SliverPadding(
              padding: EdgeInsets.all(20.w),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // HR also checks in and out, like everyone else.
                  const CheckInCard(),
                  SizedBox(height: 16.h),
                  Material(
                    color: Appcolors.white,
                    borderRadius: radius,
                    child: InkWell(
                      borderRadius: radius,
                      onTap: () => context.push(AppConstants.hrAccounts),
                      child: Padding(
                        padding: EdgeInsets.all(16.w),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.how_to_reg,
                              color: Appcolors.orange,
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('New accounts', style: AppText.bodyBold),
                                  Text(
                                    'Approve or reject sign-ups',
                                    style: AppText.caption,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  const PendingLeaveTile(),

                  SizedBox(height: 20.h),
                  const DailyOverview(
                    title: "Today's attendance",
                    employeeBasePath: AppConstants.hrStaff,
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
