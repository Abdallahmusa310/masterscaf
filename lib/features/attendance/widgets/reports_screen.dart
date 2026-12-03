import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/features/attendance/data/report_excel.dart';
import 'package:masterscaf/features/attendance/data/report_repository.dart';
import 'package:masterscaf/features/attendance/widgets/reports/report_department_field.dart';
import 'package:masterscaf/features/attendance/widgets/reports/report_period_picker.dart';
import 'package:masterscaf/features/auth/data/department_field.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// HR Reports tab: pick a period (and optionally a department), export an
/// Excel file. This screen runs the export; the period and department
/// controls are widgets in `reports/`.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static final _fileDate = DateFormat('yyyy-MM-dd');

  final _repo = ReportRepository();
  late final Future<List<Department>> _departments = fetchDepartments();

  late DateTime _from;
  late DateTime _to;
  String? _department; // null = all departments
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _to = DateTime(now.year, now.month, now.day);
    _from = DateTime(now.year, now.month, 1);
  }

  void _setRange(DateTime from, DateTime to) {
    setState(() {
      _from = from;
      _to = to;
      _error = null;
    });
  }

  Future<void> _export() async {
    if (_loading) return;

    if (_to.difference(_from).inDays > 365) {
      setState(() => _error = context.tr(LocaleKeys.reports_period_limit));
      return;
    }

    // What the user chose when they pressed the button: changing the period
    // or the department while the file is being prepared must not mix them.
    final from = _from;
    final to = _to;
    final dep = _department;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      var rows = await _repo.fetchDetail(from, to);
      if (!mounted) return;

      if (dep != null) {
        rows = rows.where((r) => r.departmentName == dep).toList();
      }
      if (rows.isEmpty) {
        setState(() => _error = context.tr(LocaleKeys.reports_no_employees));
        return;
      }

      final employeeCount = rows.map((r) => r.employeeId).toSet().length;
      final bytes = buildAttendanceReport(rows: rows);

      await shareReportFile(
        bytes,
        'attendance_report_${_fileDate.format(from)}_to_${_fileDate.format(to)}.xlsx',
      );
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              LocaleKeys.reports_ready,
              namedArgs: {'count': '$employeeCount'},
            ),
          ),
        ),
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
                  Text(context.tr(LocaleKeys.reports_title), style: AppText.h2),
                  SizedBox(height: 4.h),
                  Text(
                    context.tr(LocaleKeys.reports_description),
                    style: AppText.secondary,
                  ),
                  SizedBox(height: 16.h),
                  ReportPeriodPicker(
                    from: _from,
                    to: _to,
                    onChanged: _setRange,
                  ),
                  SizedBox(height: 12.h),
                  ReportDepartmentField(
                    departments: _departments,
                    onChanged: (d) => setState(() => _department = d),
                  ),
                  SizedBox(height: 20.h),
                  Sharedboutton(
                    text: context.tr(LocaleKeys.reports_export_excel),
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
                    context.tr(LocaleKeys.reports_working_days_note),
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
}
