// lib/features/splash/splash_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/features/auth/data/auth_session.dart';

class Splashscreen extends StatefulWidget {
  const Splashscreen({super.key});

  @override
  State<Splashscreen> createState() => _SplashscreenState();
}

class _SplashscreenState extends State<Splashscreen>
    with SingleTickerProviderStateMixin {
  /// How long the progress line takes to fill. The app opens right after it
  /// reaches 100%.
  static const _splashDuration = Duration(seconds: 4);

  /// Short pause on the full line so the user sees it finish.
  static const _holdAtFull = Duration(milliseconds: 250);

  static const _mainLogo = 'assets/svg/masterscaf_logo.svg';
  static const _mmgLogo = 'assets/svg/mmg_logo_outline.svg';

  late final AnimationController _controller;
  late final Animation<double> _mainFade;
  late final Animation<Offset> _mainSlide;
  late final Animation<double> _mmgFade;
  Timer? _timer;

  bool _progressDone = false;
  bool _opened = false;

  @override
  void initState() {
    super.initState();

    // One controller, two staggered steps: MasterScaff logo first (0-50%),
    // then the MMG logo and the progress line (50-100%).
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 30),
    )..forward();

    _mainFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    );
    _mainSlide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
          ),
        );
    _mmgFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
    );

    // If the line fills before the session is ready, wait for it here.
    AuthSession.instance.addListener(_tryOpen);
  }

  @override
  void dispose() {
    AuthSession.instance.removeListener(_tryOpen);
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Called when the progress line reaches 100%.
  void _onProgressEnd() {
    _timer?.cancel();
    _timer = Timer(_holdAtFull, () {
      _progressDone = true;
      _tryOpen();
    });
  }

  /// Opens the app once the line is full AND the session is ready.
  /// Also called by the session listener, so it retries by itself.
  void _tryOpen() {
    if (!mounted || !_progressDone || _opened) return;

    final session = AuthSession.instance;
    if (session.booting || session.loadingRole) return;

    _opened = true;
    // The router's redirect sends the user to the right place: login when
    // signed out, otherwise their home (or the pending screen).
    context.go(AppConstants.loginScreen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.black,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: FadeTransition(
                  opacity: _mainFade,
                  child: SlideTransition(
                    position: _mainSlide,
                    child: SvgPicture.asset(
                      _mainLogo,
                      width: 240.w,
                      semanticsLabel: 'MasterScaf',
                    ),
                  ),
                ),
              ),
            ),
            FadeTransition(
              opacity: _mmgFade,
              child: Column(
                children: [
                  SvgPicture.asset(
                    _mmgLogo,
                    width: 220.w,
                    semanticsLabel: 'MMG',
                  ),
                  SizedBox(height: 20.h),
                  _ProgressLine(
                    duration: _splashDuration,
                    onEnd: _onProgressEnd,
                  ),
                ],
              ),
            ),
            SizedBox(height: 28.h),
          ],
        ),
      ),
    );
  }
}

/// Thin line that fills over [duration] and calls [onEnd] at 100%.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.duration, required this.onEnd});

  final Duration duration;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120.w,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2.r),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: duration,
          onEnd: onEnd,
          builder: (context, value, child) => LinearProgressIndicator(
            value: value,
            minHeight: 2.h,
            color: Appcolors.orange,
            backgroundColor: Colors.white12,
          ),
        ),
      ),
    );
  }
}
