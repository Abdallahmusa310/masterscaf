import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Ready-made periods (this month, last month, last 30 days) and the
/// From / To date tiles. The range always stays valid: moving one end past
/// the other drags the other end along. [onChanged] gets the new range.
class ReportPeriodPicker extends StatelessWidget {
  const ReportPeriodPicker({
    super.key,
    required this.from,
    required this.to,
    required this.onChanged,
  });

  final DateTime from;
  final DateTime to;
  final void Function(DateTime from, DateTime to) onChanged;

  String _shown(BuildContext context, DateTime d) => westernDigits(
    DateFormat('d MMM yyyy', context.locale.toString()).format(d),
  );

  Future<void> _pick(BuildContext context, {required bool isFrom}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? from : to,
      firstDate: DateTime(2024),
      lastDate: _dateOnly(DateTime.now()),
      helpText: context.tr(
        isFrom
            ? LocaleKeys.reports_select_start_date
            : LocaleKeys.reports_select_end_date,
      ),
      cancelText: context.tr(LocaleKeys.common_cancel),
      confirmText: context.tr(LocaleKeys.common_confirm),
    );
    if (picked == null) return;

    if (isFrom) {
      onChanged(picked, to.isBefore(picked) ? picked : to);
    } else {
      onChanged(from.isAfter(picked) ? picked : from, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = _dateOnly(DateTime.now());
    final presets = <(String, DateTime, DateTime)>[
      (
        context.tr(LocaleKeys.reports_this_month),
        DateTime(now.year, now.month, 1),
        now,
      ),
      (
        context.tr(LocaleKeys.reports_last_month),
        DateTime(now.year, now.month - 1, 1),
        DateTime(now.year, now.month, 0),
      ),
      (
        context.tr(LocaleKeys.reports_last_30_days),
        DateTime(now.year, now.month, now.day - 29),
        now,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8.w,
          children: [
            for (final (label, f, t) in presets)
              ActionChip(
                label: Text(label, style: AppText.bodyBold),
                backgroundColor: Appcolors.white,
                side: const BorderSide(color: Appcolors.border),
                onPressed: () => onChanged(f, t),
              ),
          ],
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _DateTile(
                label: context.tr(LocaleKeys.reports_from),
                value: _shown(context, from),
                onTap: () => _pick(context, isFrom: true),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _DateTile(
                label: context.tr(LocaleKeys.reports_to),
                value: _shown(context, to),
                onTap: () => _pick(context, isFrom: false),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14.r);

    return Material(
      color: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: Appcolors.border),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.caption),
              SizedBox(height: 2.h),
              Row(
                children: [
                  Expanded(child: Text(value, style: AppText.bodyBold)),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18.sp,
                    color: Appcolors.hint,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
