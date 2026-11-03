// lib/core/widgets/pull_refresh.dart
import 'package:flutter/material.dart';
import 'package:masterscaf/core/theme/app_colors.dart';

/// Pull-to-refresh for the main tab pages.
///
/// Pulling down rebuilds [child] with a new key, so every self-loading widget inside it
/// (check-in card, holiday card, dashboard, tiles...) loads fresh data again.
/// Data that lives in the screen's own state is reloaded by [onRefresh].
///
/// [child] must be a scroll view with `physics: AlwaysScrollableScrollPhysics()`,
/// otherwise short pages cannot be pulled.
class PullRefresh extends StatefulWidget {
  const PullRefresh({
    super.key,
    required this.child,
    this.onRefresh,
    this.edgeOffset = 0,
  });

  final Widget child;
  final Future<void> Function()? onRefresh;

  /// Moves the spinner down if it hides behind the app bar.
  final double edgeOffset;

  @override
  State<PullRefresh> createState() => _PullRefreshState();
}

class _PullRefreshState extends State<PullRefresh> {
  int _generation = 0;

  Future<void> _refresh() async {
    setState(() => _generation++);
    try {
      await Future.wait<void>([
        // Keeps the spinner visible long enough while the widgets reload themselves.
        Future<void>.delayed(const Duration(milliseconds: 700)),
        if (widget.onRefresh != null) widget.onRefresh!(),
      ]);
    } catch (e) {
      debugPrint('PULL REFRESH ERROR: ${e.runtimeType} -> $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: Appcolors.orange,
      backgroundColor: Appcolors.white,
      edgeOffset: widget.edgeOffset,
      onRefresh: _refresh,
      child: KeyedSubtree(key: ValueKey(_generation), child: widget.child),
    );
  }
}
