import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Save (grey until the choice differs from the saved rating) and Remove
/// (only when a rating exists).
class RatingActions extends StatelessWidget {
  const RatingActions({
    super.key,
    required this.canSave,
    required this.hasCurrent,
    required this.saving,
    required this.removing,
    required this.busy,
    required this.onSave,
    required this.onRemove,
  });

  final bool canSave;
  final bool hasCurrent;
  final bool saving;
  final bool removing;
  final bool busy;
  final VoidCallback onSave;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Sharedboutton(
          text: context.tr(LocaleKeys.rating_save),
          color: canSave ? Appcolors.orange : Appcolors.border,
          colortext: canSave ? Appcolors.white : Appcolors.hint,
          width: double.infinity,
          height: 48.h,
          fontsize: 15.sp,
          isLoading: saving,
          onTap: canSave ? onSave : null,
        ),
        if (hasCurrent) ...[
          SizedBox(height: 10.h),
          Sharedboutton(
            text: context.tr(LocaleKeys.rating_remove),
            color: Appcolors.white,
            bordercolor: Appcolors.error,
            colortext: Appcolors.error,
            width: double.infinity,
            height: 48.h,
            fontsize: 15.sp,
            isLoading: removing,
            loaderColor: Appcolors.error,
            onTap: busy ? null : onRemove,
          ),
        ],
      ],
    );
  }
}
