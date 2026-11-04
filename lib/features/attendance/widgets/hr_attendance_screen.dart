import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/page_states.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/data/attendance_repository.dart';
import 'package:masterscaf/features/attendance/widgets/hr%20attendance/attendance_filters.dart';
import 'package:masterscaf/features/attendance/widgets/hr%20attendance/attendance_record_tile.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// HR: attendance records for a period, with filters.
/// This screen loads and filters the records; the filter bar and the row are
/// widgets in `hr_attendance/`.
class HrAttendanceScreen extends StatefulWidget {
  const HrAttendanceScreen({super.key});

  @override
  State<HrAttendanceScreen> createState() => _HrAttendanceScreenState();
}

class _HrAttendanceScreenState extends State<HrAttendanceScreen> {
  final _repo = AttendanceRepository();
  static final _dayFormat = DateFormat('yyyy-MM-dd');

  AttendancePreset _preset = AttendancePreset.today;
  DateTime _from = _dateOnly(DateTime.now());
  DateTime _to = _dateOnly(DateTime.now());

  List<AttendanceRecord> _records = [];
  bool _truncated = false;
  bool _loading = true;
  String? _error;

  // Only the newest load may update the screen (a slow old answer is ignored).
  int _loadSeq = 0;

  String _query = '';
  AttendanceStatusFilter _status = AttendanceStatusFilter.all;

  @override
  void initState() {
    super.initState();
    _setRange(_preset);
    _load();
  }

  /// Sets [_from] and [_to] for a ready-made period (up to today).
  /// Call it inside setState when the screen is already built.
  void _setRange(AttendancePreset p) {
    final today = _dateOnly(DateTime.now());
    _to = today;
    _from = switch (p) {
      AttendancePreset.week => today.subtract(const Duration(days: 6)),
      AttendancePreset.month => DateTime(today.year, today.month, 1),
      _ => today,
    };
  }

  void _selectPreset(AttendancePreset p) {
    if (p == AttendancePreset.custom) {
      _pickRange();
      return;
    }
    setState(() {
      _preset = p;
      _setRange(p);
    });
    _load();
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025, 1, 1),
      lastDate: _dateOnly(DateTime.now()),
      initialDateRange: DateTimeRange(start: _from, end: _to),
      helpText: context.tr(LocaleKeys.hr_attendance_choose_date_range),
      cancelText: context.tr(LocaleKeys.common_cancel),
      confirmText: context.tr(LocaleKeys.common_confirm),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _preset = AttendancePreset.custom;
      _from = picked.start;
      _to = picked.end;
    });
    _load();
  }

  /// [silent] keeps the list on screen (no spinner): used for pull-to-refresh
  /// and when coming back from a record. A silent failure shows a snackbar
  /// instead of replacing the list with an error.
  Future<void> _load({bool silent = false}) async {
    final seq = ++_loadSeq;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final result = await _repo.fetchRange(_from, _to);
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _records = result.records;
        _truncated = result.truncated;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('HR ATTENDANCE ERROR: ${e.runtimeType} -> $e');
      if (!mounted || seq != _loadSeq) return;
      final message = mapError(e);
      setState(() {
        _loading = false;
        if (!silent) _error = message;
      });
      if (silent) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  List<AttendanceRecord> get _visible {
    final q = _query.trim().toLowerCase();
    final today = _dayFormat.format(DateTime.now());

    return _records.where((r) {
      final matchesStatus = switch (_status) {
        AttendanceStatusFilter.present => r.status == 'present',
        AttendanceStatusFilter.late => r.status == 'late',
        AttendanceStatusFilter.missing => !r.isCompleted && r.workDate != today,
        AttendanceStatusFilter.all => true,
      };
      final matchesQuery =
          q.isEmpty ||
          (r.employeeName ?? '').toLowerCase().contains(q) ||
          (r.employeeCode ?? '').toLowerCase().contains(q);
      return matchesStatus && matchesQuery;
    }).toList();
  }

  Future<void> _open(AttendanceRecord r) async {
    await context.push('${AppConstants.hrAttendance}/${r.id}');
    // The record may have been edited: re-read quietly when coming back.
    if (mounted) _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: RefreshIndicator(
        color: Appcolors.orange,
        onRefresh: () => _load(silent: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SharedSliverAppBar(showBack: false),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
              sliver: SliverToBoxAdapter(
                child: AttendanceFilters(
                  preset: _preset,
                  from: _from,
                  to: _to,
                  status: _status,
                  onPreset: _selectPreset,
                  onQuery: (v) => setState(() => _query = v),
                  onStatus: (s) => setState(() => _status = s),
                ),
              ),
            ),
            ..._results(),
          ],
        ),
      ),
    );
  }

  List<Widget> _results() {
    if (_loading) return const [SliverToBoxAdapter(child: PageLoading())];
    if (_error != null) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: PageError(message: _error!, onRetry: _load),
          ),
        ),
      ];
    }

    final visible = _visible;
    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
        sliver: SliverToBoxAdapter(child: _summary(visible.length)),
      ),
      if (visible.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 32.h),
            child: Center(
              child: Text(
                context.tr(LocaleKeys.hr_attendance_empty),
                style: AppText.secondary,
              ),
            ),
          ),
        )
      else
        // Built lazily: only the rows on screen are created.
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
          sliver: SliverList.separated(
            itemCount: visible.length,
            itemBuilder: (_, i) => AttendanceRecordTile(
              record: visible[i],
              onTap: () => _open(visible[i]),
            ),
            separatorBuilder: (_, _) => SizedBox(height: 8.h),
          ),
        ),
    ];
  }

  Widget _summary(int visible) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(
            LocaleKeys.hr_attendance_records_count,
            namedArgs: {'visible': '$visible', 'total': '${_records.length}'},
          ),
          style: AppText.caption,
        ),
        if (_truncated) ...[
          SizedBox(height: 6.h),
          ErrorBanner(
            message: context.tr(
              LocaleKeys.hr_attendance_truncated,
              namedArgs: {'limit': '${AttendanceRepository.rangeLimit}'},
            ),
          ),
        ],
      ],
    );
  }
}
