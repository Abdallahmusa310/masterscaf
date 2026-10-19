import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/Sharedboutton.dart';
import 'package:masterscaf/core/widgets/SharedTextFeild.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/features/setting/data/app_settings.dart';
import 'package:masterscaf/features/setting/data/settings_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// HR: work hours, leave days, weekend and official holidays.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  final _repo = SettingsRepository();
  final _grace = TextEditingController();
  final _yearly = TextEditingController();

  TimeOfDay _workStart = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _deductionAfter = const TimeOfDay(hour: 9, minute: 0);
  final Set<int> _weekend = {};
  List<Holiday> _holidays = [];
  bool _showUpcoming = true;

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
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await _repo.fetch();
      final holidays = await _repo.fetchHolidays();
      if (!mounted) return;
      setState(() {
        _workStart = settings.workStart;
        _deductionAfter = settings.deductionAfter;
        _grace.text = '${settings.graceMinutes}';
        _yearly.text = '${settings.yearlyLeaveDays}';
        _weekend
          ..clear()
          ..addAll(settings.weekendDays);
        _holidays = holidays;
      });
    } catch (e) {
      debugPrint('SETTINGS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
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
    if (picked == null) return;
    setState(() {
      if (workStart) {
        _workStart = picked;
      } else {
        _deductionAfter = picked;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final grace = int.tryParse(_grace.text.trim());
    final yearly = int.tryParse(_yearly.text.trim());
    String? problem;
    if (grace == null || grace < 0 || grace > 240) {
      problem = 'Grace period must be between 0 and 240 minutes.';
    } else if (yearly == null || yearly < 0 || yearly > 365) {
      problem = 'Yearly leave days must be between 0 and 365.';
    } else if (_weekend.length > 6) {
      problem = 'At least one working day is required.';
    } else if (_minutes(_deductionAfter) < _minutes(_workStart) + grace) {
      problem =
          'Deduction time must not be earlier than the late time (${_lateAfter.format(context)}).';
    }
    if (problem != null) {
      setState(() => _formError = problem);
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Save these settings?', style: AppText.title),
        content: Text(
          'They apply to new check-ins and new leave requests from now on. '
          'Saved records keep their status, but weekend and holiday changes '
          'also change how past days appear in the dashboard.',
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Save', style: AppText.link),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      await _repo.save(
        AppSettings(
          workStart: _workStart,
          graceMinutes: grace!,
          deductionAfter: _deductionAfter,
          yearlyLeaveDays: yearly!,
          weekendDays: _weekend.toList()..sort(),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Settings saved')));
    } catch (e) {
      debugPrint('SAVE SETTINGS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _formError = mapError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addHoliday() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => _HolidaySheet(repo: _repo),
    );
    if (added == true) {
      await _reloadHolidays();
    }
  }

  Future<void> _deleteHoliday(Holiday h) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete this holiday?', style: AppText.title),
        content: Text(
          '${h.name} (${DateFormat('d MMM yyyy').format(h.date)}) will count as a working day again.',
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: AppText.link.copyWith(color: Appcolors.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await _repo.deleteHoliday(h.id);
      await _reloadHolidays();
    } catch (e) {
      debugPrint('DELETE HOLIDAY ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mapError(e))));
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
          child: Text('Retry', style: AppText.link),
        ),
      ];
    }

    return [
      Text('Settings', style: AppText.h1),
      SizedBox(height: 4.h),
      Text('Rules for the whole company.', style: AppText.secondary),
      SizedBox(height: 16.h),

      _card('Work hours', [
        _timeRow('Work starts', _workStart, () => _pickTime(workStart: true)),
        SizedBox(height: 12.h),
        _numberField('Grace period (minutes)', _grace),
        SizedBox(height: 8.h),
        Text(
          'Late after ${_lateAfter.format(context)}',
          style: AppText.caption,
        ),
        SizedBox(height: 12.h),
        _timeRow(
          'Deduction after',
          _deductionAfter,
          () => _pickTime(workStart: false),
        ),
        SizedBox(height: 4.h),
        Text(
          'Check-ins after this time are flagged for deduction (no amount is calculated).',
          style: AppText.caption,
        ),
      ]),
      SizedBox(height: 12.h),

      _card('Leave', [_numberField('Yearly leave days per employee', _yearly)]),
      SizedBox(height: 12.h),

      _card('Weekend days', [
        Wrap(
          spacing: 8.w,
          children: [
            for (var i = 0; i < 7; i++)
              FilterChip(
                label: Text(_dayLabels[i], style: AppText.badge),
                selected: _weekend.contains(i + 1),
                showCheckmark: false,
                backgroundColor: Appcolors.white,
                selectedColor: Appcolors.orange.withValues(alpha: 0.25),
                side: const BorderSide(color: Appcolors.border),
                onSelected: (on) => setState(() {
                  if (on) {
                    _weekend.add(i + 1);
                  } else {
                    _weekend.remove(i + 1);
                  }
                }),
              ),
          ],
        ),
        SizedBox(height: 4.h),
        Text(
          'Weekends and holidays are not counted as leave days.',
          style: AppText.caption,
        ),
      ]),
      SizedBox(height: 16.h),

      Sharedboutton(
        text: 'Save settings',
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
      Row(
        children: [
          Expanded(child: Text('Official holidays', style: AppText.title)),
          TextButton.icon(
            onPressed: _addHoliday,
            icon: Icon(Icons.add, size: 18.sp, color: Appcolors.orange),
            label: Text('Add', style: AppText.link),
          ),
        ],
      ),
      Wrap(
        spacing: 8.w,
        children: [_holidayChip('Upcoming', true), _holidayChip('Past', false)],
      ),
      SizedBox(height: 8.h),
      ..._holidayList(),
    ];
  }

  Widget _card(String title, List<Widget> children) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: Appcolors.white,
      borderRadius: BorderRadius.circular(14.r),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.title),
        SizedBox(height: 12.h),
        ...children,
      ],
    ),
  );

  Widget _timeRow(String label, TimeOfDay value, VoidCallback onTap) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.caption),
      SizedBox(height: 4.h),
      Sharedboutton(
        text: value.format(context),
        color: Appcolors.white,
        bordercolor: Appcolors.border,
        colortext: Appcolors.black,
        width: double.infinity,
        height: 48.h,
        fontsize: 14.sp,
        onTap: onTap,
      ),
    ],
  );

  Widget _numberField(String label, TextEditingController controller) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.caption),
      SizedBox(height: 4.h),
      SharedTextFeild(
        controller: controller,
        hintText: label,
        textcolor: Appcolors.black,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => setState(() {}), // refreshes "Late after"
      ),
    ],
  );

  Widget _holidayChip(String label, bool upcoming) => ChoiceChip(
    label: Text(label, style: AppText.badge),
    selected: _showUpcoming == upcoming,
    showCheckmark: false,
    backgroundColor: Appcolors.white,
    selectedColor: Appcolors.orange.withValues(alpha: 0.25),
    side: const BorderSide(color: Appcolors.border),
    onSelected: (_) => setState(() => _showUpcoming = upcoming),
  );

  List<Widget> _holidayList() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final shown = _holidays
        .where(
          (h) =>
              _showUpcoming ? !h.date.isBefore(today) : h.date.isBefore(today),
        )
        .toList();
    if (!_showUpcoming) shown.sort((a, b) => b.date.compareTo(a.date));

    if (shown.isEmpty) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 16.h),
          child: Center(
            child: Text(
              _showUpcoming ? 'No upcoming holidays.' : 'No past holidays.',
              style: AppText.secondary,
            ),
          ),
        ),
      ];
    }
    return [
      for (final h in shown) ...[
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: Appcolors.white,
            borderRadius: BorderRadius.circular(14.r),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(h.name, style: AppText.bodyBold),
                    Text(
                      DateFormat('EEE, d MMM yyyy').format(h.date),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline, color: Appcolors.error),
                onPressed: () => _deleteHoliday(h),
              ),
            ],
          ),
        ),
        SizedBox(height: 8.h),
      ],
    ];
  }
}

