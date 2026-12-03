import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/app_choice_chip.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/features/dashboard/data/daily_row.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// The day's status filter. [matches] is the one place that says which
/// employee belongs to which status (used by the list and the count cards).
enum DailyFilter {
  all,
  present,
  late,
  absent,
  onLeave;

  bool matches(DailyRow r) => switch (this) {
    DailyFilter.all => true,
    DailyFilter.present => r.isPresent,
    DailyFilter.late => r.dayStatus == 'late',
    DailyFilter.absent => r.dayStatus == 'absent',
    DailyFilter.onLeave => r.dayStatus == 'on_leave',
  };
}

/// Search box + status chips.
class DailyFilters extends StatelessWidget {
  const DailyFilters({
    super.key,
    required this.controller,
    required this.filter,
    required this.onQuery,
    required this.onFilter,
  });

  final TextEditingController controller;
  final DailyFilter filter;
  final ValueChanged<String> onQuery;
  final ValueChanged<DailyFilter> onFilter;

  String _label(BuildContext c, DailyFilter f) => switch (f) {
    DailyFilter.all => c.tr(LocaleKeys.daily_all),
    DailyFilter.present => c.tr(LocaleKeys.daily_present),
    DailyFilter.late => c.tr(LocaleKeys.daily_late),
    DailyFilter.absent => c.tr(LocaleKeys.daily_absent),
    DailyFilter.onLeave => c.tr(LocaleKeys.daily_on_leave),
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SharedTextFeild(
          controller: controller,
          hintText: context.tr(LocaleKeys.daily_search_hint),
          textcolor: Appcolors.black,
          prefix: const Icon(Icons.search, color: Appcolors.hint),
          onChanged: onQuery,
        ),
        SizedBox(height: 10.h),
        Wrap(
          spacing: 8.w,
          children: [
            for (final f in DailyFilter.values)
              AppChoiceChip(
                label: _label(context, f),
                selected: filter == f,
                onSelected: () => onFilter(f),
              ),
          ],
        ),
      ],
    );
  }
}
