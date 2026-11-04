import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/app_choice_chip.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

enum AttendancePreset { today, week, month, custom }

enum AttendanceStatusFilter { all, present, late, missing }

/// Period chips + the selected range, the search box and the status chips.
class AttendanceFilters extends StatelessWidget {
  const AttendanceFilters({
    super.key,
    required this.preset,
    required this.from,
    required this.to,
    required this.status,
    required this.onPreset,
    required this.onQuery,
    required this.onStatus,
  });

  final AttendancePreset preset;
  final DateTime from;
  final DateTime to;
  final AttendanceStatusFilter status;
  final ValueChanged<AttendancePreset> onPreset;
  final ValueChanged<String> onQuery;
  final ValueChanged<AttendanceStatusFilter> onStatus;

  String _presetLabel(BuildContext c, AttendancePreset p) => switch (p) {
    AttendancePreset.today => c.tr(LocaleKeys.hr_attendance_today),
    AttendancePreset.week => c.tr(LocaleKeys.hr_attendance_seven_days),
    AttendancePreset.month => c.tr(LocaleKeys.hr_attendance_this_month),
    AttendancePreset.custom => c.tr(LocaleKeys.hr_attendance_custom),
  };

  String _statusLabel(BuildContext c, AttendanceStatusFilter s) => switch (s) {
    AttendanceStatusFilter.all => c.tr(LocaleKeys.hr_attendance_filter_all),
    AttendanceStatusFilter.present => c.tr(
      LocaleKeys.hr_attendance_filter_present,
    ),
    AttendanceStatusFilter.late => c.tr(LocaleKeys.hr_attendance_filter_late),
    AttendanceStatusFilter.missing => c.tr(
      LocaleKeys.hr_attendance_filter_missing,
    ),
  };

  String _rangeLabel(BuildContext context) {
    final locale = context.locale.toString();
    final text = from == to
        ? DateFormat('EEE, d MMM yyyy', locale).format(from)
        : '${DateFormat('d MMM', locale).format(from)} – '
              '${DateFormat('d MMM yyyy', locale).format(to)}';
    return westernDigits(text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8.w,
          children: [
            for (final p in AttendancePreset.values)
              AppChoiceChip(
                label: _presetLabel(context, p),
                selected: preset == p,
                onSelected: () => onPreset(p),
              ),
          ],
        ),
        SizedBox(height: 6.h),
        Text(_rangeLabel(context), style: AppText.secondary),
        SizedBox(height: 12.h),
        SharedTextFeild(
          hintText: context.tr(LocaleKeys.hr_attendance_search_hint),
          textcolor: Appcolors.black,
          prefix: const Icon(Icons.search, color: Appcolors.hint),
          onChanged: onQuery,
        ),
        SizedBox(height: 10.h),
        Wrap(
          spacing: 8.w,
          children: [
            for (final s in AttendanceStatusFilter.values)
              AppChoiceChip(
                label: _statusLabel(context, s),
                selected: status == s,
                onSelected: () => onStatus(s),
              ),
          ],
        ),
      ],
    );
  }
}
