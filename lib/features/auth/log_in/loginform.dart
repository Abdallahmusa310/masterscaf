import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/password_textfield.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = AuthRepository();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    // UX validation only. Real security is enforced by the backend.
    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _error = context.tr(LocaleKeys.login_enter_credentials);
      });
      return;
    }

    if (!email.contains('@')) {
      setState(() {
        _error = context.tr(LocaleKeys.login_invalid_email);
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _auth.signIn(email: email, password: password);
      // The router redirects by role once the session is ready.
    } catch (e) {
      debugPrint('LOGIN ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SharedTextFeild(
          controller: _emailController,
          hintText: context.tr(LocaleKeys.login_email),
          textcolor: Appcolors.black,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
        ),
        SizedBox(height: 12.h),

        PasswordTextField(
          controller: _passwordController,
          hintText: context.tr(LocaleKeys.login_password),
          onFieldSubmitted: (_) => _submit(),
        ),

        // Align(
        //   alignment: Alignment.centerRight,
        //   child: TextButton(
        //     onPressed: () {}, // TODO: forgot password
        //     child: Text(
        //       context.tr(LocaleKeys.login_forgot_password),
        //       style: const TextStyle().appFont.copyWith(
        //         fontSize: 14.sp,
        //         fontWeight: FontWeight.w500,
        //         color: Appcolors.orange,
        //       ),
        //     ),
        //   ),
        // ),
        SizedBox(height: 4.h),

        Sharedboutton(
          text: context.tr(LocaleKeys.login_button),
          color: Appcolors.orange,
          width: double.infinity,
          height: 52.h,
          fontsize: 16.sp,
          isLoading: _loading,
          onTap: _submit,
        ),

        if (_error != null) ...[
          SizedBox(height: 14.h),
          ErrorBanner(message: _error!),
        ],
      ],
    );
  }
}
