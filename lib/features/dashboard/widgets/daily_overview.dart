import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/dashboard/data/daily_repository.dart';
import 'package:masterscaf/features/dashboard/data/daily_row.dart';
import 'package:masterscaf/features/dashboard/data/employee_codes_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Summary cards + the day's list. Shared by HR (everyone) and managers (their team).
/// Put it inside a scrolling parent (it does not scroll by itself).
/// [employeeBasePath] is where an employee's details screen lives for this role.
/// Search matches the employee name or Employee ID only.
class DailyOverview extends StatefulWidget {
  const DailyOverview({
    super.key,
    required this.title,
    required this.employeeBasePath,
  });

  final String title;
  final String employeeBasePath;

  @override
  State<DailyOverview> createState() => _DailyOverviewState();
}

class _DailyOverviewState extends State<DailyOverview> {
  final _repo = DailyRepository();
  final _codesRepo = EmployeeCodesRepository();

  late DateTime _day;
  List<DailyRow> _rows = [];
  Map<String, String> _codes = {}; // employee id -> Employee ID
  bool _loading = true;
  String? _error;

  String _query = '';
  String _filter = 'all'; // all | present | late | absent | on_leave

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    _load();
  }

  bool get _isToday {
    final now = DateTime.now();
    return _day.year == now.year &&
        _day.month == now.month &&
        _day.day == now.day;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await _repo.fetchDay(_day);
      // Employee IDs only help the search, so a failure here must not break the screen.
      var codes = _codes;
      if (codes.isEmpty) {
        try {
          codes = await _codesRepo.fetch();
        } catch (e) {
          debugPrint('CODES ERROR: ${e.runtimeType} -> $e');
        }
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _codes = codes;
      });
    } catch (e) {
      debugPrint('DAILY ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeDay(int delta) {
    setState(() => _day = DateTime(_day.year, _day.month, _day.day + delta));
    _load();
  }

  int _count(bool Function(DailyRow) test) => _rows.where(test).length;

  bool _matchesFilter(DailyRow r) => switch (_filter) {
    'present' => r.isPresent,
    'late' => r.dayStatus == 'late',
    'absent' => r.dayStatus == 'absent',
    'on_leave' => r.dayStatus == 'on_leave',
    _ => true,
  };

  bool _matchesQuery(DailyRow r, String q) {
    if (q.isEmpty) return true;
    final code = (_codes[r.employeeId] ?? '').toLowerCase();
    return r.name.toLowerCase().contains(q) || code.contains(q);
  }

  List<DailyRow> get _visible {
    final q = _query.trim().toLowerCase();
    return _rows
        .where(_matchesFilter)
        .where((r) => _matchesQuery(r, q))
        .toList();
  }

  /// Times from attendance_format keep the app language (am/pm) but use 0-9 digits.
  String _t(DateTime d) => westernDigits(formatTime(d));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(widget.title, style: AppText.title)),
            IconButton(
              tooltip: context.tr(LocaleKeys.daily_refresh),
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        _dayNavigator(),
        SizedBox(height: 12.h),
        if (_loading)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 32.h),
            child: const Center(
              child: CircularProgressIndicator(color: Appcolors.orange),
            ),
          )
        else if (_error != null) ...[
          ErrorBanner(message: _error!),
          TextButton(
            onPressed: _load,
            child: Text(
              context.tr(LocaleKeys.common_retry),
              style: AppText.link,
            ),
          ),
        ] else
          ..._content(),
      ],
    );
  }

  Widget _dayNavigator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // chevron icons flip by themselves in right-to-left languages.
        IconButton(
          onPressed: () => _changeDay(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          _isToday
              ? context.tr(LocaleKeys.daily_today)
              : westernDigits(DateFormat('EEE, d MMM yyyy').format(_day)),
          style: AppText.bodyBold,
        ),
        IconButton(
          // Future days have no data (everyone would look absent).
          onPressed: _isToday ? null : () => _changeDay(1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  List<Widget> _content() {
    final total = _rows.length;
    final present = _count((r) => r.isPresent);
    final late = _count((r) => r.dayStatus == 'late');
    final absent = _count((r) => r.dayStatus == 'absent');
    final onLeave = _count((r) => r.dayStatus == 'on_leave');
    final visible = _visible;

    final filters = <(String, String)>[
      ('all', context.tr(LocaleKeys.daily_all)),
      ('present', context.tr(LocaleKeys.daily_present)),
      ('late', context.tr(LocaleKeys.daily_late)),
      ('absent', context.tr(LocaleKeys.daily_absent)),
      ('on_leave', context.tr(LocaleKeys.daily_on_leave)),
    ];

    return [
      Row(
        children: [
          _stat(context.tr(LocaleKeys.daily_total), total, Appcolors.black),
          SizedBox(width: 10.w),
          _stat(
            context.tr(LocaleKeys.daily_present),
            present,
            Appcolors.successFg,
          ),
        ],
      ),
      SizedBox(height: 10.h),
      Row(
        children: [
          _stat(context.tr(LocaleKeys.daily_absent), absent, Appcolors.errorFg),
          SizedBox(width: 10.w),
          _stat(context.tr(LocaleKeys.daily_late), late, Appcolors.warningFg),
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
      SizedBox(height: 16.h),
      SharedTextFeild(
        hintText: context.tr(LocaleKeys.daily_search_hint),
        textcolor: Appcolors.black,
        prefix: const Icon(Icons.search, color: Appcolors.hint),
        onChanged: (v) => setState(() => _query = v),
      ),
      SizedBox(height: 10.h),
      Wrap(
        spacing: 8.w,
        children: [
          for (final f in filters)
            ChoiceChip(
              label: Text(f.$2, style: AppText.badge),
              selected: _filter == f.$1,
              showCheckmark: false,
              backgroundColor: Appcolors.white,
              selectedColor: Appcolors.orange.withValues(alpha: 0.25),
              side: const BorderSide(color: Appcolors.border),
              onSelected: (_) => setState(() => _filter = f.$1),
            ),
        ],
      ),
      SizedBox(height: 12.h),
      if (visible.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: 24.h),
          child: Center(
            child: Text(
              _rows.isEmpty
                  ? context.tr(LocaleKeys.daily_no_employees)
                  : context.tr(LocaleKeys.daily_no_match),
              style: AppText.secondary,
            ),
          ),
        )
      else
        for (final r in visible) ...[_item(r), SizedBox(height: 8.h)],
    ];
  }

  Widget _stat(String label, int value, Color color) {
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

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  Widget _item(DailyRow r) {
    final times = r.checkIn == null
        ? context.tr(LocaleKeys.daily_no_check_in)
        : r.checkOut == null
        ? context.tr(
            LocaleKeys.daily_in_time,
            namedArgs: {'time': _t(r.checkIn!)},
          )
        : context.tr(
            LocaleKeys.daily_in_out,
            namedArgs: {'checkin': _t(r.checkIn!), 'checkout': _t(r.checkOut!)},
          );
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => context.push('${widget.employeeBasePath}/${r.employeeId}'),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18.r,
                backgroundColor: Appcolors.black,
                child: Text(
                  _initials(r.name),
                  style: AppText.badge.copyWith(color: Appcolors.orange),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.name, style: AppText.bodyBold),
                    Text(times, style: AppText.caption),
                    if (r.missingCheckOut)
                      Text(
                        context.tr(LocaleKeys.daily_missing_check_out),
                        style: AppText.caption.copyWith(
                          color: Appcolors.errorFg,
                        ),
                      ),
                  ],
                ),
              ),
              StatusBadge(info: dayStatusInfo(r)),
            ],
          ),
        ),
      ),
    );
  }
}
