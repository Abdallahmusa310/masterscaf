// lib/features/holiday/widgets/next_holiday_card.dart
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/holiday/data/holiday_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// The next official holiday (added by HR). Shows "Today" / "Tomorrow" when it is that close.
/// Hidden while loading, when there is no upcoming holiday, or if loading fails
/// (it is informational, so it never blocks the screen).
class NextHolidayCard extends StatefulWidget {
  const NextHolidayCard({super.key});

  @override
  State<NextHolidayCard> createState() => _NextHolidayCardState();
}

class _NextHolidayCardState extends State<NextHolidayCard> {
  final _repo = HolidayRepository();
  Holiday? _holiday;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final h = await _repo.fetchNext();
      if (!mounted) return;
      setState(() => _holiday = h);
    } catch (e) {
      debugPrint('NEXT HOLIDAY ERROR: ${e.runtimeType} -> $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = _holiday;
    if (h == null) return const SizedBox.shrink();

    final Widget trailing = switch (h.daysAway) {
      0 => StatusBadge(
        info: StatusInfo(
          context.tr(LocaleKeys.holiday_card_today),
          Appcolors.warningBg,
          Appcolors.warningFg,
        ),
      ),
      1 => StatusBadge(
        info: StatusInfo(
          context.tr(LocaleKeys.holiday_card_tomorrow),
          Appcolors.warningBg,
          Appcolors.warningFg,
        ),
      ),
      _ => Text(
        westernDigits(DateFormat('EEE, d MMM').format(h.date)),
        style: AppText.bodyBold,
      ),
    };

    return Padding(
      padding: EdgeInsets.only(top: 12.h),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Appcolors.white,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_outlined, color: Appcolors.orange),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(LocaleKeys.holiday_card_next),
                    style: AppText.caption,
                  ),
                  Text(h.name, style: AppText.bodyBold),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            trailing,
          ],
        ),
      ),
    );
  }
}
