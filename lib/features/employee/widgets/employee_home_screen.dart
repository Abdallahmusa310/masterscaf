import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/core/widgets/pull_refresh.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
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
      if (mounted) {
        setState(() => _name = name);
      }
    } catch (_) {
      // Keep the screen usable if loading the name fails.
    }
  }

  String get _greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return LocaleKeys.home_good_morning.tr();
    }

    if (hour < 18) {
      return LocaleKeys.home_good_afternoon.tr();
    }

    return LocaleKeys.home_good_evening.tr();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final date = DateFormat(
      'EEEE, d MMM yyyy',
      locale.languageCode,
    ).format(DateTime.now());

    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        top: false,
        child: PullRefresh(
          child: CustomScrollView(
            slivers: [
              const SharedSliverAppBar(),
              SliverPadding(
                padding: EdgeInsets.all(20.w),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Text(_greeting, style: AppText.secondary),
                    Text(_name ?? ' ', style: AppText.h1),
                    Text(date, style: AppText.secondary),
                    SizedBox(height: 20.h),
                    const CheckInCard(),
                    const NextHolidayCard(),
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
