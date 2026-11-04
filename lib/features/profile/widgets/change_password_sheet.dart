import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/validators.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/features/profile/data/profile_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Opens the change-password sheet. Returns true if the password was changed.
Future<bool> showChangePasswordSheet(
  BuildContext context, {
  required ProfileRepository repo,
}) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Appcolors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (_) => _ChangePasswordSheet(repo: repo),
  );
  return changed == true;
}

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet({required this.repo});

  final ProfileRepository repo;

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repo.changePassword(_newController.text);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('CHANGE PASSWORD ERROR: ${e.runtimeType} -> $e');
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
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr(LocaleKeys.profile_change_password),
                style: AppText.title,
              ),
              SizedBox(height: 16.h),
              SharedTextFeild(
                controller: _newController,
                hintText: context.tr(LocaleKeys.profile_new_password),
                textcolor: Appcolors.black,
                obscureText: true,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                validator: Validators.password,
              ),
              SizedBox(height: 12.h),
              SharedTextFeild(
                controller: _confirmController,
                hintText: context.tr(LocaleKeys.profile_confirm_password),
                textcolor: Appcolors.black,
                obscureText: true,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: (v) => v == _newController.text
                    ? null
                    : context.tr(LocaleKeys.profile_passwords_mismatch),
              ),
              SizedBox(height: 16.h),
              Sharedboutton(
                text: context.tr(LocaleKeys.profile_update_password),
                color: Appcolors.orange,
                width: double.infinity,
                height: 52.h,
                fontsize: 16.sp,
                isLoading: _loading,
                onTap: _submit,
              ),
              if (_error != null) ...[
                SizedBox(height: 12.h),
                ErrorBanner(message: _error!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
