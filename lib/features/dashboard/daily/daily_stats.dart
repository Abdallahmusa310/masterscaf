import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/dashboard/daily/daily_filters.dart';
import 'package:masterscaf/features/dashboard/data/daily_row.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Total / present / absent / late cards, and the on-leave count.
/// The counts use the same rules as the filter chips.
class DailyStats extends StatelessWidget {
  const DailyStats({super.key, required this.rows});

  final List<DailyRow> rows;

  int _count(DailyFilter f) => rows.where(f.matches).length;

  @override
  Widget build(BuildContext context) {
    final onLeave = _count(DailyFilter.onLeave);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _StatCard(
              label: context.tr(LocaleKeys.daily_total),
              value: rows.length,
              color: Appcolors.black,
            ),
            SizedBox(width: 10.w),
            _StatCard(
              label: context.tr(LocaleKeys.daily_present),
              value: _count(DailyFilter.present),
              color: Appcolors.successFg,
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            _StatCard(
              label: context.tr(LocaleKeys.daily_absent),
              value: _count(DailyFilter.absent),
              color: Appcolors.errorFg,
            ),
            SizedBox(width: 10.w),
            _StatCard(
              label: context.tr(LocaleKeys.daily_late),
              value: _count(DailyFilter.late),
              color: Appcolors.warningFg,
            ),
          ],
        ),
        if (onLeave > 0) ...[
          SizedBox(height: 8.h),
          Text(
            context.tr(
              LocaleKeys.daily_on_leave_count,
              namedArgs: {'count': '$onLeave'},
            ),
            style: AppText.caption,
          ),
        ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: Appcolors.white,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.caption),
            Text('$value', style: AppText.h1.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}
