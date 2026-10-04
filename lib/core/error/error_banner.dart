// lib/core/widgets/error_banner.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';

class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: Appcolors.errorBg,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Text(
        message,
        style: TextStyle(color: Appcolors.error, fontSize: 12.sp),
      ),
    );
  }
}
