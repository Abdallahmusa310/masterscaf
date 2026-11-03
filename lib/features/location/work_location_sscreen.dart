import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/app_page.dart';
import 'package:masterscaf/core/widgets/confirm_dialog.dart';
import 'package:masterscaf/features/location/widgets/location_sheet.dart';
import 'package:masterscaf/features/location/widgets/work_location_tile.dart';
import 'package:masterscaf/features/location/work_location.dart';
import 'package:masterscaf/features/location/work_locations_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// HR: places where some employees work (a branch, a site, a client's place).
/// Employees without a work location are compared with the company location
/// from Settings.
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
      // The counts only warn before a delete, so a failure must not break
      // the screen. Both requests run together.
      final countsFuture = _repo.employeeCounts().catchError((Object e) {
        debugPrint('WORK LOCATION COUNTS ERROR: ${e.runtimeType} -> $e');
        return _counts;
      });
      final locations = await _repo.fetchAll();
      final counts = await countsFuture;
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
    final saved = await showLocationSheet(
      context,
      repo: _repo,
      existing: existing,
    );
    if (saved && mounted) _load(silent: true);
  }

  Future<void> _delete(WorkLocation l) async {
    final used = _counts[l.id] ?? 0;
    final ok = await showConfirmDialog(
      context,
      title: context.tr(LocaleKeys.work_locations_delete_title),
      message: used == 0
          ? context.tr(LocaleKeys.work_locations_delete_unused)
          : context.tr(
              LocaleKeys.work_locations_delete_used,
              namedArgs: {
                'employees': LocaleKeys.work_locations_employees.plural(used),
              },
            ),
      confirmText: context.tr(LocaleKeys.company_settings_delete),
      destructive: true,
    );
    if (!ok || !mounted) return;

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
        for (final l in _locations) ...[
          WorkLocationTile(
            location: l,
            employees: _counts[l.id] ?? 0,
            onTap: () => _openSheet(existing: l),
            onDelete: () => _delete(l),
          ),
          SizedBox(height: 8.h),
        ],
    ];
  }
}
