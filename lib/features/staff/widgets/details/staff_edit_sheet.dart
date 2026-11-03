import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/core/widgets/shared_dropdown_field.dart';
import 'package:masterscaf/features/auth/data/department_field.dart';
import 'package:masterscaf/features/staff/data/staff_member.dart';
import 'package:masterscaf/features/staff/data/staff_repository.dart';

/// Opens the edit sheet (employee id + department).
/// Returns true if the details were saved.
Future<bool> showStaffEditSheet(
  BuildContext context, {
  required StaffMember member,
  required StaffRepository repo,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Appcolors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (_) => _EditSheet(member: member, repo: repo),
  );
  return saved == true;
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
