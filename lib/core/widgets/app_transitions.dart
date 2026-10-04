// lib/core/router/app_transitions.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Soft slide + fade page transition used by all routes.
CustomTransitionPage<T> appPage<T>({
  required GoRouterState state,
  required Widget child,
}) {
  // TEMP debug: if this never prints when you open Sign up, the router in use is not this one.
  debugPrint('appPage -> ${state.uri}');

  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 600),
    reverseTransitionDuration: const Duration(milliseconds: 500),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeInOutCubic,
        reverseCurve: Curves.easeInOutCubic,
      );
      final secondaryCurved = CurvedAnimation(
        parent: secondaryAnimation,
        curve: Curves.easeInOutCubic,
        reverseCurve: Curves.easeInOutCubic,
      );

      // Incoming page: fade + slide from the right.
      final incoming = FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.25, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );

      // Page underneath: drifts slightly to the left while covered.
      return SlideTransition(
        position: Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.1, 0),
        ).animate(secondaryCurved),
        child: incoming,
      );
    },
  );
}
