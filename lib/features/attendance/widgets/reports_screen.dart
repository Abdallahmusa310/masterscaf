// lib/features/reports/widgets/reports_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/features/attendance/data/report_excel.dart';
import 'package:masterscaf/features/attendance/data/report_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/core/widgets/shared_dropdown_field.dart';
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

  late DateTime _from;
  late DateTime _to;
  String? _department;
  bool _loading = false;
  String? _error;

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  String get _locale => context.locale.toString();

  String _formatShownDate(DateTime date) =>
      DateFormat('d MMM yyyy', _locale).format(date);

  String _formatFileDate(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);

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
      helpText: isFrom
          ? LocaleKeys.reports_select_start_date.tr()
          : LocaleKeys.reports_select_end_date.tr(),
      cancelText: LocaleKeys.common_cancel.tr(),
      confirmText: LocaleKeys.common_confirm.tr(),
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
      setState(() {
        _error = LocaleKeys.reports_period_limit.tr();
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      var rows = await _repo.fetchDetail(_from, _to);

      if (!mounted) return;

      final dep = _department;

      if (dep != null) {
        rows = rows.where((r) => r.departmentName == dep).toList();
      }

      if (rows.isEmpty) {
        setState(() {
          _error = LocaleKeys.reports_no_employees.tr();
        });
        return;
      }

      final employeeCount = rows.map((r) => r.employeeId).toSet().length;
      final bytes = buildAttendanceReport(rows: rows);

      await shareReportFile(
        bytes,
        'attendance_report_${_formatFileDate(_from)}_to_${_formatFileDate(_to)}.xlsx',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            LocaleKeys.reports_ready.tr(namedArgs: {'count': '$employeeCount'}),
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
                  Text(LocaleKeys.reports_title.tr(), style: AppText.h2),
                  SizedBox(height: 4.h),
                  Text(
                    LocaleKeys.reports_description.tr(),
                    style: AppText.secondary,
                  ),
                  SizedBox(height: 16.h),
                  Wrap(
                    spacing: 8.w,
                    children: [
                      _preset(
                        LocaleKeys.reports_this_month.tr(),
                        () => _setRange(DateTime(now.year, now.month, 1), now),
                      ),
                      _preset(
                        LocaleKeys.reports_last_month.tr(),
                        () => _setRange(
                          DateTime(now.year, now.month - 1, 1),
                          DateTime(now.year, now.month, 0),
                        ),
                      ),
                      _preset(
                        LocaleKeys.reports_last_30_days.tr(),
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
                          label: LocaleKeys.reports_from.tr(),
                          value: _formatShownDate(_from),
                          onTap: () => _pick(isFrom: true),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _DateTile(
                          label: LocaleKeys.reports_to.tr(),
                          value: _formatShownDate(_to),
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
                        hintText: LocaleKeys.reports_department.tr(),
                        initialValue: '',
                        items: [
                          DropdownMenuItem(
                            value: '',
                            child: Text(
                              LocaleKeys.reports_all_departments.tr(),
                            ),
                          ),
                          for (final d in list)
                            DropdownMenuItem(
                              value: d.name,
                              child: Text(d.name),
                            ),
                        ],
                        onChanged: (v) {
                          setState(() {
                            _department = (v == null || v.isEmpty) ? null : v;
                          });
                        },
                      );
                    },
                  ),
                  SizedBox(height: 20.h),
                  Sharedboutton(
                    text: LocaleKeys.reports_export_excel.tr(),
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
                    LocaleKeys.reports_working_days_note.tr(),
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
