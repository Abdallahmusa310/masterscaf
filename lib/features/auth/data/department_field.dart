import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_dropdown_field.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Department {
  const Department({required this.id, required this.name});

  final String id;
  final String name;
}

Future<List<Department>> fetchDepartments() async {
  final rows = await Supabase.instance.client
      .from('departments')
      .select('id, name')
      .order('name');
  return (rows as List)
      .map((r) => Department(id: r['id'] as String, name: r['name'] as String))
      .toList();
}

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
                child: Text('Retry', style: AppText.link),
              ),
            ],
          );
        }
        final departments = snapshot.data!;
        if (departments.isEmpty) {
          return Text(
            'No departments yet. Please contact HR.',
            style: AppText.secondary,
          );
        }
        return SharedDropdownField<String>(
          hintText: 'Department',
          items: [
            for (final d in departments)
              DropdownMenuItem(value: d.id, child: Text(d.name)),
          ],
          validator: (v) => v == null ? 'Select your department' : null,
          onChanged: widget.onChanged,
        );
      },
    );
  }
}
