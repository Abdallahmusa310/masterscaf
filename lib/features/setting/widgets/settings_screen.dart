import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/Sharedboutton.dart';
import 'package:masterscaf/core/widgets/SharedTextFeild.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/features/setting/data/app_settings.dart';
import 'package:masterscaf/features/setting/data/settings_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// HR: work hours, leave days, weekend and official holidays.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// Monday (ISO 1) to Sunday (ISO 7).
  static const _dayKeys = [
    LocaleKeys.settings_day_1,
    LocaleKeys.settings_day_2,
    LocaleKeys.settings_day_3,
    LocaleKeys.settings_day_4,
    LocaleKeys.settings_day_5,
    LocaleKeys.settings_day_6,
    LocaleKeys.settings_day_7,
  ];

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
  bool _showUpcoming = true;

  bool _loading = true;
  String? _error;
  bool _saving = false;
  String? _formError;

  bool _locating = false;
  String? _officeError;
  String? _officeNote;

  /// Time in the app language, but with 0-9 digits like the rest of the app.
  String _time(TimeOfDay t) => westernDigits(t.format(context));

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
        _officeLat.text = settings.officeLat?.toStringAsFixed(6) ?? '';
        _officeLng.text = settings.officeLng?.toStringAsFixed(6) ?? '';
        _radius.text = '${settings.officeRadiusM}';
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

  /// Latitude / longitude typed by HR. Accepts a comma as the decimal point and Arabic digits.
  double? _parseCoord(TextEditingController c) {
    final t = westernDigits(c.text.trim()).replaceAll(',', '.');
    return t.isEmpty ? null : double.tryParse(t);
  }

  bool get _officeLooksValid {
    final lat = _parseCoord(_officeLat);
    final lng = _parseCoord(_officeLng);
    return lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
  }

  /// HR stands at the company and fills the location from the phone's GPS.
  Future<void> _useMyLocation() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _officeError = null;
      _officeNote = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          setState(
            () => _officeError = context.tr(
              LocaleKeys.attendance_check_in_gps_disabled,
            ),
          );
        }
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      if (permission == LocationPermission.denied) {
        setState(
          () => _officeError = context.tr(
            LocaleKeys.attendance_check_in_permission_required,
          ),
        );
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        setState(
          () => _officeError = context.tr(
            LocaleKeys.attendance_check_in_permission_blocked,
          ),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      setState(() {
        _officeLat.text = pos.latitude.toStringAsFixed(6);
        _officeLng.text = pos.longitude.toStringAsFixed(6);
        _officeNote = context.tr(
          LocaleKeys.settings_accuracy,
          namedArgs: {'meters': '${pos.accuracy.round()}'},
        );
      });
    } catch (e) {
      debugPrint('OFFICE LOCATION ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(
        () => _officeError = context.tr(
          LocaleKeys.attendance_check_in_location_unavailable,
        ),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openOfficeOnMap() async {
    final lat = _parseCoord(_officeLat);
    final lng = _parseCoord(_officeLng);
    if (lat == null || lng == null) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1'
      '&query=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}',
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr(LocaleKeys.attendance_details_map_error)),
        ),
      );
    }
  }

  void _clearOffice() {
    setState(() {
      _officeLat.clear();
      _officeLng.clear();
      _officeError = null;
      _officeNote = null;
    });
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
    final latText = _officeLat.text.trim();
    final lngText = _officeLng.text.trim();
    final officeLat = _parseCoord(_officeLat);
    final officeLng = _parseCoord(_officeLng);
    final radius = int.tryParse(westernDigits(_radius.text.trim()));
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
        namedArgs: {'time': _time(_lateAfter)},
      );
    } else if (latText.isEmpty != lngText.isEmpty) {
      problem = context.tr(LocaleKeys.settings_office_both_required);
    } else if (latText.isNotEmpty &&
        (officeLat == null ||
            officeLng == null ||
            officeLat < -90 ||
            officeLat > 90 ||
            officeLng < -180 ||
            officeLng > 180)) {
      problem = context.tr(LocaleKeys.settings_office_invalid);
    } else if (radius == null || radius < 20 || radius > 5000) {
      problem = context.tr(LocaleKeys.settings_radius_range);
    }
    if (problem != null) {
      setState(() => _formError = problem);
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          ctx.tr(LocaleKeys.settings_save_title),
          style: AppText.title,
        ),
        content: Text(
          ctx.tr(LocaleKeys.settings_save_message),
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr(LocaleKeys.common_cancel), style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr(LocaleKeys.common_save), style: AppText.link),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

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
          officeLat: latText.isEmpty
              ? null
              : double.parse(officeLat!.toStringAsFixed(6)),
          officeLng: lngText.isEmpty
              ? null
              : double.parse(officeLng!.toStringAsFixed(6)),
          officeRadiusM: radius!,
        ),
      );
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
        title: Text(
          ctx.tr(LocaleKeys.settings_delete_title),
          style: AppText.title,
        ),
        content: Text(
          ctx.tr(
            LocaleKeys.settings_delete_message,
            namedArgs: {
              'name': h.name,
              'date': westernDigits(DateFormat('d MMM yyyy').format(h.date)),
            },
          ),
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr(LocaleKeys.common_cancel), style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              ctx.tr(LocaleKeys.settings_delete),
              style: AppText.link.copyWith(color: Appcolors.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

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
          child: Text(context.tr(LocaleKeys.common_retry), style: AppText.link),
        ),
      ];
    }

    return [
      Text(context.tr(LocaleKeys.profile_settings), style: AppText.h1),
      SizedBox(height: 4.h),
      Text(context.tr(LocaleKeys.settings_subtitle), style: AppText.secondary),
      SizedBox(height: 16.h),

      _card(context.tr(LocaleKeys.settings_work_hours), [
        _timeRow(
          context.tr(LocaleKeys.settings_work_starts),
          _workStart,
          () => _pickTime(workStart: true),
        ),
        SizedBox(height: 12.h),
        _numberField(context.tr(LocaleKeys.settings_grace), _grace),
        SizedBox(height: 8.h),
        Text(
          context.tr(
            LocaleKeys.settings_late_after,
            namedArgs: {'time': _time(_lateAfter)},
          ),
          style: AppText.caption,
        ),
        SizedBox(height: 12.h),
        _timeRow(
          context.tr(LocaleKeys.settings_deduction_after),
          _deductionAfter,
          () => _pickTime(workStart: false),
        ),
        SizedBox(height: 4.h),
        Text(
          context.tr(LocaleKeys.settings_deduction_note),
          style: AppText.caption,
        ),
      ]),
      SizedBox(height: 12.h),

      _card(context.tr(LocaleKeys.leave_title), [
        _numberField(context.tr(LocaleKeys.settings_yearly_days), _yearly),
      ]),
      SizedBox(height: 12.h),

      _card(context.tr(LocaleKeys.settings_weekend_days), [
        Wrap(
          spacing: 8.w,
          children: [
            for (var i = 0; i < 7; i++)
              FilterChip(
                label: Text(context.tr(_dayKeys[i]), style: AppText.badge),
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
          context.tr(LocaleKeys.settings_weekend_note),
          style: AppText.caption,
        ),
      ]),
      SizedBox(height: 16.h),

      _card(context.tr(LocaleKeys.settings_office_title), [
        Text(
          context.tr(LocaleKeys.settings_office_hint),
          style: AppText.caption,
        ),
        SizedBox(height: 12.h),
        Sharedboutton(
          text: context.tr(LocaleKeys.settings_use_my_location),
          color: Appcolors.white,
          bordercolor: Appcolors.orange,
          colortext: Appcolors.orange,
          width: double.infinity,
          height: 48.h,
          fontsize: 14.sp,
          isLoading: _locating,
          loaderColor: Appcolors.orange,
          onTap: _locating ? null : _useMyLocation,
        ),
        if (_officeNote != null) ...[
          SizedBox(height: 6.h),
          Text(_officeNote!, style: AppText.caption),
        ],
        if (_officeError != null) ...[
          SizedBox(height: 8.h),
          ErrorBanner(message: _officeError!),
        ],
        SizedBox(height: 12.h),
        _coordField(context.tr(LocaleKeys.settings_latitude), _officeLat),
        SizedBox(height: 8.h),
        _coordField(context.tr(LocaleKeys.settings_longitude), _officeLng),
        SizedBox(height: 8.h),
        _numberField(context.tr(LocaleKeys.settings_radius), _radius),
        SizedBox(height: 8.h),
        if (_officeLat.text.trim().isEmpty && _officeLng.text.trim().isEmpty)
          Text(
            context.tr(LocaleKeys.settings_office_not_set),
            style: AppText.caption,
          ),
        Wrap(
          spacing: 8.w,
          children: [
            TextButton.icon(
              onPressed: _officeLooksValid ? _openOfficeOnMap : null,
              icon: Icon(
                Icons.map_outlined,
                size: 18.sp,
                color: Appcolors.orange,
              ),
              label: Text(
                context.tr(LocaleKeys.settings_open_map),
                style: AppText.link,
              ),
            ),
            TextButton.icon(
              onPressed: _clearOffice,
              icon: Icon(
                Icons.location_off_outlined,
                size: 18.sp,
                color: Appcolors.error,
              ),
              label: Text(
                context.tr(LocaleKeys.settings_clear_location),
                style: AppText.link.copyWith(color: Appcolors.error),
              ),
            ),
          ],
        ),
      ]),
      SizedBox(height: 12.h),

      // Places for employees who work away from the company.
      Material(
        color: Appcolors.white,
        borderRadius: BorderRadius.circular(14.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap: () => context.push(AppConstants.hrWorkLocations),
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Row(
              children: [
                const Icon(Icons.place_outlined, color: Appcolors.orange),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(LocaleKeys.work_locations_title),
                        style: AppText.bodyBold,
                      ),
                      Text(
                        context.tr(LocaleKeys.work_locations_entry_hint),
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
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
      Row(
        children: [
          Expanded(
            child: Text(
              context.tr(LocaleKeys.settings_holidays),
              style: AppText.title,
            ),
          ),
          TextButton.icon(
            onPressed: _addHoliday,
            icon: Icon(Icons.add, size: 18.sp, color: Appcolors.orange),
            label: Text(
              context.tr(LocaleKeys.settings_add),
              style: AppText.link,
            ),
          ),
        ],
      ),
      Wrap(
        spacing: 8.w,
        children: [
          _holidayChip(context.tr(LocaleKeys.settings_upcoming), true),
          _holidayChip(context.tr(LocaleKeys.settings_past), false),
        ],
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
        text: _time(value),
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

  Widget _coordField(String label, TextEditingController controller) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.caption),
      SizedBox(height: 4.h),
      SharedTextFeild(
        controller: controller,
        hintText: label,
        textcolor: Appcolors.black,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9\u0660-\u0669.,\-]')),
        ],
        onChanged: (_) => setState(() {}), // refreshes the "Open on map" button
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
              _showUpcoming
                  ? context.tr(LocaleKeys.settings_no_upcoming)
                  : context.tr(LocaleKeys.settings_no_past),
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
                      westernDigits(
                        DateFormat('EEE, d MMM yyyy').format(h.date),
                      ),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr(LocaleKeys.settings_delete),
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
      setState(
        () => _error = context.tr(LocaleKeys.settings_select_date_error),
      );
      return;
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = context.tr(LocaleKeys.settings_name_required));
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
            ? context.tr(LocaleKeys.settings_duplicate)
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
            Text(
              context.tr(LocaleKeys.settings_add_holiday),
              style: AppText.title,
            ),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: _date == null
                  ? context.tr(LocaleKeys.leave_new_select_date)
                  : westernDigits(DateFormat('EEE, d MMM yyyy').format(_date!)),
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
              hintText: context.tr(LocaleKeys.settings_holiday_name),
              textcolor: Appcolors.black,
              textInputAction: TextInputAction.done,
            ),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: context.tr(LocaleKeys.settings_add_holiday),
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
