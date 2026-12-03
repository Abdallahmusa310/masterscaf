import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/animated_swap.dart';
import 'package:masterscaf/features/auth/auth_header.dart';
import 'package:masterscaf/features/auth/auth_switchlink.dart';
import 'package:masterscaf/features/auth/log_in/loginform.dart';
import 'package:masterscaf/features/auth/sign_up/sign_up_form.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

enum AuthMode { login, signUp }

/// Login and sign up in ONE screen. The header (logo, language button) stays
/// where it is; switching only swaps the form below it, with a fade and a
/// size animation, so the fields grow and shrink in place.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.initialMode = AuthMode.login});

  final AuthMode initialMode;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late AuthMode _mode = widget.initialMode;

  bool get _isLogin => _mode == AuthMode.login;

  void _setMode(AuthMode mode) {
    if (mode == _mode) return;
    FocusScope.of(context).unfocus(); // closes the keyboard first
    setState(() => _mode = mode);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // On sign up, the back button returns to login instead of leaving.
      canPop: _isLogin,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setMode(AuthMode.login);
      },
      child: Scaffold(
        backgroundColor: Appcolors.backgroundcolor,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 32.h),
                AuthHeader(
                  title: context.tr(
                    _isLogin
                        ? LocaleKeys.login_welcome_back
                        : LocaleKeys.auth_create_account,
                  ),
                  subtitle: context.tr(
                    _isLogin
                        ? LocaleKeys.login_subtitle
                        : LocaleKeys.auth_join_message,
                  ),
                ),
                SizedBox(height: 12.h),
                AnimatedSwap(
                  child: _isLogin
                      ? const LoginForm(key: ValueKey('login'))
                      : const SignUpForm(key: ValueKey('signup')),
                ),
                SizedBox(height: 24.h),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: AuthSwitchLink(
                    key: ValueKey(_mode),
                    text: context.tr(
                      _isLogin
                          ? LocaleKeys.login_no_account
                          : LocaleKeys.auth_already_have_account,
                    ),
                    actionText: context.tr(
                      _isLogin
                          ? LocaleKeys.login_sign_up
                          : LocaleKeys.auth_login,
                    ),
                    onTap: () =>
                        _setMode(_isLogin ? AuthMode.signUp : AuthMode.login),
                  ),
                ),
                SizedBox(height: 24.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
