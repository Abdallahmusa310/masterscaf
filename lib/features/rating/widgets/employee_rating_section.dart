// lib/features/rating/widgets/employee_rating_section.dart
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/features/rating/data/rating_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Inside the employee details page.
/// The department manager can rate (1..10), renew and remove. HR and others only read.
/// The decision comes from the database (can_rate_employee), not from the role in the app.
class EmployeeRatingSection extends StatefulWidget {
  const EmployeeRatingSection({super.key, required this.employeeId});

  final String employeeId;

  @override
  State<EmployeeRatingSection> createState() => _EmployeeRatingSectionState();
}

class _EmployeeRatingSectionState extends State<EmployeeRatingSection> {
  final _repo = RatingRepository();

  EmployeeRating? _current;
  bool _canRate = false;
  int? _selected;

  bool _loading = true;
  bool _saving = false;
  bool _removing = false;
  String? _error;
  String? _actionError;

  bool get _busy => _saving || _removing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait<Object?>([
        _repo.fetchOf(widget.employeeId),
        _repo.canRate(widget.employeeId),
      ]);
      if (!mounted) return;
      setState(() {
        _current = results[0] as EmployeeRating?;
        _canRate = results[1] as bool;
        _selected = _current?.rating;
      });
    } catch (e) {
      debugPrint('RATING LOAD ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final value = _selected;
    if (value == null || _busy) return;
    setState(() {
      _saving = true;
      _actionError = null;
    });
    try {
      await _repo.rate(widget.employeeId, value);
      await _load(quiet: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr(LocaleKeys.rating_saved))),
      );
    } catch (e) {
      debugPrint('RATING SAVE ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _actionError = mapError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          ctx.tr(LocaleKeys.rating_remove_title),
          style: AppText.title,
        ),
        content: Text(
          ctx.tr(LocaleKeys.rating_remove_message),
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr(LocaleKeys.common_cancel), style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              ctx.tr(LocaleKeys.rating_remove_confirm),
              style: AppText.link.copyWith(color: Appcolors.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _removing = true;
      _actionError = null;
    });
    try {
      await _repo.delete(widget.employeeId);
      await _load(quiet: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr(LocaleKeys.rating_removed))),
      );
    } catch (e) {
      debugPrint('RATING REMOVE ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _actionError = mapError(e));
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: const Center(
          child: CircularProgressIndicator(color: Appcolors.orange),
        ),
      );
    }
    if (_error != null) {
      return Column(
        children: [
          ErrorBanner(message: _error!),
          TextButton(
            onPressed: _load,
            child: Text(
              context.tr(LocaleKeys.common_retry),
              style: AppText.link,
            ),
          ),
        ],
      );
    }

    final current = _current;
    final canSave = _selected != null && _selected != current?.rating && !_busy;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Appcolors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr(LocaleKeys.rating_current),
                style: AppText.secondary,
              ),
              Text(
                current == null
                    ? context.tr(LocaleKeys.rating_none)
                    : '${current.rating} / 10',
                style: AppText.bodyBold,
              ),
            ],
          ),
          if (current != null) ...[
            SizedBox(height: 2.h),
            Align(
              // End of the line in both directions (right in English, left in Arabic).
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                context.tr(
                  LocaleKeys.rating_updated,
                  namedArgs: {
                    'date': westernDigits(
                      DateFormat('d MMM yyyy').format(current.updatedAt),
                    ),
                  },
                ),
                style: AppText.caption,
              ),
            ),
          ],
          if (_canRate) ...[
            SizedBox(height: 16.h),
            Text(
              context.tr(LocaleKeys.rating_choose),
              style: AppText.secondary,
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                for (var i = 1; i <= 10; i++)
                  _RatingChip(
                    value: i,
                    selected: _selected == i,
                    enabled: !_busy,
                    onTap: () => setState(() => _selected = i),
                  ),
              ],
            ),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: context.tr(LocaleKeys.rating_save),
              color: canSave ? Appcolors.orange : Appcolors.border,
              colortext: canSave ? Appcolors.white : Appcolors.hint,
              width: double.infinity,
              height: 48.h,
              fontsize: 15.sp,
              isLoading: _saving,
              onTap: canSave ? _save : null,
            ),
            if (current != null) ...[
              SizedBox(height: 10.h),
              Sharedboutton(
                text: context.tr(LocaleKeys.rating_remove),
                color: Appcolors.white,
                bordercolor: Appcolors.error,
                colortext: Appcolors.error,
                width: double.infinity,
                height: 48.h,
                fontsize: 15.sp,
                isLoading: _removing,
                loaderColor: Appcolors.error,
                onTap: _busy ? null : _remove,
              ),
            ],
            if (_actionError != null) ...[
              SizedBox(height: 12.h),
              ErrorBanner(message: _actionError!),
            ],
          ],
        ],
      ),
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
