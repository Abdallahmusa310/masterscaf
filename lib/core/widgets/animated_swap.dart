import 'package:flutter/material.dart';

/// Swaps [child] with a fade and a small slide, while the size animates to
/// the new child's size. Give [child] a key that changes when it should swap.
///
/// The old child is laid over the new one (it does not decide the size), so
/// the size starts changing together with the fade instead of after it. When
/// the old child is taller, it is clipped as the space collapses.
class AnimatedSwap extends StatelessWidget {
  const AnimatedSwap({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 350),
    this.slide = 0.06,
  });

  final Widget child;
  final Duration duration;

  /// How far the content slides while it fades, as a fraction of its own
  /// height (0 = no slide).
  final double slide;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeInOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset(0, slide),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [
            for (final p in previous)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                // The old content fades out and can no longer be tapped.
                child: IgnorePointer(child: p),
              ),
            if (current != null) current,
          ],
        ),
        child: child,
      ),
    );
  }
}
