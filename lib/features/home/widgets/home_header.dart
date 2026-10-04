// lib/features/home/widgets/home_header.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.greeting,
    required this.userName,
    required this.date,
  });

  final String greeting;
  final String userName;
  final String date;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: const TextStyle().appFont.copyWith(
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
            color: Appcolors.hint,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          userName,
          style: const TextStyle().appFont.copyWith(
            fontSize: 26.sp,
            fontWeight: FontWeight.w800,
            color: Appcolors.black,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          date,
          style: const TextStyle().appFont.copyWith(
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
            color: Appcolors.hint,
          ),
        ),
      ],
    );
  }
}
