import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';

/// Named text styles. Use `AppText.title`, or `AppText.body.copyWith(color: ...)`.
class AppText {
  static TextStyle _base(double size, FontWeight weight, Color color) =>
      const TextStyle().appFont.copyWith(
        fontSize: size,
        fontWeight: weight,
        color: color,
      );

  static TextStyle get h1 => _base(24.sp, FontWeight.w800, Appcolors.black);
  static TextStyle get h2 => _base(20.sp, FontWeight.w800, Appcolors.black);
  static TextStyle get title => _base(16.sp, FontWeight.w700, Appcolors.black);
  static TextStyle get body => _base(14.sp, FontWeight.w400, Appcolors.black);
  static TextStyle get bodyBold =>
      _base(14.sp, FontWeight.w700, Appcolors.black);
  static TextStyle get secondary =>
      _base(14.sp, FontWeight.w400, Appcolors.textSecondary);
  static TextStyle get caption =>
      _base(12.sp, FontWeight.w400, Appcolors.textSecondary);
  static TextStyle get badge => _base(12.sp, FontWeight.w600, Appcolors.black);
  static TextStyle get link => _base(14.sp, FontWeight.w600, Appcolors.orange);
}
