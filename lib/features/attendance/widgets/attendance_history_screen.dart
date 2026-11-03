import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/widgets/monthly_attendance_list.dart';

/// My own attendance history.
class AttendanceHistoryScreen extends StatelessWidget {
  const AttendanceHistoryScreen({
    super.key,
    this.detailsBasePath = AppConstants.employeeAttendance,
  });

  /// Where the details screen lives (differs per area).
  final String detailsBasePath;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            const SharedSliverAppBar(showBack: true),
            SliverPadding(
              padding: EdgeInsets.all(16.w),
              sliver: SliverToBoxAdapter(
                child: MonthlyAttendanceList(
                  onOpen: (r) => context.push('$detailsBasePath/${r.id}'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
