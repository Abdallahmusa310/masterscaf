import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/setting/widgets/sections/settings_card.dart';
import 'package:masterscaf/features/setting/widgets/sections/settings_fields.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Work start, grace period, "late after" preview and deduction time.
class WorkHoursCard extends StatelessWidget {
  const WorkHoursCard({
    super.key,
    required this.workStart,
    required this.deductionAfter,
    required this.grace,
    required this.lateAfter,
    required this.onPickStart,
    required this.onPickDeduction,
    required this.onGraceChanged,
  });

  final TimeOfDay workStart;
  final TimeOfDay deductionAfter;
  final TextEditingController grace;
  final TimeOfDay lateAfter;
  final VoidCallback onPickStart;
  final VoidCallback onPickDeduction;
  final VoidCallback onGraceChanged;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      title: context.tr(LocaleKeys.settings_work_hours),
      children: [
        SettingsTimeRow(
          label: context.tr(LocaleKeys.settings_work_starts),
          value: workStart,
          onTap: onPickStart,
        ),
        SizedBox(height: 12.h),
        SettingsNumberField(
          label: context.tr(LocaleKeys.settings_grace),
          controller: grace,
          onChanged: onGraceChanged,
        ),
        SizedBox(height: 8.h),
        Text(
          context.tr(
            LocaleKeys.settings_late_after,
            namedArgs: {'time': settingsTime(context, lateAfter)},
          ),
          style: AppText.caption,
        ),
        SizedBox(height: 12.h),
        SettingsTimeRow(
          label: context.tr(LocaleKeys.settings_deduction_after),
          value: deductionAfter,
          onTap: onPickDeduction,
        ),
        SizedBox(height: 4.h),
        Text(
          context.tr(LocaleKeys.settings_deduction_note),
          style: AppText.caption,
        ),
      ],
    );
  }
}
