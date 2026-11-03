import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/setting/widgets/sections/settings_card.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Weekend day chips. [days] holds ISO weekdays (1 = Monday ... 7 = Sunday).
class WeekendCard extends StatelessWidget {
  const WeekendCard({super.key, required this.days, required this.onToggle});

  final Set<int> days;
  final void Function(int day, bool on) onToggle;

  static const _dayKeys = [
    LocaleKeys.settings_day_1,
    LocaleKeys.settings_day_2,
    LocaleKeys.settings_day_3,
    LocaleKeys.settings_day_4,
    LocaleKeys.settings_day_5,
    LocaleKeys.settings_day_6,
    LocaleKeys.settings_day_7,
  ];

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: context.tr(LocaleKeys.settings_weekend_days),
      children: [
        Wrap(
          spacing: 8.w,
          children: [
            for (var i = 0; i < 7; i++)
              FilterChip(
                label: Text(context.tr(_dayKeys[i]), style: AppText.badge),
                selected: days.contains(i + 1),
                showCheckmark: false,
                backgroundColor: Appcolors.white,
                selectedColor: Appcolors.orange.withValues(alpha: 0.25),
                side: const BorderSide(color: Appcolors.border),
                onSelected: (on) => onToggle(i + 1, on),
              ),
          ],
        ),
        SizedBox(height: 4.h),
        Text(
          context.tr(LocaleKeys.settings_weekend_note),
          style: AppText.caption,
        ),
      ],
    );
  }
}
