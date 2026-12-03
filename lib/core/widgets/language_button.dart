import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';
import 'package:masterscaf/features/profile/widgets/translation_bottom_sheet.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Small button that shows the current language (flag + AR / EN)
/// and opens the language sheet.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    // Reading context.locale makes the button rebuild when the language changes.
    final isAr = context.locale.languageCode == 'ar';

    return Semantics(
      button: true,
      label: context.tr(LocaleKeys.language_title),
      child: GestureDetector(
        onTap: () => LanguageSheet.show(context),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            color: Appcolors.white,
          ),
          child: Padding(
            padding: EdgeInsets.all(4.w),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  isAr ? 'assets/svg/arIcon.svg' : 'assets/svg/enIcon.svg',
                  width: 20.w,
                  height: 14.h,
                ),
                SizedBox(width: 4.w),
                Text(
                  isAr ? 'ع' : 'EN',
                  style: const TextStyle().appFont.copyWith(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                    color: Appcolors.black,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
