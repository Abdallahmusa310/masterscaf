import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';
import 'package:masterscaf/core/widgets/animated_swap.dart';
import 'package:masterscaf/core/widgets/language_button.dart';

/// Logo + title for the login / sign up screen, with a language button.
/// The logo and the button never move; when [title] changes, the title and
/// subtitle fade into the new ones.
class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.showLanguage = true,
  });

  final String title;
  final String subtitle;
  final bool showLanguage;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLanguage) ...[
          const Align(
            // End of the line in both directions (right in English, left in Arabic).
            alignment: AlignmentDirectional.centerStart,
            child: LanguageButton(),
          ),
          SizedBox(height: 32.h),
        ],
        SvgPicture.asset(
          'assets/svg/masterscaf_logo.svg',
          width: 240.w, // width only: keeps the logo's aspect ratio
          fit: BoxFit.contain,
        ),
        SizedBox(height: 18.h),
        AnimatedSwap(
          child: Column(
            key: ValueKey(title),
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle().appFont.copyWith(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: Appcolors.black,
                ),
              ),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle().appFont.copyWith(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w500,
                  color: Appcolors.hint,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
