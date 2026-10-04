// lib/features/auth/widgets/department_field.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/validators.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';
import 'package:masterscaf/core/widgets/shared_dropdown_field.dart';
import 'package:masterscaf/features/auth/data/departments_repository.dart';

class DepartmentField extends StatefulWidget {
  const DepartmentField({super.key, required this.onChanged});

  final ValueChanged<String?> onChanged; // department id

  @override
  State<DepartmentField> createState() => _DepartmentFieldState();
}

class _DepartmentFieldState extends State<DepartmentField> {
  final _repository = DepartmentsRepository();

  bool _loading = true;
  bool _failed = false;
  List<Department> _departments = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final result = await _repository.fetchAll();
      if (!mounted) return;
      setState(() {
        _departments = result;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Widget? _statusMessage() {
    final style = const TextStyle().appFont.copyWith(
      fontSize: 12.sp,
      color: Appcolors.error,
    );

    if (_failed) {
      return Row(
        children: [
          Expanded(child: Text('Could not load departments.', style: style)),
          TextButton(
            onPressed: _load,
            child: Text(
              'Retry',
              style: style.copyWith(
                color: Appcolors.orange,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    }
    if (!_loading && _departments.isEmpty) {
      return Text(
        'No departments available yet. Please contact HR.',
        style: style,
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final canPick = !_loading && _departments.isNotEmpty;
    final message = _statusMessage();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SharedDropdownField<String>(
          hintText: _loading ? 'Loading departments...' : 'Department',
          items: [
            for (final d in _departments)
              DropdownMenuItem<String>(value: d.id, child: Text(d.name)),
          ],
          onChanged: canPick ? widget.onChanged : null,
          validator: Validators.requiredSelection,
        ),
        if (message != null) ...[SizedBox(height: 6.h), message],
      ],
    );
  }
}
