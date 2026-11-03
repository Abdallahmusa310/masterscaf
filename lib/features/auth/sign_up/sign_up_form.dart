import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/validators.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/data/department_field.dart';
import 'package:masterscaf/features/auth/password_textfield.dart';

class SignUpForm extends StatefulWidget {
  const SignUpForm({super.key});

  @override
  State<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<SignUpForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = AuthRepository();

  String? _departmentId;
  bool _loading = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_departmentId == null) {
      setState(() {
        _error = context.tr(LocaleKeys.auth_select_department);
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });

    try {
      final res = await _auth.signUp(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        departmentId: _departmentId!,
      );

      if (!mounted) return;

      if (res.session == null) {
        setState(() {
          _info = context.tr(LocaleKeys.auth_confirm_email_message);
        });
      }
    } catch (e) {
      debugPrint('SIGN UP ERROR: ${e.runtimeType} -> $e');

      if (!mounted) return;

      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SharedTextFeild(
            controller: _nameController,
            hintText: context.tr(LocaleKeys.auth_full_name),
            textcolor: Appcolors.black,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            validator: Validators.fullName,
          ),
          SizedBox(height: 12.h),
          SharedTextFeild(
            controller: _emailController,
            hintText: context.tr(LocaleKeys.auth_work_email),
            textcolor: Appcolors.black,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
            validator: Validators.email,
          ),
          SizedBox(height: 12.h),
          DepartmentField(onChanged: (id) => _departmentId = id),
          SizedBox(height: 12.h),
          PasswordTextField(
            controller: _passwordController,
            validator: Validators.password,
            onFieldSubmitted: (_) => _submit(),
          ),
          SizedBox(height: 24.h),
          Sharedboutton(
            text: context.tr(LocaleKeys.auth_create_account),
            color: Appcolors.orange,
            width: double.infinity,
            height: 52.h,
            fontsize: 16.sp,
            isLoading: _loading,
            onTap: _submit,
          ),
          if (_error != null) ...[
            SizedBox(height: 14.h),
            ErrorBanner(message: _error!),
          ],
          if (_info != null) ...[
            SizedBox(height: 14.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                _info!,
                style: const TextStyle(color: Color(0xFF15803D)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
