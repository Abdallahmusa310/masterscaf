import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';

/// Standard page: shared app bar + scrolling content (+ optional pull-to-refresh).
/// Pass the content as [children] (plain widgets, not scrollables).
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.children,
    this.showBack = false,
    this.actions,
    this.onRefresh,
  });

  final List<Widget> children;

  /// True for pages opened with push (they need a back button).
  final bool showBack;
  final List<Widget>? actions;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final scroll = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SharedSliverAppBar(showBack: showBack, actions: actions),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
          sliver: SliverList(delegate: SliverChildListDelegate(children)),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: onRefresh == null
          ? scroll
          : RefreshIndicator(
              color: Appcolors.orange,
              onRefresh: onRefresh!,
              child: scroll,
            ),
    );
  }
}
