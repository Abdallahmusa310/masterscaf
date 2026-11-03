import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

class PasswordTextField extends StatefulWidget {
  const PasswordTextField({
    super.key,
    this.controller,
    this.hintText,
    this.textInputAction = TextInputAction.done,
    this.onFieldSubmitted,
    this.validator,
  });

  final TextEditingController? controller;
  final String? hintText;
  final TextInputAction textInputAction;
  final void Function(String)? onFieldSubmitted;
  final String? Function(String?)? validator;

  @override
  State<PasswordTextField> createState() => _PasswordTextFieldState();
}

class _PasswordTextFieldState extends State<PasswordTextField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return SharedTextFeild(
      controller: widget.controller,
      hintText: widget.hintText ?? context.tr(LocaleKeys.auth_password),
      textcolor: Appcolors.black,
      obscureText: _obscure,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onFieldSubmitted,
      validator: widget.validator,
      suffix: GestureDetector(
        onTap: () => setState(() => _obscure = !_obscure),
        child: Icon(
          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 18.sp,
          color: Appcolors.hint,
        ),
      ),
    );
  }
}
