import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/staff/data/staff_member.dart';
import 'package:masterscaf/features/staff/data/staff_repository.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  static const _disabledFilter = '__disabled__';

  final _repo = StaffRepository();

  List<StaffMember> _staff = [];
  bool _loading = true;
  String? _error;

  String _query = '';
  String? _filter; // null = all, department name, or _disabledFilter

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.fetchStaff();
      if (!mounted) return;
      setState(() => _staff = list);
    } catch (e) {
      debugPrint('STAFF ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> get _departments {
    final names =
        _staff.map((m) => m.departmentName).whereType<String>().toSet().toList()
          ..sort();
    return names;
  }

  /// Search matches the name or the Employee ID only (not the email).
  List<StaffMember> get _visible {
    final q = _query.trim().toLowerCase();
    return _staff.where((m) {
      final matchesFilter = switch (_filter) {
        null => true,
        _disabledFilter => m.isDisabled,
        final dept => m.departmentName == dept,
      };
      final matchesQuery =
          q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          (m.employeeCode ?? '').toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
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
          slivers: [const SharedSliverAppBar(showBack: false), ..._body()],
        ),
      ),
    );
  }

  List<Widget> _body() {
    if (_loading) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ErrorBanner(message: _error!),
                TextButton(
                  onPressed: _load,
                  child: Text('common.retry'.tr(), style: AppText.link),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    final visible = _visible;
    return [
      SliverPadding(
        padding: EdgeInsets.all(16.w),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            SharedTextFeild(
              hintText: 'staff_list.search_hint'.tr(),
              textcolor: Appcolors.black,
              prefix: const Icon(Icons.search, color: Appcolors.hint),
              onChanged: (v) => setState(() => _query = v),
            ),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 8.w,
              children: [
                _chip('staff_list.all'.tr(), null),
                for (final d in _departments) _chip(d, d),
                if (_staff.any((m) => m.isDisabled))
                  _chip('staff_details.disabled'.tr(), _disabledFilter),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              'staff_list.count'.tr(
                namedArgs: {
                  'visible': visible.length.toString(),
                  'total': _staff.length.toString(),
                },
              ),
              style: AppText.caption,
            ),
            SizedBox(height: 8.h),
            if (visible.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 32.h),
                child: Center(
                  child: Text(
                    'staff_list.empty'.tr(),
                    style: AppText.secondary,
                  ),
                ),
              )
            else
              for (final m in visible) ...[_item(m), SizedBox(height: 8.h)],
          ]),
        ),
      ),
    ];
  }

  Widget _chip(String label, String? value) => ChoiceChip(
    label: Text(label, style: AppText.badge),
    selected: _filter == value,
    showCheckmark: false,
    backgroundColor: Appcolors.white,
    selectedColor: Appcolors.orange.withValues(alpha: 0.25),
    side: const BorderSide(color: Appcolors.border),
    onSelected: (_) => setState(() => _filter = value),
  );

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  Widget _item(StaffMember m) {
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => context.push('${AppConstants.hrStaff}/${m.id}'),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18.r,
                backgroundColor: Appcolors.black,
                child: Text(
                  _initials(m.name),
                  style: AppText.badge.copyWith(color: Appcolors.orange),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.name, style: AppText.bodyBold),
                    Text(
                      'staff_list.item_subtitle'.tr(
                        namedArgs: {
                          'employee_id':
                              m.employeeCode ?? 'staff_list.no_id'.tr(),
                          'department':
                              m.departmentName ??
                              'staff_list.no_department'.tr(),
                        },
                      ),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              if (m.isDisabled)
                StatusBadge(
                  info: StatusInfo(
                    'staff_details.disabled'.tr(),
                    Appcolors.errorBg,
                    Appcolors.errorFg,
                  ),
                )
              else if (m.isHr)
                StatusBadge(
                  info: StatusInfo(
                    'profile.role_hr'.tr(),
                    Appcolors.infoBg,
                    Appcolors.infoFg,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
