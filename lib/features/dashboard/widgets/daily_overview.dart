import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/page_states.dart';
import 'package:masterscaf/features/dashboard/daily/daily_filters.dart';
import 'package:masterscaf/features/dashboard/daily/daily_row_tile.dart';
import 'package:masterscaf/features/dashboard/daily/daily_stats.dart';
import 'package:masterscaf/features/dashboard/daily/day_navigator.dart';
import 'package:masterscaf/features/dashboard/data/daily_repository.dart';
import 'package:masterscaf/features/dashboard/data/daily_row.dart';
import 'package:masterscaf/features/dashboard/data/employee_codes_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Summary cards + the day's list. Shared by HR (everyone) and managers
/// (their team). Put it inside a scrolling parent (it does not scroll by
/// itself). [employeeBasePath] is where an employee's details screen lives
/// for this role. Search matches the employee name or Employee ID only.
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

  // Owned here, so the typed text survives while the list reloads.
  final _search = TextEditingController();

  DateTime _day = _dateOnly(DateTime.now());
  List<DailyRow> _rows = [];
  Map<String, String> _codes = {}; // employee id -> Employee ID
  bool _loading = true;
  String? _error;

  // Only the newest load may update the screen (a slow old answer is ignored).
  int _loadSeq = 0;

  String _query = '';
  DailyFilter _filter = DailyFilter.all;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _isToday => _day == _dateOnly(DateTime.now());

  Future<void> _load() async {
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Employee IDs only help the search, so a failure there must not break
      // the screen. Both requests run together.
      final codesFuture = _codes.isNotEmpty
          ? Future.value(_codes)
          : _codesRepo.fetch().catchError((Object e) {
              debugPrint('CODES ERROR: ${e.runtimeType} -> $e');
              return _codes;
            });
      final rows = await _repo.fetchDay(_day);
      final codes = await codesFuture;
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _rows = rows;
        _codes = codes;
        _loading = false;
      });
    } catch (e) {
      debugPrint('DAILY ERROR: ${e.runtimeType} -> $e');
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _error = mapError(e);
        _loading = false;
      });
    }
  }

  void _changeDay(int delta) {
    setState(() => _day = DateTime(_day.year, _day.month, _day.day + delta));
    _load();
  }

  bool _matchesQuery(DailyRow r, String q) {
    if (q.isEmpty) return true;
    final code = (_codes[r.employeeId] ?? '').toLowerCase();
    return r.name.toLowerCase().contains(q) || code.contains(q);
  }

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
        DayNavigator(day: _day, isToday: _isToday, onChange: _changeDay),
        SizedBox(height: 12.h),
        if (_loading)
          const PageLoading()
        else if (_error != null)
          PageError(message: _error!, onRetry: _load)
        else
          ..._content(),
      ],
    );
  }

  List<Widget> _content() {
    final q = _query.trim().toLowerCase();
    final visible = _rows
        .where((r) => _filter.matches(r) && _matchesQuery(r, q))
        .toList();

    return [
      DailyStats(rows: _rows),
      SizedBox(height: 16.h),
      DailyFilters(
        controller: _search,
        filter: _filter,
        onQuery: (v) => setState(() => _query = v),
        onFilter: (f) => setState(() => _filter = f),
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
        for (final r in visible) ...[
          DailyRowTile(
            row: r,
            onTap: () =>
                context.push('${widget.employeeBasePath}/${r.employeeId}'),
          ),
          SizedBox(height: 8.h),
        ],
    ];
  }
}
