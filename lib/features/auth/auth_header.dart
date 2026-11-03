// lib/core/widgets/auth_header.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/svg/masterscaf_logo_light_bg.svg',
          width: 240.w, // width only: keeps the logo's aspect ratio
          fit: BoxFit.contain,
        ),
        SizedBox(height: 18.h),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle().appFont.copyWith(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            color: Appcolors.black,
          ),
        ),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle().appFont.copyWith(
            fontSize: 18.sp,
            fontWeight: FontWeight.w500,
            color: Appcolors.hint,
          ),
        ),
      ],
    );
  }
}
