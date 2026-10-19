// lib/features/reports/widgets/reports_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/Sharedboutton.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/core/widgets/shared_dropdown_field.dart';
import 'package:masterscaf/features/attendance/data/report_excel.dart';
import 'package:masterscaf/features/attendance/data/report_repository.dart';
import 'package:masterscaf/features/auth/data/department_field.dart';

/// HR Reports tab: pick a period (and optionally a department), export an Excel file.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _repo = ReportRepository();
  late final Future<List<Department>> _departments = fetchDepartments();
  final _shown = DateFormat('d MMM yyyy');
  final _fileDate = DateFormat('yyyy-MM-dd');

  late DateTime _from;
  late DateTime _to;
  String? _department; // department name; null = all
  bool _loading = false;
  String? _error;

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    _to = _today;
    _from = DateTime(_today.year, _today.month, 1);
  }

  void _setRange(DateTime from, DateTime to) {
    setState(() {
      _from = from;
      _to = to;
      _error = null;
    });
  }

  Future<void> _pick({required bool isFrom}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
      firstDate: DateTime(2024),
      lastDate: _today,
    );
    if (picked == null) return;
    setState(() {
      _error = null;
      if (isFrom) {
        _from = picked;
        if (_to.isBefore(_from)) _to = _from;
      } else {
        _to = picked;
        if (_from.isAfter(_to)) _from = _to;
      }
    });
  }

  Future<void> _export() async {
    if (_loading) return;
    if (_to.difference(_from).inDays > 365) {
      setState(() => _error = 'Choose a period of one year or less.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var rows = await _repo.fetch(_from, _to);
      if (!mounted) return;
      final dep = _department;
      if (dep != null) {
        rows = rows.where((r) => r.departmentName == dep).toList();
      }
      if (rows.isEmpty) {
        setState(() => _error = 'No employees found for this selection.');
        return;
      }
      final bytes = buildAttendanceReport(
        rows: rows,
        from: _from,
        to: _to,
        department: dep,
      );
      await shareReportFile(
        bytes,
        'attendance_report_${_fileDate.format(_from)}_to_${_fileDate.format(_to)}.xlsx',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report ready: ${rows.length} employees')),
      );
    } catch (e) {
      debugPrint('REPORT ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = _today;
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            const SharedSliverAppBar(),
            SliverPadding(
              padding: EdgeInsets.all(20.w),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text('Attendance report', style: AppText.h2),
                  SizedBox(height: 4.h),
                  Text(
                    'One row per active employee, exported as an Excel file.',
                    style: AppText.secondary,
                  ),
                  SizedBox(height: 16.h),
                  Wrap(
                    spacing: 8.w,
                    children: [
                      _preset(
                        'This month',
                        () => _setRange(DateTime(now.year, now.month, 1), now),
                      ),
                      _preset(
                        'Last month',
                        () => _setRange(
                          DateTime(now.year, now.month - 1, 1),
                          DateTime(now.year, now.month, 0),
                        ),
                      ),
                      _preset(
                        'Last 30 days',
                        () => _setRange(
                          now.subtract(const Duration(days: 29)),
                          now,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Expanded(
                        child: _DateTile(
                          label: 'From',
                          value: _shown.format(_from),
                          onTap: () => _pick(isFrom: true),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _DateTile(
                          label: 'To',
                          value: _shown.format(_to),
                          onTap: () => _pick(isFrom: false),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  FutureBuilder<List<Department>>(
                    future: _departments,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const LinearProgressIndicator(
                          color: Appcolors.orange,
                        );
                      }
                      if (snapshot.hasError) {
                        return Text(
                          mapError(snapshot.error!),
                          style: AppText.body.copyWith(color: Appcolors.error),
                        );
                      }
                      final list = snapshot.data!;
                      return SharedDropdownField<String>(
                        hintText: 'Department',
                        initialValue: '',
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('All departments'),
                          ),
                          for (final d in list)
                            DropdownMenuItem(
                              value: d.name,
                              child: Text(d.name),
                            ),
                        ],
                        onChanged: (v) =>
                            _department = (v == null || v.isEmpty) ? null : v,
                      );
                    },
                  ),
                  SizedBox(height: 20.h),
                  Sharedboutton(
                    text: 'Export to Excel',
                    color: Appcolors.orange,
                    width: double.infinity,
                    height: 52.h,
                    fontsize: 16.sp,
                    isLoading: _loading,
                    onTap: _export,
                  ),
                  if (_error != null) ...[
                    SizedBox(height: 12.h),
                    ErrorBanner(message: _error!),
                  ],
                  SizedBox(height: 20.h),
                  Text(
                    'Working days exclude weekends and holidays, from the day the account was created. '
                    'Absent = working days with no check-in and no approved leave.',
                    style: AppText.caption,
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preset(String label, VoidCallback onTap) => ActionChip(
    label: Text(label, style: AppText.bodyBold),
    backgroundColor: Appcolors.white,
    side: const BorderSide(color: Appcolors.border),
    onPressed: onTap,
  );
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: Appcolors.border),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.caption),
              SizedBox(height: 2.h),
              Row(
                children: [
                  Expanded(child: Text(value, style: AppText.bodyBold)),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18.sp,
                    color: Appcolors.hint,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
