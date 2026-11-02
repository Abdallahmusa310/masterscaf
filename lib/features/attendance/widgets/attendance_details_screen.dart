import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/Sharedboutton.dart';
import 'package:masterscaf/core/widgets/SharedTextFeild.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/data/attendance_repository.dart';
import 'package:masterscaf/features/attendance/data/map_launcher.dart';
import 'package:masterscaf/features/attendance/widgets/attendance_location_info.dart';

/// One attendance record. [canEdit] (HR only) shows the "Edit attendance" action.
class AttendanceDetailsScreen extends StatefulWidget {
  const AttendanceDetailsScreen({
    super.key,
    required this.id,
    this.canEdit = false,
  });

  final String id;
  final bool canEdit;

  @override
  State<AttendanceDetailsScreen> createState() =>
      _AttendanceDetailsScreenState();
}

class _AttendanceDetailsScreenState extends State<AttendanceDetailsScreen> {
  final _repo = AttendanceRepository();

  AttendanceRecord? _record;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await _repo.fetchById(widget.id);
      if (!mounted) return;
      setState(() => _record = r);
    } catch (e) {
      debugPrint('DETAILS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openMap(double lat, double lng) async {
    var opened = false;
    try {
      opened = await openInMaps(lat, lng);
    } catch (e) {
      debugPrint('MAP ERROR: ${e.runtimeType} -> $e');
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(LocaleKeys.attendance_details_map_error.tr())),
      );
    }
  }

  Future<void> _edit() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => _EditAttendanceSheet(record: _record!, repo: _repo),
    );
    if (saved == true) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(LocaleKeys.attendance_details_updated.tr())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: CustomScrollView(
        slivers: [
          const SharedSliverAppBar(showBack: true),
          SliverToBoxAdapter(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _record == null) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 64.h),
        child: const Center(
          child: CircularProgressIndicator(color: Appcolors.orange),
        ),
      );
    }

    if (_error != null && _record == null) {
      return Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ErrorBanner(message: _error!),
            TextButton(
              onPressed: _load,
              child: Text(LocaleKeys.common_retry.tr(), style: AppText.link),
            ),
          ],
        ),
      );
    }

    final r = _record!;

    return Padding(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (r.employeeName != null) ...[
            Text(r.employeeName!, style: AppText.title),
            Text(
              r.employeeCode ?? LocaleKeys.attendance_details_no_id.tr(),
              style: AppText.caption,
            ),
            SizedBox(height: 8.h),
          ],
          Text(
            westernDigits(
              DateFormat(
                'EEEE, d MMM yyyy',
                context.locale.toString(),
              ).format(DateTime.parse(r.workDate)),
            ),
            style: AppText.h2,
          ),
          SizedBox(height: 8.h),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusBadge(info: statusInfo(r)),
          ),
          SizedBox(height: 16.h),
          _card([
            _row(
              LocaleKeys.attendance_details_check_in.tr(),
              formatTime(r.checkIn),
            ),
            _row(
              LocaleKeys.attendance_details_check_out.tr(),
              r.checkOut == null ? '—' : formatTime(r.checkOut!),
            ),
            _row(
              LocaleKeys.attendance_details_total_hours.tr(),
              r.worked == null ? '—' : formatDuration(r.worked!),
            ),
          ]),
          SizedBox(height: 12.h),
          // How far the check-in / check-out was from the place the employee is compared with
          // (company location or the work location assigned by HR). The coordinates stay behind
          // the "View on map" link.
          _card([
            AttendanceLocationInfo(
              title: LocaleKeys.attendance_details_check_in_location.tr(),
              distanceM: r.checkInDistanceM,
              inRange: r.checkInInRange,
              place: r.checkInPlace,
              onViewMap: r.checkInLat != null && r.checkInLng != null
                  ? () => _openMap(r.checkInLat!, r.checkInLng!)
                  : null,
            ),
            if (r.checkOut != null) ...[
              SizedBox(height: 12.h),
              AttendanceLocationInfo(
                title: LocaleKeys.attendance_details_check_out_location.tr(),
                distanceM: r.checkOutDistanceM,
                inRange: r.checkOutInRange,
                place: r.checkOutPlace,
                onViewMap: r.checkOutLat != null && r.checkOutLng != null
                    ? () => _openMap(r.checkOutLat!, r.checkOutLng!)
                    : null,
              ),
            ],
          ]),
          SizedBox(height: 12.h),
          _card([
            _row(LocaleKeys.attendance_details_source.tr(), r.source),
            if (r.wasEdited)
              _row(
                LocaleKeys.attendance_details_edited.tr(),
                LocaleKeys.attendance_details_by_hr.tr(),
              ),
          ]),
          if (widget.canEdit) ...[
            SizedBox(height: 16.h),
            Sharedboutton(
              text: LocaleKeys.attendance_edit_title.tr(),
              color: Appcolors.white,
              bordercolor: Appcolors.border,
              colortext: Appcolors.black,
              width: double.infinity,
              height: 48.h,
              fontsize: 15.sp,
              onTap: _edit,
            ),
          ],
          SizedBox(height: 24.h),
        ],
      ),
    );
  }

  Widget _card(List<Widget> rows) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: Appcolors.white,
      borderRadius: BorderRadius.circular(14.r),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    ),
  );

  Widget _row(String label, String value) => Padding(
    padding: EdgeInsets.symmetric(vertical: 6.h),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppText.secondary),
        SizedBox(width: 12.w),
        Flexible(
          child: Text(value, textAlign: TextAlign.end, style: AppText.bodyBold),
        ),
      ],
    ),
  );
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

    if (t == null) return;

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
    return Expanded(
      child: Sharedboutton(
        text:
            '$label  ${value == null ? '—' : westernDigits(value.format(context))}',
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
                if (!v) {
                  _out ??= const TimeOfDay(hour: 17, minute: 0);
                }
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
