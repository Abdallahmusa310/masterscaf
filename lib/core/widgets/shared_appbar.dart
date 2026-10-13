import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SharedSliverAppBar extends StatelessWidget {
  const SharedSliverAppBar({
    super.key,
    this.actions,
    this.showBack = false,
    this.showAccentLine = false,
  });

  /// Extra action buttons. Use IconButton (48px wide) so the wordmark stays centered.
  final List<Widget>? actions;
  final bool showBack;

  /// Orange line under the bar (scrolls away together with the bar).
  final bool showAccentLine;

  // TODO: replace with Appcolors constants.
  static const Color _brandOrange = Color(0xFFF58319);
  static const double _slotWidth = 48;

  @override
  Widget build(BuildContext context) {
    final rightWidth = (actions?.length ?? 0) * _slotWidth;

    return SliverAppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      pinned: false,
      floating: false,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      automaticallyImplyLeading: false,
      leadingWidth: rightWidth > 0 ? rightWidth : null,
      leading: showBack
          ? const Align(
              alignment: Alignment.centerLeft,
              child: BackButton(color: Colors.black),
            )
          : null,
      title: SvgPicture.asset(
        'assets/svg/masterscaf_wordmark_black.svg',
        height: 20.h,
        fit: BoxFit.contain,
        semanticsLabel: 'MASTERSCAF',
        errorBuilder: (context, error, stackTrace) {
          debugPrint('Wordmark failed to load: $error');
          return const Text(
            'MASTERSCAF',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
            ),
          );
        },
      ),
      actions: actions,
      bottom: showAccentLine
          ? PreferredSize(
              preferredSize: const Size.fromHeight(2),
              child: Container(height: 2, color: _brandOrange),
            )
          : null,
    );
  }
}
