import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/data/auth_session.dart';
import 'package:masterscaf/features/location/work_location.dart';
import 'package:masterscaf/features/location/work_locations_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Inside the employee details page, HR only (the card hides itself for everyone else).
/// Shows where the employee's attendance is compared and lets HR change it:
/// the company location from Settings, or one of the work locations.
/// The database enforces who may change it; this card is only the convenience.
class EmployeeWorkLocationSection extends StatefulWidget {
  const EmployeeWorkLocationSection({super.key, required this.employeeId});

  final String employeeId;

  @override
  State<EmployeeWorkLocationSection> createState() =>
      _EmployeeWorkLocationSectionState();
}

/// Wraps the choice so "company location" (null id) is different from "sheet dismissed".
class _Choice {
  const _Choice(this.locationId);

  final String? locationId;
}

class _EmployeeWorkLocationSectionState
    extends State<EmployeeWorkLocationSection> {
  final _repo = WorkLocationsRepository();

  List<WorkLocation> _locations = [];
  String? _assignedId;

  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _isHr => AuthSession.instance.role == AppRole.hr;

  @override
  void initState() {
    super.initState();
    if (_isHr) {
      _load();
    } else {
      _loading = false;
    }
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final locations = await _repo.fetchAll();
      final assigned = await _repo.assignedLocationId(widget.employeeId);
      if (!mounted) return;
      setState(() {
        _locations = locations;
        _assignedId = assigned;
        _error = null;
      });
    } catch (e) {
      debugPrint('EMPLOYEE WORK LOCATION ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _currentName {
    for (final l in _locations) {
      if (l.id == _assignedId) return l.name;
    }
    return context.tr(LocaleKeys.employee_work_location_company);
  }

  Future<void> _choose() async {
    final choice = await showModalBottomSheet<_Choice>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ctx.tr(LocaleKeys.employee_work_location_choose),
                style: AppText.title,
              ),
              SizedBox(height: 8.h),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _option(
                      ctx,
                      title: ctx.tr(LocaleKeys.employee_work_location_company),
                      subtitle: ctx.tr(
                        LocaleKeys.employee_work_location_company_hint,
                      ),
                      selected: _assignedId == null,
                      choice: const _Choice(null),
                    ),
                    for (final l in _locations)
                      _option(
                        ctx,
                        title: l.name,
                        subtitle: ctx.tr(
                          LocaleKeys.work_locations_radius_value,
                          namedArgs: {'radius': '${l.radiusM}'},
                        ),
                        selected: _assignedId == l.id,
                        choice: _Choice(l.id),
                      ),
                  ],
                ),
              ),
              if (_locations.isEmpty) ...[
                SizedBox(height: 8.h),
                Text(
                  ctx.tr(LocaleKeys.employee_work_location_add_hint),
                  style: AppText.caption,
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice.locationId == _assignedId) return;
    await _apply(choice.locationId);
  }

  Widget _option(
    BuildContext ctx, {
    required String title,
    required String subtitle,
    required bool selected,
    required _Choice choice,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected ? Appcolors.orange : Appcolors.hint,
      ),
      title: Text(title, style: AppText.bodyBold),
      subtitle: Text(subtitle, style: AppText.caption),
      onTap: () => Navigator.pop(ctx, choice),
    );
  }

  Future<void> _apply(String? locationId) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _repo.assign(widget.employeeId, locationId);
      await _load(quiet: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr(LocaleKeys.employee_work_location_updated)),
        ),
      );
    } catch (e) {
      debugPrint('ASSIGN WORK LOCATION ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isHr) return const SizedBox.shrink();

    if (_loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: const Center(
          child: CircularProgressIndicator(color: Appcolors.orange),
        ),
      );
    }
    if (_locations.isEmpty && _error != null) {
      return Column(
        children: [
          ErrorBanner(message: _error!),
          TextButton(
            onPressed: _load,
            child: Text(
              context.tr(LocaleKeys.common_retry),
              style: AppText.link,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Appcolors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.place_outlined, color: Appcolors.orange),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(LocaleKeys.employee_work_location_title),
                      style: AppText.caption,
                    ),
                    Text(_currentName, style: AppText.bodyBold),
                  ],
                ),
              ),
              TextButton(
                onPressed: _saving ? null : _choose,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Appcolors.orange,
                        ),
                      )
                    : Text(
                        context.tr(LocaleKeys.employee_work_location_change),
                        style: AppText.link,
                      ),
              ),
            ],
          ),
          if (_error != null) ...[
            SizedBox(height: 8.h),
            ErrorBanner(message: _error!),
          ],
        ],
      ),
    );
  }
}
