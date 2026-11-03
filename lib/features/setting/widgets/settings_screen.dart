import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/core/widgets/confirm_dialog.dart';
import 'package:masterscaf/features/setting/data/app_settings.dart';
import 'package:masterscaf/features/setting/data/settings_repository.dart';
import 'package:masterscaf/features/setting/widgets/sections/holidays_section.dart';
import 'package:masterscaf/features/setting/widgets/sections/office_location_section.dart';
import 'package:masterscaf/features/setting/widgets/sections/settings_card.dart';
import 'package:masterscaf/features/setting/widgets/sections/settings_fields.dart';
import 'package:masterscaf/features/setting/widgets/sections/weekend_card.dart';
import 'package:masterscaf/features/setting/widgets/sections/work_hours_card.dart';
import 'package:masterscaf/features/setting/widgets/sections/work_locations_entry.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// HR: work hours, leave days, weekend and official holidays.
/// This screen only loads, validates and saves; each card is its own widget.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _repo = SettingsRepository();
  final _grace = TextEditingController();
  final _yearly = TextEditingController();
  final _officeLat = TextEditingController();
  final _officeLng = TextEditingController();
  final _radius = TextEditingController();

  TimeOfDay _workStart = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _deductionAfter = const TimeOfDay(hour: 9, minute: 0);
  final Set<int> _weekend = {};
  List<Holiday> _holidays = [];

  bool _loading = true;
  String? _error;
  bool _saving = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _grace.dispose();
    _yearly.dispose();
    _officeLat.dispose();
    _officeLng.dispose();
    _radius.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Independent requests: run them together.
      final r = await Future.wait<Object>([
        _repo.fetch(),
        _repo.fetchHolidays(),
      ]);
      if (!mounted) return;
      final settings = r[0] as AppSettings;
      setState(() {
        _workStart = settings.workStart;
        _deductionAfter = settings.deductionAfter;
        _grace.text = '${settings.graceMinutes}';
        _yearly.text = '${settings.yearlyLeaveDays}';
        _weekend
          ..clear()
          ..addAll(settings.weekendDays);
        _officeLat.text = settings.officeLat?.toStringAsFixed(6) ?? '';
        _officeLng.text = settings.officeLng?.toStringAsFixed(6) ?? '';
        _radius.text = '${settings.officeRadiusM}';
        _holidays = r[1] as List<Holiday>;
      });
    } catch (e) {
      debugPrint('SETTINGS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reloadHolidays() async {
    try {
      final list = await _repo.fetchHolidays();
      if (mounted) setState(() => _holidays = list);
    } catch (e) {
      debugPrint('HOLIDAYS ERROR: ${e.runtimeType} -> $e');
    }
  }

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  /// Work start + grace period: after this time an employee is "late".
  TimeOfDay get _lateAfter {
    final total =
        (_minutes(_workStart) + (int.tryParse(_grace.text) ?? 0)) % 1440;
    return TimeOfDay(hour: total ~/ 60, minute: total % 60);
  }

  Future<void> _pickTime({required bool workStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: workStart ? _workStart : _deductionAfter,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (workStart) {
        _workStart = picked;
      } else {
        _deductionAfter = picked;
      }
    });
  }

  void _toggleWeekend(int day, bool on) => setState(() {
    if (on) {
      _weekend.add(day);
    } else {
      _weekend.remove(day);
    }
  });

  /// Reads and checks the form: (settings, null) or (null, error message).
  (AppSettings?, String?) _readForm() {
    final grace = int.tryParse(_grace.text.trim());
    final yearly = int.tryParse(_yearly.text.trim());
    final radius = int.tryParse(westernDigits(_radius.text.trim()));
    final latText = _officeLat.text.trim();
    final lngText = _officeLng.text.trim();
    final lat = parseCoord(_officeLat.text);
    final lng = parseCoord(_officeLng.text);

    String? problem;
    if (grace == null || grace < 0 || grace > 240) {
      problem = context.tr(LocaleKeys.settings_grace_range);
    } else if (yearly == null || yearly < 0 || yearly > 365) {
      problem = context.tr(LocaleKeys.settings_yearly_range);
    } else if (_weekend.length > 6) {
      problem = context.tr(LocaleKeys.settings_one_working_day);
    } else if (_minutes(_deductionAfter) < _minutes(_workStart) + grace) {
      problem = context.tr(
        LocaleKeys.settings_deduction_error,
        namedArgs: {'time': settingsTime(context, _lateAfter)},
      );
    } else if (latText.isEmpty != lngText.isEmpty) {
      problem = context.tr(LocaleKeys.settings_office_both_required);
    } else if (latText.isNotEmpty &&
        (lat == null ||
            lng == null ||
            lat < -90 ||
            lat > 90 ||
            lng < -180 ||
            lng > 180)) {
      problem = context.tr(LocaleKeys.settings_office_invalid);
    } else if (radius == null || radius < 20 || radius > 5000) {
      problem = context.tr(LocaleKeys.settings_radius_range);
    }
    if (problem != null) return (null, problem);

    return (
      AppSettings(
        workStart: _workStart,
        graceMinutes: grace!,
        deductionAfter: _deductionAfter,
        yearlyLeaveDays: yearly!,
        weekendDays: _weekend.toList()..sort(),
        officeLat: latText.isEmpty
            ? null
            : double.parse(lat!.toStringAsFixed(6)),
        officeLng: lngText.isEmpty
            ? null
            : double.parse(lng!.toStringAsFixed(6)),
        officeRadiusM: radius!,
      ),
      null,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final (settings, problem) = _readForm();
    if (settings == null) {
      setState(() => _formError = problem);
      return;
    }

    final ok = await showConfirmDialog(
      context,
      title: context.tr(LocaleKeys.settings_save_title),
      message: context.tr(LocaleKeys.settings_save_message),
      confirmText: context.tr(LocaleKeys.common_save),
    );
    if (!ok || !mounted) return;

    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      await _repo.save(settings);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr(LocaleKeys.settings_saved))),
      );
    } catch (e) {
      debugPrint('SAVE SETTINGS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _formError = mapError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(showBack: true, children: _content());
  }

  List<Widget> _content() {
    if (_loading) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 64.h),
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
          child: Text(context.tr(LocaleKeys.common_retry), style: AppText.link),
        ),
      ];
    }

    return [
      Text(context.tr(LocaleKeys.profile_settings), style: AppText.h1),
      SizedBox(height: 4.h),
      Text(context.tr(LocaleKeys.settings_subtitle), style: AppText.secondary),
      SizedBox(height: 16.h),
      WorkHoursCard(
        workStart: _workStart,
        deductionAfter: _deductionAfter,
        grace: _grace,
        lateAfter: _lateAfter,
        onPickStart: () => _pickTime(workStart: true),
        onPickDeduction: () => _pickTime(workStart: false),
        onGraceChanged: () => setState(() {}), // refreshes "Late after"
      ),
      SizedBox(height: 12.h),
      SettingsCard(
        title: context.tr(LocaleKeys.leave_title),
        children: [
          SettingsNumberField(
            label: context.tr(LocaleKeys.settings_yearly_days),
            controller: _yearly,
          ),
        ],
      ),
      SizedBox(height: 12.h),
      WeekendCard(days: _weekend, onToggle: _toggleWeekend),
      SizedBox(height: 16.h),
      OfficeLocationSection(lat: _officeLat, lng: _officeLng, radius: _radius),
      SizedBox(height: 12.h),
      const WorkLocationsEntry(),
      SizedBox(height: 16.h),
      Sharedboutton(
        text: context.tr(LocaleKeys.settings_save),
        color: Appcolors.orange,
        width: double.infinity,
        height: 52.h,
        fontsize: 16.sp,
        isLoading: _saving,
        onTap: _save,
      ),
      if (_formError != null) ...[
        SizedBox(height: 12.h),
        ErrorBanner(message: _formError!),
      ],
      SizedBox(height: 24.h),
      HolidaysSection(
        repo: _repo,
        holidays: _holidays,
        onChanged: _reloadHolidays,
      ),
    ];
  }
}
