import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:masterscaf/core/theme/app_colors.dart';

/// Label on one side and an LTR value on the other (e.g. the app version).
class AboutInfoLine extends StatelessWidget {
  const AboutInfoLine({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 14.sp, color: Appcolors.black),
            ),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: Appcolors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tappable row with a Material icon or an SVG asset.
class AboutActionLine extends StatelessWidget {
  const AboutActionLine({
    super.key,
    this.icon,
    this.svgAsset,
    required this.text,
    required this.onTap,
  }) : assert(icon != null || svgAsset != null);

  final IconData? icon;
  final String? svgAsset;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Row(
          children: [
            if (svgAsset != null)
              SvgPicture.asset(svgAsset!, width: 20.sp, height: 20.sp)
            else
              Icon(icon, size: 20.sp, color: Appcolors.orange),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                text,
                style: TextStyle(fontSize: 14.sp, color: Appcolors.black),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
