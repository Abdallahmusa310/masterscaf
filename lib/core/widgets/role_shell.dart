import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';

/// Bottom-tab container shared by all roles. Each role passes its own tabs.
/// Compact bar: the selected tab grows wider and shows its name on ONE line
/// next to its icon (cut with "…" if it is still too long); the other tabs
/// show only their icon (press and hold for the name).
class RoleShell extends StatelessWidget {
  const RoleShell({
    super.key,
    required this.navigationShell,
    required this.destinations,
  });

  final StatefulNavigationShell navigationShell;
  final List<NavigationDestination> destinations;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: _TabBar(
        destinations: destinations,
        currentIndex: navigationShell.currentIndex,
        onSelected: (index) => navigationShell.goBranch(
          index,
          // Tapping the current tab again goes back to its first screen.
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
  });

  final List<NavigationDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const _duration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final count = destinations.length;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Appcolors.white,
        border: Border(top: BorderSide(color: Appcolors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final total = constraints.maxWidth;
              // The selected tab gets up to 40% of the bar, the rest share
              // what is left.
              final selectedWidth = count > 1
                  ? math.min(total * 0.4, total / count * 1.9)
                  : total;
              final otherWidth = count > 1
                  ? (total - selectedWidth) / (count - 1)
                  : 0.0;

              return Row(
                children: [
                  for (var i = 0; i < count; i++)
                    AnimatedContainer(
                      duration: _duration,
                      curve: Curves.easeInOutCubic,
                      width: i == currentIndex ? selectedWidth : otherWidth,
                      child: _TabItem(
                        destination: destinations[i],
                        selected: i == currentIndex,
                        onTap: () => onSelected(i),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final NavigationDestination destination;
  final bool selected;
  final VoidCallback onTap;

  static const _duration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final d = destination;
    final color = selected ? Appcolors.orange : Appcolors.hint;
    final icon = selected ? (d.selectedIcon ?? d.icon) : d.icon;

    return Semantics(
      button: true,
      selected: selected,
      label: d.label,
      child: Tooltip(
        message: d.tooltip ?? d.label,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: AnimatedContainer(
              duration: _duration,
              curve: Curves.easeInOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: selected ? 12 : 0,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? Appcolors.orange.withValues(alpha: 0.2)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTheme(
                    data: IconThemeData(color: color, size: 24),
                    child: AnimatedScale(
                      scale: selected ? 1.12 : 1.0,
                      duration: _duration,
                      curve: Curves.easeOutBack, // a small "pop"
                      child: icon,
                    ),
                  ),
                  // The name grows in next to the icon of the selected tab.
                  // Flexible must be the direct child of the Row, so the
                  // AnimatedSize goes inside it (not the other way round).
                  Flexible(
                    child: AnimatedSize(
                      duration: _duration,
                      curve: Curves.easeInOutCubic,
                      alignment: AlignmentDirectional.centerStart,
                      child: selected
                          ? Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 6,
                              ),
                              child: Text(
                                d.label,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle().appFont.copyWith(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
