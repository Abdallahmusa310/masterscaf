import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// "Choose a rating" and the 1..10 chips.
class RatingPicker extends StatelessWidget {
  const RatingPicker({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final int? selected;
  final bool enabled;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.tr(LocaleKeys.rating_choose), style: AppText.secondary),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: [
            for (var i = 1; i <= 10; i++)
              _RatingChip(
                value: i,
                selected: selected == i,
                enabled: enabled,
                onTap: () => onSelected(i),
              ),
          ],
        ),
      ],
    );
  }
}

class _RatingChip extends StatelessWidget {
  const _RatingChip({
    required this.value,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12.r);
    return Semantics(
      button: true,
      selected: selected,
      label: context.tr(
        LocaleKeys.rating_chip_label,
        namedArgs: {'value': '$value'},
      ),
      child: Material(
        color: selected ? Appcolors.orange : Appcolors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? Appcolors.orange : Appcolors.border,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 44.w,
            height: 44.w,
            child: Center(
              child: Text(
                '$value',
                style: AppText.bodyBold.copyWith(
                  color: selected ? Appcolors.white : Appcolors.black,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
