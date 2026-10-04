// lib/core/router/app_router.dart  (keep your real path)
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/widgets/app_transitions.dart';
import 'package:masterscaf/features/auth/log_in/login_screen.dart';
import 'package:masterscaf/features/auth/sign_up/sign_up_screen.dart';
import 'package:masterscaf/features/home/home_screen.dart';
import 'package:masterscaf/features/splash/splash_screen.dart';

final GoRouter router = GoRouter(
  initialLocation: AppConstants.splashScreen,
  routes: [
    GoRoute(
      path: AppConstants.splashScreen,
      builder: (BuildContext context, GoRouterState state) {
        return const Splashscreen();
      },
    ),
    GoRoute(
      path: AppConstants.loginScreen,
      pageBuilder: (BuildContext context, GoRouterState state) {
        return appPage(state: state, child: const LoginScreen());
      },
    ),
    GoRoute(
      path: AppConstants.signUpScreen,
      pageBuilder: (BuildContext context, GoRouterState state) {
        return appPage(state: state, child: const SignUpScreen());
      },
    ),
    GoRoute(
      path: AppConstants.homeScreen,
      pageBuilder: (BuildContext context, GoRouterState state) {
        return appPage(state: state, child: const HomeScreen());
      },
    ),
  ],
);
