import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/Sharedboutton.dart';
import 'package:masterscaf/core/widgets/SharedTextFeild.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/features/location/current_location.dart';
import 'package:masterscaf/features/location/work_location.dart';
import 'package:masterscaf/features/location/work_locations_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// HR: places where some employees work (a branch, a site, a client's place).
/// Employees without a work location are compared with the company location from Settings.
class WorkLocationsScreen extends StatefulWidget {
  const WorkLocationsScreen({super.key});

  @override
  State<WorkLocationsScreen> createState() => _WorkLocationsScreenState();
}

class _WorkLocationsScreenState extends State<WorkLocationsScreen> {
  final _repo = WorkLocationsRepository();

  List<WorkLocation> _locations = [];
  Map<String, int> _counts = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final locations = await _repo.fetchAll();
      // The counts only warn before a delete, so a failure must not break the screen.
      var counts = _counts;
      try {
        counts = await _repo.employeeCounts();
      } catch (e) {
        debugPrint('WORK LOCATION COUNTS ERROR: ${e.runtimeType} -> $e');
      }
      if (!mounted) return;
      setState(() {
        _locations = locations;
        _counts = counts;
        _error = null;
      });
    } catch (e) {
      debugPrint('WORK LOCATIONS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openSheet({WorkLocation? existing}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => _LocationSheet(repo: _repo, existing: existing),
    );
    if (saved == true && mounted) _load(silent: true);
  }

  Future<void> _delete(WorkLocation l) async {
    final used = _counts[l.id] ?? 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          ctx.tr(LocaleKeys.work_locations_delete_title),
          style: AppText.title,
        ),
        content: Text(
          used == 0
              ? ctx.tr(LocaleKeys.work_locations_delete_unused)
              : ctx.tr(
                  LocaleKeys.work_locations_delete_used,
                  namedArgs: {
                    'employees': LocaleKeys.work_locations_employees.plural(
                      used,
                    ),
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
              ctx.tr(LocaleKeys.company_settings_delete),
              style: AppText.link.copyWith(color: Appcolors.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await _repo.delete(l.id);
      await _load(silent: true);
    } catch (e) {
      debugPrint('DELETE WORK LOCATION ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mapError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      showBack: true,
      onRefresh: () => _load(silent: true),
      children: _content(),
    );
  }

  List<Widget> _content() {
    if (_loading && _locations.isEmpty) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 64.h),
          child: const Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }
    if (_error != null && _locations.isEmpty) {
      return [
        ErrorBanner(message: _error!),
        TextButton(
          onPressed: _load,
          child: Text(context.tr(LocaleKeys.common_retry), style: AppText.link),
        ),
      ];
    }

    return [
      Text(context.tr(LocaleKeys.work_locations_title), style: AppText.h1),
      SizedBox(height: 4.h),
      Text(
        context.tr(LocaleKeys.work_locations_subtitle),
        style: AppText.secondary,
      ),
      SizedBox(height: 16.h),
      Sharedboutton(
        text: context.tr(LocaleKeys.work_locations_add),
        color: Appcolors.orange,
        width: double.infinity,
        height: 52.h,
        fontsize: 16.sp,
        onTap: () => _openSheet(),
      ),
      if (_error != null) ...[
        SizedBox(height: 12.h),
        ErrorBanner(message: _error!),
      ],
      SizedBox(height: 16.h),
      if (_locations.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: 32.h),
          child: Center(
            child: Text(
              context.tr(LocaleKeys.work_locations_empty),
              textAlign: TextAlign.center,
              style: AppText.secondary,
            ),
          ),
        )
      else
        for (final l in _locations) ...[_item(l), SizedBox(height: 8.h)],
    ];
  }

  Widget _item(WorkLocation l) {
    final radius = BorderRadius.circular(14.r);
    final used = _counts[l.id] ?? 0;
    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => _openSheet(existing: l),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          child: Row(
            children: [
              const Icon(Icons.place_outlined, color: Appcolors.orange),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.name, style: AppText.bodyBold),
                    Text(
                      '${l.lat.toStringAsFixed(6)}, ${l.lng.toStringAsFixed(6)}',
                      style: AppText.caption,
                    ),
                    Text(
                      '${context.tr(LocaleKeys.work_locations_radius_value, namedArgs: {'radius': '${l.radiusM}'})} · ${LocaleKeys.work_locations_employees.plural(used)}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr(LocaleKeys.company_settings_delete),
                icon: const Icon(Icons.delete_outline, color: Appcolors.error),
                onPressed: () => _delete(l),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Add or edit one work location.
class _LocationSheet extends StatefulWidget {
  const _LocationSheet({required this.repo, this.existing});

  final WorkLocationsRepository repo;
  final WorkLocation? existing;

  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> {
  final _name = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _radius = TextEditingController(text: '200');

  bool _locating = false;
  bool _saving = false;
  String? _error;
  String? _note;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _name.text = e.name;
      _lat.text = e.lat.toStringAsFixed(6);
      _lng.text = e.lng.toStringAsFixed(6);
      _radius.text = '${e.radiusM}';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _lat.dispose();
    _lng.dispose();
    _radius.dispose();
    super.dispose();
  }

  /// Accepts a comma as the decimal point and Arabic digits.
  double? _parse(TextEditingController c) {
    final t = westernDigits(c.text.trim()).replaceAll(',', '.');
    return t.isEmpty ? null : double.tryParse(t);
  }

  bool get _looksValid {
    final lat = _parse(_lat);
    final lng = _parse(_lng);
    return lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180;
  }

  Future<void> _useMyLocation() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _error = null;
      _note = null;
    });
    try {
      final pos = await fetchCurrentPosition();
      if (!mounted) return;
      setState(() {
        _lat.text = pos.latitude.toStringAsFixed(6);
        _lng.text = pos.longitude.toStringAsFixed(6);
        _note = context.tr(
          LocaleKeys.office_accuracy,
          namedArgs: {'meters': '${pos.accuracy.round()}'},
        );
      });
    } on LocationFetchException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = context.tr(switch (e.problem) {
          LocationProblem.servicesOff =>
            LocaleKeys.attendance_check_in_gps_disabled,
          LocationProblem.denied =>
            LocaleKeys.attendance_check_in_permission_required,
          LocationProblem.deniedForever =>
            LocaleKeys.attendance_check_in_permission_blocked,
          LocationProblem.failed =>
            LocaleKeys.attendance_check_in_location_unavailable,
        });
      });
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openMap() async {
    final lat = _parse(_lat);
    final lng = _parse(_lng);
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

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final name = _name.text.trim();
    final lat = _parse(_lat);
    final lng = _parse(_lng);
    final radius = int.tryParse(westernDigits(_radius.text.trim()));

    String? problem;
    if (name.isEmpty) {
      problem = context.tr(LocaleKeys.work_locations_name_required);
    } else if (lat == null || lng == null) {
      problem = context.tr(LocaleKeys.work_locations_coords_required);
    } else if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      problem = context.tr(LocaleKeys.office_invalid_coordinates);
    } else if (radius == null || radius < 20 || radius > 5000) {
      problem = context.tr(LocaleKeys.settings_radius_range);
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final latV = double.parse(lat!.toStringAsFixed(6));
      final lngV = double.parse(lng!.toStringAsFixed(6));
      final e = widget.existing;
      if (e == null) {
        await widget.repo.add(
          name: name,
          lat: latV,
          lng: lngV,
          radiusM: radius!,
        );
      } else {
        await widget.repo.update(
          e.id,
          name: name,
          lat: latV,
          lng: lngV,
          radiusM: radius!,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('SAVE WORK LOCATION ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() {
        _error = (e is PostgrestException && e.code == '23505')
            ? context.tr(LocaleKeys.work_locations_duplicate)
            : mapError(e);
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool decimal = true,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.caption),
      SizedBox(height: 4.h),
      SharedTextFeild(
        controller: controller,
        hintText: label,
        textcolor: Appcolors.black,
        keyboardType: TextInputType.numberWithOptions(
          decimal: decimal,
          signed: decimal,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            RegExp(decimal ? r'[0-9\u0660-\u0669.,\-]' : r'[0-9\u0660-\u0669]'),
          ),
        ],
        onChanged: (_) => setState(() {}), // refreshes the "Open on map" button
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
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
              context.tr(
                editing
                    ? LocaleKeys.work_locations_edit_title
                    : LocaleKeys.work_locations_add_title,
              ),
              style: AppText.title,
            ),
            SizedBox(height: 16.h),
            SharedTextFeild(
              controller: _name,
              hintText: context.tr(LocaleKeys.work_locations_name_hint),
              textcolor: Appcolors.black,
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: 12.h),
            Sharedboutton(
              text: context.tr(LocaleKeys.office_use_my_location),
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
            if (_note != null) ...[
              SizedBox(height: 6.h),
              Text(_note!, style: AppText.caption),
            ],
            SizedBox(height: 12.h),
            _field(context.tr(LocaleKeys.office_latitude), _lat),
            SizedBox(height: 8.h),
            _field(context.tr(LocaleKeys.office_longitude), _lng),
            SizedBox(height: 8.h),
            _field(
              context.tr(LocaleKeys.office_radius),
              _radius,
              decimal: false,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _looksValid ? _openMap : null,
                icon: Icon(
                  Icons.map_outlined,
                  size: 18.sp,
                  color: Appcolors.orange,
                ),
                label: Text(
                  context.tr(LocaleKeys.office_open_map),
                  style: AppText.link,
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Sharedboutton(
              text: context.tr(LocaleKeys.settings_save_short),
              color: Appcolors.orange,
              width: double.infinity,
              height: 52.h,
              fontsize: 16.sp,
              isLoading: _saving,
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
