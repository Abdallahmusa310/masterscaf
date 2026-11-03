import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/features/leave/data/leave_models.dart';
import 'package:masterscaf/features/leave/data/leave_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

class NewLeaveRequestScreen extends StatefulWidget {
  const NewLeaveRequestScreen({super.key});

  @override
  State<NewLeaveRequestScreen> createState() => _NewLeaveRequestScreenState();
}

class _NewLeaveRequestScreenState extends State<NewLeaveRequestScreen> {
  final _repo = LeaveRepository();
  final _comment = TextEditingController();

  DateTime? _start;
  DateTime? _end;

  int? _days;
  bool _daysLoading = false;
  String? _daysError;

  LeaveBalance? _balance;

  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _loadBalance() async {
    try {
      final b = await _repo.fetchBalance();
      if (mounted) setState(() => _balance = b);
    } catch (_) {
      // The balance preview is optional: the server checks it anyway.
    }
  }

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start ?? _today,
      firstDate: _today.subtract(const Duration(days: 60)),
      lastDate: _today.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _start = picked;
      if (_end == null || _end!.isBefore(picked)) _end = picked;
    });
    _recount();
  }

  Future<void> _pickEnd() async {
    final first = _start ?? _today.subtract(const Duration(days: 60));
    final picked = await showDatePicker(
      context: context,
      initialDate: (_end != null && !_end!.isBefore(first)) ? _end! : first,
      firstDate: first,
      lastDate: _today.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() => _end = picked);
    _recount();
  }

  /// The server counts the working days (it knows the weekend days and holidays).
  Future<void> _recount() async {
    final start = _start;
    final end = _end;
    if (start == null || end == null) return;
    setState(() {
      _daysLoading = true;
      _daysError = null;
    });
    try {
      final d = await _repo.previewDays(start, end);
      if (!mounted || _start != start || _end != end) {
        return; // dates changed meanwhile
      }
      setState(() => _days = d);
    } catch (e) {
      debugPrint('PREVIEW DAYS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() {
        _days = null;
        _daysError = mapError(e);
      });
    } finally {
      if (mounted) setState(() => _daysLoading = false);
    }
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();

    if (_start == null || _end == null) {
      setState(
        () => _error = context.tr(LocaleKeys.leave_new_select_dates_error),
      );
      return;
    }
    if (_comment.text.trim().isEmpty) {
      setState(
        () => _error = context.tr(LocaleKeys.leave_new_comment_required),
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _repo.submit(
        start: _start!,
        end: _end!,
        comment: _comment.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr(LocaleKeys.leave_new_sent))),
      );
      context.pop(true);
    } catch (e) {
      debugPrint('SUBMIT LEAVE ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _dateButton(String label, DateTime? value, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption),
        SizedBox(height: 4.h),
        Sharedboutton(
          text: value == null
              ? context.tr(LocaleKeys.leave_new_select_date)
              : westernDigits(DateFormat('EEE, d MMM yyyy').format(value)),
          color: Appcolors.white,
          bordercolor: Appcolors.border,
          colortext: value == null ? Appcolors.hint : Appcolors.black,
          width: double.infinity,
          height: 48.h,
          fontsize: 14.sp,
          onTap: onTap,
        ),
      ],
    );
  }

  Widget _summary() {
    if (_start == null || _end == null) return const SizedBox.shrink();
    if (_daysLoading) {
      return Text(
        context.tr(LocaleKeys.leave_new_counting),
        style: AppText.caption,
      );
    }
    if (_daysError != null) return ErrorBanner(message: _daysError!);

    final days = _days ?? 0;
    final remaining = _balance?.remaining;
    final after = remaining == null ? null : remaining - days;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Appcolors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            days == 0
                ? context.tr(LocaleKeys.leave_new_no_working_days)
                : LocaleKeys.leave_working_days.plural(days),
            style: AppText.bodyBold,
          ),
          Text(
            context.tr(LocaleKeys.leave_new_not_counted),
            style: AppText.caption,
          ),
          if (after != null && days > 0) ...[
            SizedBox(height: 6.h),
            Text(
              after < 0
                  ? context.tr(
                      LocaleKeys.leave_new_not_enough,
                      namedArgs: {'remaining': '$remaining'},
                    )
                  : context.tr(
                      LocaleKeys.leave_new_remaining_after,
                      namedArgs: {'after': '$after'},
                    ),
              style: AppText.secondary.copyWith(
                color: after < 0 ? Appcolors.errorFg : Appcolors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      showBack: true,
      children: [
        Text(context.tr(LocaleKeys.leave_new_title), style: AppText.h1),
        SizedBox(height: 16.h),
        _dateButton(context.tr(LocaleKeys.leave_new_from), _start, _pickStart),
        SizedBox(height: 12.h),
        _dateButton(context.tr(LocaleKeys.leave_new_to), _end, _pickEnd),
        SizedBox(height: 12.h),
        _summary(),
        SizedBox(height: 16.h),
        Text(context.tr(LocaleKeys.leave_comment), style: AppText.caption),
        SizedBox(height: 4.h),
        SharedTextFeild(
          controller: _comment,
          hintText: context.tr(LocaleKeys.leave_new_reason_hint),
          textcolor: Appcolors.black,
          minLines: 3,
          maxLines: 5,
        ),
        SizedBox(height: 20.h),
        Sharedboutton(
          text: context.tr(LocaleKeys.leave_new_submit),
          color: Appcolors.orange,
          width: double.infinity,
          height: 52.h,
          fontsize: 16.sp,
          isLoading: _loading,
          onTap: _submit,
        ),
        if (_error != null) ...[
          SizedBox(height: 12.h),
          ErrorBanner(message: _error!),
        ],
      ],
    );
  }
}
