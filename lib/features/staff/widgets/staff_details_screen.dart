// lib/features/staff/widgets/staff_details_screen.dart
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/Sharedboutton.dart';
import 'package:masterscaf/core/widgets/SharedTextFeild.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/core/widgets/shared_dropdown_field.dart';
import 'package:masterscaf/features/attendance/data/attendance_format.dart';
import 'package:masterscaf/features/attendance/widgets/monthly_attendance_list.dart';
import 'package:masterscaf/features/auth/data/department_field.dart';
import 'package:masterscaf/features/leave/widgets/employee_leave_section.dart';
import 'package:masterscaf/features/location/employee_work_locationsection.dart';
import 'package:masterscaf/features/rating/widgets/employee_rating_section.dart';
import 'package:masterscaf/features/staff/data/staff_member.dart';
import 'package:masterscaf/features/staff/data/staff_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One employee: details + rating + leave + attendance history.
/// [canManage] (HR only) shows the edit / disable actions. Managers see read-only data.
/// [basePath] is where this screen lives, used to open a record's details.
class StaffDetailsScreen extends StatefulWidget {
  const StaffDetailsScreen({
    super.key,
    required this.employeeId,
    required this.basePath,
    this.canManage = false,
  });

  final String employeeId;
  final String basePath;
  final bool canManage;

  @override
  State<StaffDetailsScreen> createState() => _StaffDetailsScreenState();
}

class _StaffDetailsScreenState extends State<StaffDetailsScreen> {
  final _repo = StaffRepository();

  StaffMember? _member;
  bool _loading = true;
  String? _error;
  bool _busy = false;

