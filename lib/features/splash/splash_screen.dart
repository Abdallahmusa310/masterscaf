// lib/features/splash/splash_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';

class Splashscreen extends StatefulWidget {
  const Splashscreen({super.key});

  @override
  State<Splashscreen> createState() => _SplashscreenState();
}

class _SplashscreenState extends State<Splashscreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 4), _goNext);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _goNext() {
    if (!mounted) return;
    // TODO: replace with session check + my_app_role() redirect
    context.replace(AppConstants.loginScreen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.black,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/svg/logo.svg', width: 90.w, height: 90.w),
            SizedBox(height: 22.h),
            Text(
              'MasterScaf',
              style: const TextStyle().appFont.copyWith(
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                color: Appcolors.white,
              ),
            ),
            Text(
              'Attendance',
              style: const TextStyle().appFont.copyWith(
                fontSize: 18.sp,
                fontWeight: FontWeight.w500,
                color: Appcolors.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
