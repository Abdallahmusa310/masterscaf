// lib/core/widgets/shared_dropdown_field.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';

class SharedDropdownField<T> extends StatelessWidget {
  const SharedDropdownField({
    super.key,
    required this.hintText,
    required this.items,
    required this.onChanged,
    this.initialValue,
    this.validator,
  });

  final String hintText;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged; // null = disabled
  final T? initialValue;
  final String? Function(T?)? validator;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16.r),
      borderSide: BorderSide(color: color, width: 1.5),
    );

    return DropdownButtonFormField<T>(
      initialValue: initialValue,
      items: items,
      onChanged: onChanged,
      validator: validator,
      isExpanded: true,
      dropdownColor: Colors.white,
      borderRadius: BorderRadius.circular(16.r),
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: Appcolors.hint,
        size: 22.sp,
      ),
      style: const TextStyle().appFont.copyWith(
        fontSize: 14.sp,
        color: Appcolors.black,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle().appFont.copyWith(
          fontSize: 14.sp,
          color: Appcolors.hint,
          fontWeight: FontWeight.w400,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        border: border(Appcolors.border),
        enabledBorder: border(Appcolors.border),
        disabledBorder: border(Appcolors.border),
        focusedBorder: border(Appcolors.orange),
        errorBorder: border(Appcolors.error),
        focusedErrorBorder: border(Appcolors.error),
      ),
    );
  }
}
