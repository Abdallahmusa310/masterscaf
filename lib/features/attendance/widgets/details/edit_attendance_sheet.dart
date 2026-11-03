import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/data/attendance_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// HR edit sheet (check-in, check-out, reason). Returns true if it was saved.
Future<bool> showEditAttendanceSheet(
  BuildContext context, {
  required AttendanceRecord record,
  required AttendanceRepository repo,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Appcolors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (_) => _EditAttendanceSheet(record: record, repo: repo),
  );
  return saved == true;
}

class _EditAttendanceSheet extends StatefulWidget {
  const _EditAttendanceSheet({required this.record, required this.repo});

  final AttendanceRecord record;
  final AttendanceRepository repo;

  @override
  State<_EditAttendanceSheet> createState() => _EditAttendanceSheetState();
}

class _EditAttendanceSheetState extends State<_EditAttendanceSheet> {
  late TimeOfDay _in = TimeOfDay.fromDateTime(widget.record.checkIn);
  late TimeOfDay? _out = widget.record.checkOut == null
      ? null
      : TimeOfDay.fromDateTime(widget.record.checkOut!);
  late bool _noCheckOut = widget.record.checkOut == null;

  final _reason = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  /// The edited time always stays on the record's own day.
  DateTime _at(TimeOfDay t) {
    final d = DateTime.parse(widget.record.workDate);
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Future<void> _pick({required bool checkIn}) async {
    final initial = checkIn ? _in : (_out ?? _in);
    final t = await showTimePicker(context: context, initialTime: initial);
    if (t == null || !mounted) return;
    setState(() {
      if (checkIn) {
        _in = t;
      } else {
        _out = t;
      }
    });
  }

  Future<void> _save() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();

    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() {
        _error = LocaleKeys.attendance_edit_reason_required_error.tr();
      });
      return;
    }

    final checkIn = _at(_in);
    final checkOut = (_noCheckOut || _out == null) ? null : _at(_out!);
    if (checkOut != null && !checkOut.isAfter(checkIn)) {
      setState(() {
        _error = LocaleKeys.attendance_edit_check_out_error.tr();
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repo.hrEdit(
        id: widget.record.id,
        checkIn: checkIn,
        checkOut: checkOut,
        reason: reason,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('HR EDIT ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _timeButton(String label, TimeOfDay? value, VoidCallback? onTap) {
    final time = value == null ? '—' : westernDigits(value.format(context));
    return Expanded(
      child: Sharedboutton(
        text: '$label  $time',
        color: Appcolors.white,
        bordercolor: Appcolors.border,
        colortext: Appcolors.black,
        height: 48.h,
        fontsize: 14.sp,
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(LocaleKeys.attendance_edit_title.tr(), style: AppText.title),
            SizedBox(height: 4.h),
            Text(
              LocaleKeys.attendance_edit_audit_message.tr(),
              style: AppText.caption,
            ),
            SizedBox(height: 16.h),
            Row(
              children: [
                _timeButton(
                  LocaleKeys.attendance_edit_in.tr(),
                  _in,
                  () => _pick(checkIn: true),
                ),
                SizedBox(width: 10.w),
                _timeButton(
                  LocaleKeys.attendance_edit_out.tr(),
                  _noCheckOut ? null : (_out ?? _in),
                  _noCheckOut ? null : () => _pick(checkIn: false),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: Appcolors.orange,
              title: Text(
                LocaleKeys.attendance_edit_no_check_out.tr(),
                style: AppText.body,
              ),
              value: _noCheckOut,
              onChanged: (v) => setState(() {
                _noCheckOut = v;
                if (!v) _out ??= const TimeOfDay(hour: 17, minute: 0);
              }),
            ),
            SharedTextFeild(
              controller: _reason,
              hintText: LocaleKeys.attendance_edit_reason_hint.tr(),
              textcolor: Appcolors.black,
              minLines: 2,
              maxLines: 3,
            ),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: LocaleKeys.attendance_edit_save.tr(),
              color: Appcolors.orange,
              width: double.infinity,
              height: 52.h,
              fontsize: 16.sp,
              isLoading: _loading,
              onTap: _save,
            ),
            if (_error != null) ...[
              SizedBox(height: 12.h),
              ErrorBanner(message: _error!),
            ],
          ],
        ),
      ),
    );
  }
}
