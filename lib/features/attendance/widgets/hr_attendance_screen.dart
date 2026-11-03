import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/data/attendance_record.dart';
import 'package:masterscaf/features/attendance/data/attendance_repository.dart';

/// HR: attendance records for a period, with filters.
class HrAttendanceScreen extends StatefulWidget {
  const HrAttendanceScreen({super.key});

  @override
  State<HrAttendanceScreen> createState() => _HrAttendanceScreenState();
}

class _HrAttendanceScreenState extends State<HrAttendanceScreen> {
  final _repo = AttendanceRepository();
  static final _dayFormat = DateFormat('yyyy-MM-dd');

  late DateTime _from;
  late DateTime _to;
  String _preset = 'today';

  List<AttendanceRecord> _records = [];
  bool _truncated = false;
  bool _loading = true;
  String? _error;

  String _query = '';
  String _status = 'all';

  static const _statusFilters = <(String, String)>[
    ('all', 'all'),
    ('present', 'present'),
    ('late', 'late'),
    ('missing', 'missing'),
  ];

  @override
  void initState() {
    super.initState();
    _applyPreset('today', reload: false);
    _load();
  }

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _applyPreset(String preset, {bool reload = true}) {
    final today = _today();

    setState(() {
      _preset = preset;
      _to = today;
      _from = switch (preset) {
        'week' => today.subtract(const Duration(days: 6)),
        'month' => DateTime(today.year, today.month, 1),
        _ => today,
      };
    });

    if (reload) _load();
  }

