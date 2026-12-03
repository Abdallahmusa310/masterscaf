import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_dropdown_field.dart';
import 'package:masterscaf/features/auth/data/departments_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

// The screens that import Department from here keep working.
export 'package:masterscaf/features/auth/data/departments_repository.dart'
    show Department;

Future<List<Department>> fetchDepartments() =>
    DepartmentsRepository().fetchAll();

class DepartmentField extends StatefulWidget {
  const DepartmentField({super.key, required this.onChanged});

  final ValueChanged<String?> onChanged;

  @override
  State<DepartmentField> createState() => _DepartmentFieldState();
}

class _DepartmentFieldState extends State<DepartmentField> {
  late Future<List<Department>> _future;

  @override
  void initState() {
    super.initState();
    _future = fetchDepartments();
  }

  void _retry() => setState(() => _future = fetchDepartments());

  @override
  Widget build(BuildContext context) {
    final selectError = context.tr(LocaleKeys.department_field_select_error);

    return FutureBuilder<List<Department>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 12.h),
            child: const LinearProgressIndicator(color: Appcolors.orange),
          );
        }
        if (snapshot.hasError) {
          return Row(
            children: [
              Expanded(
                child: Text(
                  mapError(snapshot.error!),
                  style: AppText.body.copyWith(color: Appcolors.error),
                ),
              ),
              TextButton(
                onPressed: _retry,
                child: Text(
                  context.tr(LocaleKeys.common_retry),
                  style: AppText.link,
                ),
              ),
            ],
          );
        }

        final departments = snapshot.data!;
        if (departments.isEmpty) {
          return Text(
            context.tr(LocaleKeys.department_field_empty),
            style: AppText.secondary,
          );
        }
        return SharedDropdownField<String>(
          hintText: context.tr(LocaleKeys.profile_department),
          items: [
            for (final d in departments)
              DropdownMenuItem(value: d.id, child: Text(d.displayName)),
          ],
          validator: (v) => v == null ? selectError : null,
          onChanged: widget.onChanged,
        );
      },
    );
  }
}
