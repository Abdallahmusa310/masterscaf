import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';

/// Labeled numeric field. [decimal] allows . , and - (coordinates);
/// otherwise only digits (radius). Arabic digits are accepted in both.
class LocationNumberField extends StatelessWidget {
  const LocationNumberField({
    super.key,
    required this.label,
    required this.controller,
    this.decimal = true,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final bool decimal;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption),
        SizedBox(height: 4.h),
        SharedTextFeild(
          controller: controller,
          hintText: label,
          textcolor: Appcolors.black,
          keyboardType: TextInputType.numberWithOptions(
            decimal: decimal,
            signed: decimal,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
              RegExp(
                decimal ? r'[0-9\u0660-\u0669.,\-]' : r'[0-9\u0660-\u0669]',
              ),
            ),
          ],
          onChanged: (_) => onChanged?.call(),
        ),
      ],
    );
  }
}
