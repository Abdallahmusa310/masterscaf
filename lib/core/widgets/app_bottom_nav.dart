// lib/core/widgets/app_bottom_nav.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';

/// Employee navigation (text only, like the prototype): Home · Attendance · Leave · Profile
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.currentIndex, this.onTap});

  static const _labels = ['Home', 'Attendance', 'Leave', 'Profile'];

  final int currentIndex;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Appcolors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56.h,
          child: Row(
            children: [
              for (var i = 0; i < _labels.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: onTap == null ? null : () => onTap!(i),
                    child: Center(
                      child: Text(
                        _labels[i],
                        style: const TextStyle().appFont.copyWith(
                          fontSize: 13.sp,
                          fontWeight: i == currentIndex
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: i == currentIndex
                              ? Appcolors.orange
                              : Appcolors.hint,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
