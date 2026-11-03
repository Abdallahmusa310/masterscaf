import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/features/setting/data/settings_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Bottom sheet to add a holiday. Pops `true` when one was added.
class HolidaySheet extends StatefulWidget {
  const HolidaySheet({super.key, required this.repo});

  final SettingsRepository repo;

  @override
  State<HolidaySheet> createState() => _HolidaySheetState();
}

class _HolidaySheetState extends State<HolidaySheet> {
  final _name = TextEditingController();
  DateTime? _date;

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (_date == null) {
      setState(
        () => _error = context.tr(LocaleKeys.settings_select_date_error),
      );
      return;
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = context.tr(LocaleKeys.settings_name_required));
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repo.addHoliday(_date!, _name.text);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('ADD HOLIDAY ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() {
        _error = (e is PostgrestException && e.code == '23505')
            ? context.tr(LocaleKeys.settings_duplicate)
            : mapError(e);
      });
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
            Text(
              context.tr(LocaleKeys.settings_add_holiday),
              style: AppText.title,
            ),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: _date == null
                  ? context.tr(LocaleKeys.leave_new_select_date)
                  : westernDigits(DateFormat('EEE, d MMM yyyy').format(_date!)),
              color: Appcolors.white,
              bordercolor: Appcolors.border,
              colortext: _date == null ? Appcolors.hint : Appcolors.black,
              height: 48.h,
              fontsize: 14.sp,
              onTap: _pickDate,
            ),
            SizedBox(height: 12.h),
            SharedTextFeild(
              controller: _name,
              hintText: context.tr(LocaleKeys.settings_holiday_name),
              textcolor: Appcolors.black,
              textInputAction: TextInputAction.done,
            ),
            SizedBox(height: 16.h),
            Sharedboutton(
              text: context.tr(LocaleKeys.settings_add_holiday),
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
