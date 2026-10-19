import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/widgets/check_in_card.dart';
import 'package:masterscaf/features/holiday/widgets/next_holiday_card.dart';
import 'package:masterscaf/features/profile/data/profile_repository.dart';

class EmployeeHomeScreen extends StatefulWidget {
  const EmployeeHomeScreen({super.key});

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  String? _name;

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    try {
      final name = await ProfileRepository().fetchMyName();
      if (mounted) setState(() => _name = name);
    } catch (_) {
      // The name is cosmetic: keep the greeting without it.
    }
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            const SharedSliverAppBar(),
            SliverPadding(
              padding: EdgeInsets.all(20.w),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(_greeting, style: AppText.secondary),
                  Text(_name ?? ' ', style: AppText.h1),
                  Text(
                    DateFormat('EEEE, d MMM yyyy').format(DateTime.now()),
                    style: AppText.secondary,
                  ),
                  SizedBox(height: 20.h),
                  const CheckInCard(),
                  const NextHolidayCard(),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
