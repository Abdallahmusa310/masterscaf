import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';

/// Time in the app language, but with 0-9 digits like the rest of the app.
String settingsTime(BuildContext context, TimeOfDay t) =>
    westernDigits(t.format(context));

/// Latitude / longitude typed by HR. Accepts a comma as the decimal point
/// and Arabic digits.
double? parseCoord(String text) {
  final t = westernDigits(text.trim()).replaceAll(',', '.');
  return t.isEmpty ? null : double.tryParse(t);
}

class _Labeled extends StatelessWidget {
  const _Labeled(this.label, this.child);

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption),
        SizedBox(height: 4.h),
        child,
      ],
    );
  }
}

/// Whole-number field (minutes, days, meters).
class SettingsNumberField extends StatelessWidget {
  const SettingsNumberField({
    super.key,
    required this.label,
    required this.controller,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return _Labeled(
      label,
      SharedTextFeild(
        controller: controller,
        hintText: label,
        textcolor: Appcolors.black,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => onChanged?.call(),
      ),
    );
  }
}

/// Latitude / longitude field (decimal, signed, Arabic digits allowed).
class SettingsCoordField extends StatelessWidget {
  const SettingsCoordField({
    super.key,
    required this.label,
    required this.controller,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return _Labeled(
      label,
      SharedTextFeild(
        controller: controller,
        hintText: label,
        textcolor: Appcolors.black,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9\u0660-\u0669.,\-]')),
        ],
        onChanged: (_) => onChanged?.call(),
      ),
    );
  }
}

/// A label with a button that shows the time and opens the picker.
class SettingsTimeRow extends StatelessWidget {
  const SettingsTimeRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final TimeOfDay value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Labeled(
      label,
      Sharedboutton(
        text: settingsTime(context, value),
        color: Appcolors.white,
        bordercolor: Appcolors.border,
        colortext: Appcolors.black,
        width: double.infinity,
        height: 48.h,
        fontsize: 14.sp,
        onTap: onTap,
      ),
    );
  }
}
