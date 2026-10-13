import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';

class Sharedboutton extends StatelessWidget {
  const Sharedboutton({
    super.key,
    required this.text,
    required this.onTap,
    required this.color,
    this.bordercolor,
    this.colortext,
    this.borderRadius,
    this.width,
    this.height,
    this.isLoading = false,
    this.fontsize,
    this.loaderColor,
  });

  final String text;
  final double? width, height, borderRadius;
  final void Function()? onTap;
  final bool isLoading;
  final Color color;
  final Color? colortext, bordercolor, loaderColor;
  final double? fontsize;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius ?? 16.r);
    final enabled = onTap != null && !isLoading;

    return Opacity(
      // Looks disabled when there is no action; stays solid while loading.
      opacity: (onTap == null && !isLoading) ? 0.5 : 1,
      child: Material(
        color: color,
        borderRadius: radius,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: radius,
          child: Container(
            height: height ?? 50.h,
            width: width ?? 316.w,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: bordercolor ?? Colors.transparent,
                width: 1.5.w,
              ),
            ),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 22.w,
                      height: 22.h,
                      child: CircularProgressIndicator(
                        color: loaderColor ?? colortext ?? Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      text,
                      style: const TextStyle().appFont.copyWith(
                        fontSize: fontsize ?? 18.sp,
                        fontWeight: FontWeight.w700,
                        color: colortext ?? Colors.white,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
