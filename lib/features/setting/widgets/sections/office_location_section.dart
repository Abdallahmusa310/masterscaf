import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/features/setting/widgets/sections/office_gps.dart';
import 'package:masterscaf/features/setting/widgets/sections/settings_card.dart';
import 'package:masterscaf/features/setting/widgets/sections/settings_fields.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:url_launcher/url_launcher.dart';

/// Company location (GPS fill, manual coordinates, radius).
/// The screen owns the controllers because it validates and saves them.
class OfficeLocationSection extends StatefulWidget {
  const OfficeLocationSection({
    super.key,
    required this.lat,
    required this.lng,
    required this.radius,
  });

  final TextEditingController lat;
  final TextEditingController lng;
  final TextEditingController radius;

  @override
  State<OfficeLocationSection> createState() => _OfficeLocationSectionState();
}

class _OfficeLocationSectionState extends State<OfficeLocationSection> {
  bool _locating = false;
  String? _error;
  String? _note;

  bool get _looksValid {
    final lat = parseCoord(widget.lat.text);
    final lng = parseCoord(widget.lng.text);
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
      final fix = await readOfficeFix();
      if (!mounted) return;
      setState(() {
        widget.lat.text = fix.lat.toStringAsFixed(6);
        widget.lng.text = fix.lng.toStringAsFixed(6);
        _note = context.tr(
          LocaleKeys.settings_accuracy,
          namedArgs: {'meters': '${fix.accuracy}'},
        );
      });
    } on OfficeGpsException catch (e) {
      if (mounted) setState(() => _error = context.tr(e.messageKey));
    } catch (e) {
      debugPrint('OFFICE LOCATION ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(
        () => _error = context.tr(
          LocaleKeys.attendance_check_in_location_unavailable,
        ),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openOnMap() async {
    final lat = parseCoord(widget.lat.text);
    final lng = parseCoord(widget.lng.text);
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

  void _clear() {
    setState(() {
      widget.lat.clear();
      widget.lng.clear();
      _error = null;
      _note = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final notSet =
        widget.lat.text.trim().isEmpty && widget.lng.text.trim().isEmpty;
    void refresh() => setState(() {}); // updates the "Open on map" button

    return SettingsCard(
      title: context.tr(LocaleKeys.settings_office_title),
      children: [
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
        if (_note != null) ...[
          SizedBox(height: 6.h),
          Text(_note!, style: AppText.caption),
        ],
        if (_error != null) ...[
          SizedBox(height: 8.h),
          ErrorBanner(message: _error!),
        ],
        SizedBox(height: 12.h),
        SettingsCoordField(
          label: context.tr(LocaleKeys.settings_latitude),
          controller: widget.lat,
          onChanged: refresh,
        ),
        SizedBox(height: 8.h),
        SettingsCoordField(
          label: context.tr(LocaleKeys.settings_longitude),
          controller: widget.lng,
          onChanged: refresh,
        ),
        SizedBox(height: 8.h),
        SettingsNumberField(
          label: context.tr(LocaleKeys.settings_radius),
          controller: widget.radius,
        ),
        SizedBox(height: 8.h),
        if (notSet)
          Text(
            context.tr(LocaleKeys.settings_office_not_set),
            style: AppText.caption,
          ),
        Wrap(
          spacing: 8.w,
          children: [
            TextButton.icon(
              onPressed: _looksValid ? _openOnMap : null,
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
              onPressed: _clear,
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
      ],
    );
  }
}
