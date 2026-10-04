// lib/core/widgets/shared_text_feild.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';

class SharedTextFeild extends StatelessWidget {
  const SharedTextFeild({
    super.key,
    required this.hintText,
    required this.textcolor,
    this.prefix,
    this.hintStyle,
    this.suffix,
    this.validator,
    this.controller,
    this.onChanged,
    this.onFieldSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.obscureText = false,
    this.autocorrect = true,
    this.minLines,
    this.maxLines = 1,
    this.autovalidateMode,
  });

  final bool obscureText;
  final bool autocorrect;
  final String hintText;
  final Widget? suffix;
  final Widget? prefix;
  final TextStyle? hintStyle;
  final String? Function(String?)? validator;
  final TextEditingController? controller;
  final void Function(String)? onChanged;
  final void Function(String)? onFieldSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Color textcolor;

  final int? minLines;
  final int? maxLines;
  final AutovalidateMode? autovalidateMode;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextFormField(
      textAlign: TextAlign.start,
      textAlignVertical: TextAlignVertical.center,
      obscureText: obscureText,
      autocorrect: autocorrect,
      inputFormatters: inputFormatters,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      controller: controller,
      validator: validator,
      autovalidateMode: autovalidateMode,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      minLines: minLines,
      maxLines: maxLines,
      style: const TextStyle().appFont.copyWith(
        color: textcolor,
        fontSize: 14.sp,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle:
            hintStyle ??
            const TextStyle().appFont.copyWith(
              fontSize: 14.sp,
              color: Appcolors.hint,
              fontWeight: FontWeight.w400,
            ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        border: border(Appcolors.border),
        enabledBorder: border(Appcolors.border),
        focusedBorder: border(Appcolors.orange),
        errorBorder: border(Appcolors.error),
        focusedErrorBorder: border(Appcolors.error),
        prefixIcon: prefix != null
            ? Padding(
                padding: EdgeInsetsDirectional.only(start: 16.w, end: 8.w),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 24.h),
                  child: prefix,
                ),
              )
            : null,
        prefixIconConstraints: BoxConstraints(minHeight: 24.h),
        suffixIcon: suffix == null
            ? null
            : Padding(
                padding: EdgeInsetsDirectional.only(end: 16.w),
                child: suffix,
              ),
        suffixIconConstraints: BoxConstraints(minWidth: 24.w, minHeight: 24.h),
      ),
    );
  }
}
