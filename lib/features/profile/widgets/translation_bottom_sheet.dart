import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

// TODO: set the real paths of the flag icons in your assets
// (and make sure their folder is listed under `assets:` in pubspec.yaml).
const String _arFlag = 'assets/svg/arIcon.svg';
const String _enFlag = 'assets/svg/enIcon.svg';

/// Language picker (Arabic / English) shown as a bottom sheet.
/// The user selects a language and presses Confirm; only then the app language
/// changes. easy_localization saves the choice on the device.
class LanguageSheet extends StatefulWidget {
  const LanguageSheet({super.key});

  /// Opens the sheet and applies the confirmed language.
  static Future<void> show(BuildContext context) async {
    final locale = await showModalBottomSheet<Locale>(
      context: context,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => const LanguageSheet(),
    );
    if (locale != null && context.mounted) {
      await context.setLocale(locale);
    }
  }

  @override
  State<LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<LanguageSheet> {
  String? _selected;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selected ??= context.locale.languageCode;
  }

  void _apply() => Navigator.pop(context, Locale(_selected!));

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr(LocaleKeys.language_choose), style: AppText.title),
            SizedBox(height: 12.h),
            // Language names are written in their own language on purpose.
            _item(code: 'ar', title: 'العربية', flag: _arFlag),
            SizedBox(height: 8.h),
            _item(code: 'en', title: 'English', flag: _enFlag),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: context.tr(LocaleKeys.common_confirm),
              color: Appcolors.orange,
              width: double.infinity,
              height: 52.h,
              fontsize: 16.sp,
              onTap: _apply,
            ),
          ],
        ),
      ),
    );
  }

  Widget _item({
    required String code,
    required String title,
    required String flag,
  }) {
    final selected = _selected == code;
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => setState(() => _selected = code),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected ? Appcolors.orange : Appcolors.border,
              width: 1.w,
            ),
          ),
          child: Row(
            children: [
              SvgPicture.asset(flag, width: 24.w, height: 24.w),
              SizedBox(width: 12.w),
              Expanded(child: Text(title, style: AppText.bodyBold)),
              if (selected)
                const Icon(Icons.check_circle, color: Appcolors.successFg),
            ],
          ),
        ),
      ),
    );
  }
}
