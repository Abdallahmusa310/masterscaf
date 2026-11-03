import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/confirm_dialog.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/attendance/widgets/monthly_attendance_list.dart';
import 'package:masterscaf/features/leave/widgets/employee_leave_section.dart';
import 'package:masterscaf/features/location/employee_work_locationsection.dart';
import 'package:masterscaf/features/rating/widgets/employee_rating_section.dart';
import 'package:masterscaf/features/staff/data/staff_member.dart';
import 'package:masterscaf/features/staff/data/staff_repository.dart';
import 'package:masterscaf/features/staff/widgets/details/staff_actions.dart';
import 'package:masterscaf/features/staff/widgets/details/staff_edit_sheet.dart';
import 'package:masterscaf/features/staff/widgets/details/staff_header.dart';
import 'package:masterscaf/features/staff/widgets/details/staff_info_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One employee: details + rating + leave + attendance history.
/// [canManage] (HR only) shows the edit / disable actions. Managers see
/// read-only data. [basePath] is where this screen lives, used to open a
/// record's details.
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

  /// [silent] re-reads the employee without a spinner or an error screen
  /// (used after an action, when the old data is still on the screen).
  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final m = await _repo.fetchOne(widget.employeeId);
      if (!mounted) return;
      setState(() => _member = m);
    } catch (e) {
      debugPrint('STAFF DETAILS ERROR: ${e.runtimeType} -> $e');
      if (mounted && !silent) setState(() => _error = mapError(e));
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _edit() async {
    final saved = await showStaffEditSheet(
      context,
      member: _member!,
      repo: _repo,
    );
    if (!saved || !mounted) return;
    await _load(silent: true);
    if (mounted) _snack('staff_details.updated'.tr());
  }

  Future<void> _toggleStatus() async {
    if (_busy) return;
    final m = _member!;
    final disabling = !m.isDisabled;

    if (disabling) {
      final ok = await showConfirmDialog(
        context,
        title: 'staff_details.disable_title'.tr(),
        message: 'staff_details.disable_message'.tr(
          namedArgs: {'name': m.name},
        ),
        confirmText: 'staff_details.disable'.tr(),
        destructive: true,
      );
      if (!ok || !mounted) return;
    }

    setState(() => _busy = true);
    try {
      await _repo.setStatus(m.id, disabling ? 'disabled' : 'active');
      await _load(silent: true);
    } catch (e) {
      debugPrint('STATUS ERROR: ${e.runtimeType} -> $e');
      if (mounted) _snack(mapError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
        ),
      ];
    }

    final m = _member!;
    final id = widget.employeeId;
    final recordsPath = '${widget.basePath}/$id';

    return [
      SliverPadding(
        padding: EdgeInsets.all(20.w),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            StaffHeader(member: m),
            SizedBox(height: 20.h),
            StaffInfoCard(member: m),
            if (widget.canManage) ...[
              SizedBox(height: 16.h),
              StaffActions(
                member: m,
                busy: _busy,
                canToggleStatus: !_isSelf,
                onEdit: _edit,
                onToggleStatus: _toggleStatus,
              ),
            ],

            // Rating: the department manager rates; HR and others read only.
            if (!_isSelf) ...[
              ..._section(
                'staff_details.rating'.tr(),
                EmployeeRatingSection(employeeId: id),
              ),
              SizedBox(height: 12.h),
              EmployeeWorkLocationSection(employeeId: id),
            ],

            // Leave: remaining balance + all requests.
            ..._section(
              'staff_details.leave'.tr(),
              EmployeeLeaveSection(
                employeeId: id,
                onOpen: (r) => context.push('$recordsPath/leave/${r.id}'),
              ),
            ),

            ..._section(
              'staff_details.attendance'.tr(),
              MonthlyAttendanceList(
                employeeId: id,
                onOpen: (r) => context.push('$recordsPath/attendance/${r.id}'),
              ),
              gap: 4,
            ),
          ]),
        ),
      ),
    ];
  }

  /// A titled section: space above, title, small gap, then the content.
  List<Widget> _section(String title, Widget child, {double gap = 8}) => [
    SizedBox(height: 24.h),
    Text(title, style: AppText.title),
    SizedBox(height: gap.h),
    child,
  ];
}