  Future<void> _pickRange() async {
    final today = _today();

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025, 1, 1),
      lastDate: today,
      initialDateRange: DateTimeRange(start: _from, end: _to),
      helpText: LocaleKeys.hr_attendance_choose_date_range.tr(),
      cancelText: LocaleKeys.common_cancel.tr(),
      confirmText: LocaleKeys.common_confirm.tr(),
    );

    if (picked == null) return;

    setState(() {
      _preset = 'custom';
      _from = picked.start;
      _to = picked.end;
    });

    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _repo.fetchRange(_from, _to);

      if (!mounted) return;

      setState(() {
        _records = result.records;
        _truncated = result.truncated;
      });
    } catch (e) {
      debugPrint('HR ATTENDANCE ERROR: ${e.runtimeType} -> $e');

      if (!mounted) return;

      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isMissing(AttendanceRecord r) =>
      !r.isCompleted && r.workDate != _dayFormat.format(DateTime.now());

  List<AttendanceRecord> get _visible {
    final q = _query.trim().toLowerCase();

    return _records.where((r) {
      final matchesStatus = switch (_status) {
        'present' => r.status == 'present',
        'late' => r.status == 'late',
        'missing' => _isMissing(r),
        _ => true,
      };

      final matchesQuery =
          q.isEmpty ||
          (r.employeeName ?? '').toLowerCase().contains(q) ||
          (r.employeeCode ?? '').toLowerCase().contains(q);

      return matchesStatus && matchesQuery;
    }).toList();
  }

  String get _rangeLabel {
    final locale = context.locale.toString();
    final f = DateFormat('d MMM', locale);

    if (_from == _to) {
      return DateFormat('EEE, d MMM yyyy', locale).format(_from);
    }

    return '${f.format(_from)} – ${DateFormat('d MMM yyyy', locale).format(_to)}';
  }

  String _statusLabel(String key) {
    return switch (key) {
      'all' => LocaleKeys.hr_attendance_filter_all.tr(),
      'present' => LocaleKeys.hr_attendance_filter_present.tr(),
      'late' => LocaleKeys.hr_attendance_filter_late.tr(),
      'missing' => LocaleKeys.hr_attendance_filter_missing.tr(),
      _ => key,
    };
  }

  String _presetLabel(String key) {
    return switch (key) {
      'today' => LocaleKeys.hr_attendance_today.tr(),
      'week' => LocaleKeys.hr_attendance_seven_days.tr(),
      'month' => LocaleKeys.hr_attendance_this_month.tr(),
      'custom' => LocaleKeys.hr_attendance_custom.tr(),
      _ => key,
    };
  }

  Future<void> _open(AttendanceRecord r) async {
    await context.push('${AppConstants.hrAttendance}/${r.id}');

    // The record may have been edited: reload when coming back.
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: RefreshIndicator(
        color: Appcolors.orange,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SharedSliverAppBar(showBack: false),
            SliverPadding(
              padding: EdgeInsets.all(16.w),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Wrap(
                    spacing: 8.w,
                    children: [
                      _presetChip('Today', 'today'),
                      _presetChip('7 days', 'week'),
                      _presetChip('This month', 'month'),
                      if (_preset == 'custom') _presetChip('Custom', 'custom'),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  Text(_rangeLabel, style: AppText.secondary),
                  SizedBox(height: 12.h),
                  SharedTextFeild(
                    hintText: LocaleKeys.hr_attendance_search_hint.tr(),
                    textcolor: Appcolors.black,
                    prefix: const Icon(Icons.search, color: Appcolors.hint),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  SizedBox(height: 10.h),
                  Wrap(
                    spacing: 8.w,
                    children: [
                      for (final f in _statusFilters)
                        ChoiceChip(
                          label: Text(_statusLabel(f.$2), style: AppText.badge),
                          selected: _status == f.$1,
                          showCheckmark: false,
                          backgroundColor: Appcolors.white,
                          selectedColor: Appcolors.orange.withValues(
                            alpha: 0.25,
                          ),
                          side: const BorderSide(color: Appcolors.border),
                          onSelected: (_) => setState(() => _status = f.$1),
                        ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  ..._content(),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _presetChip(String label, String value) => ChoiceChip(
    label: Text(_presetLabel(value), style: AppText.badge),
    selected: _preset == value,
    showCheckmark: false,
    backgroundColor: Appcolors.white,
    selectedColor: Appcolors.orange.withValues(alpha: 0.25),
    side: const BorderSide(color: Appcolors.border),
    onSelected: (_) => value == 'custom' ? _pickRange() : _applyPreset(value),
  );

  List<Widget> _content() {
    if (_loading) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 32.h),
          child: const Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }

    if (_error != null) {
      return [
        ErrorBanner(message: _error!),
        TextButton(
          onPressed: _load,
          child: Text(LocaleKeys.common_retry.tr(), style: AppText.link),
        ),
      ];
    }

    final visible = _visible;

    return [
      Text(
        LocaleKeys.hr_attendance_records_count.tr(
          namedArgs: {
            'visible': '${visible.length}',
            'total': '${_records.length}',
          },
        ),
        style: AppText.caption,
      ),
      if (_truncated) ...[
        SizedBox(height: 6.h),
        ErrorBanner(
          message: LocaleKeys.hr_attendance_truncated.tr(
            namedArgs: {'limit': '${AttendanceRepository.rangeLimit}'},
          ),
        ),
      ],
      SizedBox(height: 8.h),
      if (visible.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: 32.h),
          child: Center(
            child: Text(
              LocaleKeys.hr_attendance_empty.tr(),
              style: AppText.secondary,
            ),
          ),
        )
      else
        for (final r in visible) ...[_item(r), SizedBox(height: 8.h)],
    ];
  }

  Widget _item(AttendanceRecord r) {
    final times = r.isCompleted
        ? '${formatTime(r.checkIn)} → ${formatTime(r.checkOut!)} · ${formatDuration(r.worked!)}'
        : '${formatTime(r.checkIn)} → —';

    final date = DateFormat(
      'EEE, d MMM',
      context.locale.toString(),
    ).format(DateTime.parse(r.workDate));

    final radius = BorderRadius.circular(14.r);

    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => _open(r),
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(r.employeeName ?? '—', style: AppText.bodyBold),
                  ),
                  StatusBadge(info: statusInfo(r)),
                ],
              ),
              SizedBox(height: 2.h),
              Text(
                '${r.employeeCode ?? LocaleKeys.hr_attendance_no_id.tr()} · $date',
                style: AppText.caption,
              ),
              SizedBox(height: 4.h),
              Row(
                children: [
                  Expanded(child: Text(times, style: AppText.secondary)),
                  if (r.wasEdited)
                    Text(
                      LocaleKeys.hr_attendance_edited.tr(),
                      style: AppText.caption.copyWith(color: Appcolors.infoFg),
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
