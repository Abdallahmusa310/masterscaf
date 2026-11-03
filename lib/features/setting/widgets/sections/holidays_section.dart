import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/confirm_dialog.dart';
import 'package:masterscaf/features/setting/data/app_settings.dart';
import 'package:masterscaf/features/setting/data/settings_repository.dart';
import 'package:masterscaf/features/setting/widgets/sections/holiday_sheet.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Official holidays: upcoming / past filter, add and delete.
/// [onChanged] asks the screen to reload the list after a change.
class HolidaysSection extends StatefulWidget {
  const HolidaysSection({
    super.key,
    required this.repo,
    required this.holidays,
    required this.onChanged,
  });

  final SettingsRepository repo;
  final List<Holiday> holidays;
  final Future<void> Function() onChanged;

  @override
  State<HolidaysSection> createState() => _HolidaysSectionState();
}

class _HolidaysSectionState extends State<HolidaysSection> {
  bool _showUpcoming = true;

  List<Holiday> _visible() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final shown = widget.holidays
        .where(
          (h) =>
              _showUpcoming ? !h.date.isBefore(today) : h.date.isBefore(today),
        )
        .toList();
    if (!_showUpcoming) shown.sort((a, b) => b.date.compareTo(a.date));
    return shown;
  }

  Future<void> _add() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => HolidaySheet(repo: widget.repo),
    );
    if (added == true) await widget.onChanged();
  }

  Future<void> _delete(Holiday h) async {
    final ok = await showConfirmDialog(
      context,
      title: context.tr(LocaleKeys.settings_delete_title),
      message: context.tr(
        LocaleKeys.settings_delete_message,
        namedArgs: {
          'name': h.name,
          'date': westernDigits(DateFormat('d MMM yyyy').format(h.date)),
        },
      ),
      confirmText: context.tr(LocaleKeys.settings_delete),
      destructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await widget.repo.deleteHoliday(h.id);
      await widget.onChanged();
    } catch (e) {
      debugPrint('DELETE HOLIDAY ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mapError(e))));
    }
  }

  Widget _chip(String label, bool upcoming) => ChoiceChip(
    label: Text(label, style: AppText.badge),
    selected: _showUpcoming == upcoming,
    showCheckmark: false,
    backgroundColor: Appcolors.white,
    selectedColor: Appcolors.orange.withValues(alpha: 0.25),
    side: const BorderSide(color: Appcolors.border),
    onSelected: (_) => setState(() => _showUpcoming = upcoming),
  );

  @override
  Widget build(BuildContext context) {
    final shown = _visible();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr(LocaleKeys.settings_holidays),
                style: AppText.title,
              ),
            ),
            TextButton.icon(
              onPressed: _add,
              icon: Icon(Icons.add, size: 18.sp, color: Appcolors.orange),
              label: Text(
                context.tr(LocaleKeys.settings_add),
                style: AppText.link,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8.w,
          children: [
            _chip(context.tr(LocaleKeys.settings_upcoming), true),
            _chip(context.tr(LocaleKeys.settings_past), false),
          ],
        ),
        SizedBox(height: 8.h),
        if (shown.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: Center(
              child: Text(
                _showUpcoming
                    ? context.tr(LocaleKeys.settings_no_upcoming)
                    : context.tr(LocaleKeys.settings_no_past),
                style: AppText.secondary,
              ),
            ),
          )
        else
          for (final h in shown) ...[
            _HolidayTile(holiday: h, onDelete: () => _delete(h)),
            SizedBox(height: 8.h),
          ],
      ],
    );
  }
}

class _HolidayTile extends StatelessWidget {
  const _HolidayTile({required this.holiday, required this.onDelete});

  final Holiday holiday;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Appcolors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(holiday.name, style: AppText.bodyBold),
                Text(
                  westernDigits(
                    DateFormat('EEE, d MMM yyyy').format(holiday.date),
                  ),
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: context.tr(LocaleKeys.settings_delete),
            icon: const Icon(Icons.delete_outline, color: Appcolors.error),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