class _HolidaySheet extends StatefulWidget {
  const _HolidaySheet({required this.repo});

  final SettingsRepository repo;

  @override
  State<_HolidaySheet> createState() => _HolidaySheetState();
}

class _HolidaySheetState extends State<_HolidaySheet> {
  final _name = TextEditingController();
  DateTime? _date;

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (_date == null) {
      setState(() => _error = 'Select the date.');
      return;
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter the holiday name.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repo.addHoliday(_date!, _name.text);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('ADD HOLIDAY ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() {
        _error = (e is PostgrestException && e.code == '23505')
            ? 'A holiday already exists on this date.'
            : mapError(e);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
            Text('Add holiday', style: AppText.title),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: _date == null
                  ? 'Select date'
                  : DateFormat('EEE, d MMM yyyy').format(_date!),
              color: Appcolors.white,
              bordercolor: Appcolors.border,
              colortext: _date == null ? Appcolors.hint : Appcolors.black,
              height: 48.h,
              fontsize: 14.sp,
              onTap: _pickDate,
            ),
            SizedBox(height: 12.h),
            SharedTextFeild(
              controller: _name,
              hintText: 'Holiday name',
              textcolor: Appcolors.black,
              textInputAction: TextInputAction.done,
            ),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: 'Add holiday',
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