  bool get _isSelf =>
      Supabase.instance.client.auth.currentUser?.id == widget.employeeId;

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
      final m = await _repo.fetchOne(widget.employeeId);
      if (!mounted) return;
      setState(() => _member = m);
    } catch (e) {
      debugPrint('STAFF DETAILS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => _EditSheet(member: _member!, repo: _repo),
    );
    if (saved == true) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('staff_details.updated'.tr())));
      }
    }
  }

  Future<void> _toggleStatus() async {
    final m = _member!;
    final disabling = !m.isDisabled;
    if (disabling) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('staff_details.disable_title'.tr(), style: AppText.title),
          content: Text(
            'staff_details.disable_message'.tr(namedArgs: {'name': m.name}),
            style: AppText.body,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('common.cancel'.tr(), style: AppText.link),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'staff_details.disable'.tr(),
                style: AppText.link.copyWith(color: Appcolors.error),
              ),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busy = true);
    try {
      await _repo.setStatus(m.id, disabling ? 'disabled' : 'active');
      await _load();
    } catch (e) {
      debugPrint('STATUS ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mapError(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [const SharedSliverAppBar(showBack: true), ..._body()],
        ),
      ),
    );
  }

  List<Widget> _body() {
    if (_loading && _member == null) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }
    if (_error != null && _member == null) {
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

    final m = _member!;
    return [
      SliverPadding(
        padding: EdgeInsets.all(20.w),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            Center(
              child: CircleAvatar(
                radius: 36.r,
                backgroundColor: Appcolors.black,
                child: Text(
                  _initials(m.name),
                  style: AppText.h2.copyWith(color: Appcolors.orange),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Center(child: Text(m.name, style: AppText.h2)),
            SizedBox(height: 6.h),
            Center(
              child: Wrap(
                spacing: 8.w,
                children: [
                  StatusBadge(
                    info: m.isHr
                        ? StatusInfo(
                            'profile.role_hr'.tr(),
                            Appcolors.infoBg,
                            Appcolors.infoFg,
                          )
                        : StatusInfo(
                            'profile.role_employee'.tr(),
                            Appcolors.neutralBg,
                            Appcolors.textSecondary,
                          ),
                  ),
                  StatusBadge(
                    info: m.isDisabled
                        ? StatusInfo(
                            'staff_details.disabled'.tr(),
                            Appcolors.errorBg,
                            Appcolors.errorFg,
                          )
                        : StatusInfo(
                            'staff_details.active'.tr(),
                            Appcolors.successBg,
                            Appcolors.successFg,
                          ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20.h),
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Appcolors.white,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Column(
                children: [
                  _row(
                    'profile.employee_id'.tr(),
                    m.employeeCode ?? 'profile.not_assigned'.tr(),
                  ),
                  _row('profile.email'.tr(), m.email),
                  _row('profile.department'.tr(), m.departmentName ?? '—'),
                ],
              ),
            ),
            if (widget.canManage) ...[
              SizedBox(height: 16.h),
              Sharedboutton(
                text: 'staff_details.edit_details'.tr(),
                color: Appcolors.white,
                bordercolor: Appcolors.border,
                colortext: Appcolors.black,
                width: double.infinity,
                height: 48.h,
                fontsize: 15.sp,
                onTap: _busy ? null : _edit,
              ),
              if (!_isSelf) ...[
                SizedBox(height: 10.h),
                Sharedboutton(
                  text: m.isDisabled
                      ? 'staff_details.enable_account'.tr()
                      : 'staff_details.disable_account'.tr(),
                  color: Appcolors.white,
                  bordercolor: m.isDisabled
                      ? Appcolors.border
                      : Appcolors.error,
                  colortext: m.isDisabled ? Appcolors.black : Appcolors.error,
                  width: double.infinity,
                  height: 48.h,
                  fontsize: 15.sp,
                  isLoading: _busy,
                  loaderColor: Appcolors.orange,
                  onTap: _toggleStatus,
                ),
              ],
            ],

            // Rating: the department manager rates; HR and others read only.
            if (!_isSelf) ...[
              SizedBox(height: 24.h),
              Text('staff_details.rating'.tr(), style: AppText.title),
              SizedBox(height: 8.h),
              EmployeeRatingSection(employeeId: widget.employeeId),
              SizedBox(height: 12.h),
              EmployeeWorkLocationSection(employeeId: widget.employeeId),
            ],

            // Leave: remaining balance + all requests (dates, days, status, details).
            SizedBox(height: 24.h),
            Text('staff_details.leave'.tr(), style: AppText.title),
            SizedBox(height: 8.h),
            EmployeeLeaveSection(
              employeeId: widget.employeeId,
              onOpen: (r) => context.push(
                '${widget.basePath}/${widget.employeeId}/leave/${r.id}',
              ),
            ),

            SizedBox(height: 24.h),
            Text('staff_details.attendance'.tr(), style: AppText.title),
            SizedBox(height: 4.h),
            MonthlyAttendanceList(
              employeeId: widget.employeeId,
              onOpen: (r) => context.push(
                '${widget.basePath}/${widget.employeeId}/attendance/${r.id}',
              ),
            ),
          ]),
        ),
      ),
    ];
  }

  Widget _row(String label, String value) => Padding(
    padding: EdgeInsets.symmetric(vertical: 6.h),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppText.secondary),
        SizedBox(width: 12.w),
        Flexible(
          child: Text(value, textAlign: TextAlign.end, style: AppText.bodyBold),
        ),
      ],
    ),
  );
}

class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.member, required this.repo});

  final StaffMember member;
  final StaffRepository repo;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final TextEditingController _code = TextEditingController(
    text: widget.member.employeeCode ?? '',
  );
  late String? _departmentId = widget.member.departmentId;
  late final Future<List<Department>> _departments = fetchDepartments();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repo.updateDetails(
        widget.member.id,
        employeeCode: _code.text,
        departmentId: _departmentId,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('EDIT STAFF ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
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
            Text('staff_details.edit_details'.tr(), style: AppText.title),
            SizedBox(height: 16.h),
            SharedTextFeild(
              controller: _code,
              hintText: 'profile.employee_id'.tr(),
              textcolor: Appcolors.black,
              autocorrect: false,
              textInputAction: TextInputAction.done,
            ),
            SizedBox(height: 12.h),
            FutureBuilder<List<Department>>(
              future: _departments,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator(color: Appcolors.orange);
                }
                if (snapshot.hasError) {
                  return Text(
                    mapError(snapshot.error!),
                    style: AppText.body.copyWith(color: Appcolors.error),
                  );
                }
                final list = snapshot.data!;
                return SharedDropdownField<String>(
                  hintText: 'profile.department'.tr(),
                  initialValue: list.any((d) => d.id == _departmentId)
                      ? _departmentId
                      : null,
                  items: [
                    for (final d in list)
                      DropdownMenuItem(value: d.id, child: Text(d.name)),
                  ],
                  onChanged: (v) => _departmentId = v,
                );
              },
            ),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: 'staff_details.save'.tr(),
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
