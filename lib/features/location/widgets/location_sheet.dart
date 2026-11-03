import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/coords.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/features/location/current_location.dart';
import 'package:masterscaf/features/location/widgets/location_fields.dart';
import 'package:masterscaf/features/location/work_location.dart';
import 'package:masterscaf/features/location/work_locations_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the add / edit sheet. Returns true if a location was saved.
Future<bool> showLocationSheet(
  BuildContext context, {
  required WorkLocationsRepository repo,
  WorkLocation? existing,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Appcolors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (_) => _LocationSheet(repo: repo, existing: existing),
  );
  return saved == true;
}

/// Translation key that explains a GPS / permission problem.
String _problemKey(LocationProblem p) => switch (p) {
  LocationProblem.servicesOff => LocaleKeys.attendance_check_in_gps_disabled,
  LocationProblem.denied => LocaleKeys.attendance_check_in_permission_required,
  LocationProblem.deniedForever =>
    LocaleKeys.attendance_check_in_permission_blocked,
  LocationProblem.failed => LocaleKeys.attendance_check_in_location_unavailable,
};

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
      if (mounted) setState(() => _error = context.tr(_problemKey(e.problem)));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openMap() async {
    final lat = parseCoord(_lat.text);
    final lng = parseCoord(_lng.text);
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
    final lat = parseCoord(_lat.text);
    final lng = parseCoord(_lng.text);
    final radius = int.tryParse(westernDigits(_radius.text.trim()));

    String? problem;
    if (name.isEmpty) {
      problem = context.tr(LocaleKeys.work_locations_name_required);
    } else if (lat == null || lng == null) {
      problem = context.tr(LocaleKeys.work_locations_coords_required);
    } else if (!validCoords(lat, lng)) {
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

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    void refresh() => setState(() {}); // updates the "Open on map" button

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
            LocationNumberField(
              label: context.tr(LocaleKeys.office_latitude),
              controller: _lat,
              onChanged: refresh,
            ),
            SizedBox(height: 8.h),
            LocationNumberField(
              label: context.tr(LocaleKeys.office_longitude),
              controller: _lng,
              onChanged: refresh,
            ),
            SizedBox(height: 8.h),
            LocationNumberField(
              label: context.tr(LocaleKeys.office_radius),
              controller: _radius,
              decimal: false,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed:
                    validCoords(parseCoord(_lat.text), parseCoord(_lng.text))
                    ? _openMap
                    : null,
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
