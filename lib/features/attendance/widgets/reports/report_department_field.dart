import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_dropdown_field.dart';
import 'package:masterscaf/features/auth/data/department_field.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Department dropdown with an "All departments" first choice.
/// [onChanged] gets the department name, or null for all departments.
class ReportDepartmentField extends StatelessWidget {
  const ReportDepartmentField({
    super.key,
    required this.departments,
    required this.onChanged,
  });

  final Future<List<Department>> departments;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Department>>(
      future: departments,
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
          hintText: context.tr(LocaleKeys.reports_department),
          initialValue: '',
          items: [
            DropdownMenuItem(
              value: '',
              child: Text(context.tr(LocaleKeys.reports_all_departments)),
            ),
            for (final d in list)
              DropdownMenuItem(value: d.name, child: Text(d.name)),
          ],
          onChanged: (v) => onChanged(v == null || v.isEmpty ? null : v),
        );
      },
    );
  }
}
