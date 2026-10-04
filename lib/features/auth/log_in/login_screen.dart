// lib/features/auth/login_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/features/auth/auth_header.dart';
import 'package:masterscaf/features/auth/auth_switchlink.dart';
import 'package:masterscaf/features/auth/log_in/loginform.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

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
              SizedBox(height: 100.h),
              const AuthHeader(
                title: 'Welcome back',
                subtitle: 'Sign in to MasterScaff Attendance',
              ),
              SizedBox(height: 18.h),
              const LoginForm(),
              SizedBox(height: 24.h),
              AuthSwitchLink(
                text: "Don't have an account?",
                actionText: 'Sign up',
                onTap: () => context.push(AppConstants.signUpScreen),
              ),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }
}
