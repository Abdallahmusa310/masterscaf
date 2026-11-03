import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/data/attendance_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Month switcher + attendance records of one employee.
/// [employeeId] null means "me". Put it inside a scrolling parent.
class MonthlyAttendanceList extends StatefulWidget {
  const MonthlyAttendanceList({
    super.key,
    required this.onOpen,
    this.employeeId,
  });

  final String? employeeId;
  final void Function(AttendanceRecord record) onOpen;

  @override
  State<MonthlyAttendanceList> createState() => _MonthlyAttendanceListState();
}

class _MonthlyAttendanceListState extends State<MonthlyAttendanceList> {
  final _repo = AttendanceRepository();

  late DateTime _month;
  List<AttendanceRecord> _records = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
    _load();
  }

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final id =
          widget.employeeId ?? Supabase.instance.client.auth.currentUser!.id;
      final list = await _repo.fetchMonthOf(id, _month);

      if (!mounted) return;
      setState(() => _records = list);
    } catch (e) {
      debugPrint('MONTH LIST ERROR: ${e.runtimeType} -> $e');

      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta, 1);
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => _changeMonth(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                DateFormat('MMMM yyyy', locale).format(_month),
                textAlign: TextAlign.center,
                style: AppText.title,
              ),
            ),
            IconButton(
              onPressed: _isCurrentMonth ? null : () => _changeMonth(1),
              icon: const Icon(Icons.chevron_right),
            ),
            IconButton(
              tooltip: LocaleKeys.attendance_monthly_refresh.tr(),
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        _content(),
      ],
    );
  }

  Widget _content() {
    if (_loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 32.h),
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
            child: Text(LocaleKeys.common_retry.tr(), style: AppText.link),
          ),
        ],
      );
    }

    if (_records.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 32.h),
        child: Center(
          child: Text(
            LocaleKeys.attendance_monthly_empty.tr(),
            style: AppText.secondary,
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final r in _records) ...[_item(r), SizedBox(height: 10.h)],
      ],
    );
  }

  Widget _item(AttendanceRecord r) {
    final date = DateTime.parse(r.workDate);
    final locale = context.locale.toString();

    final times = r.isCompleted
        ? '${formatTime(r.checkIn)} → ${formatTime(r.checkOut!)} · ${formatDuration(r.worked!)}'
        : '${formatTime(r.checkIn)} → —';

    final radius = BorderRadius.circular(14.r);

    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => widget.onOpen(r),
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('EEE, d MMM', locale).format(date),
                    style: AppText.bodyBold,
                  ),
                  StatusBadge(info: statusInfo(r)),
                ],
              ),
              SizedBox(height: 4.h),
              Text(times, style: AppText.secondary),
            ],
          ),
        ),
      ),
    );
  }
}
