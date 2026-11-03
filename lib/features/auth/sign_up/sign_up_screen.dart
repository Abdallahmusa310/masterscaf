import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/features/auth/auth_header.dart';
import 'package:masterscaf/features/auth/auth_switchlink.dart';
import 'package:masterscaf/features/auth/sign_up/sign_up_form.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 48.h),
              AuthHeader(
                title: context.tr(LocaleKeys.auth_create_account),
                subtitle: context.tr(LocaleKeys.auth_join_message),
              ),
              SizedBox(height: 18.h),
              const SignUpForm(),
              SizedBox(height: 24.h),
              AuthSwitchLink(
                text: context.tr(LocaleKeys.auth_already_have_account),
                actionText: context.tr(LocaleKeys.auth_login),
                onTap: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppConstants.loginScreen);
                  }
                },
              ),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }
}
