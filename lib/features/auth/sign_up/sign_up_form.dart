// lib/features/auth/widgets/sign_up_form.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/helper/validators.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/shared_boutton.dart';
import 'package:masterscaf/core/widgets/shared_textfield.dart';
import 'package:masterscaf/features/auth/data/department_field.dart';
import 'package:masterscaf/features/auth/password_textfield%20.dart';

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

  String? _departmentId;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    // TODO: replace with
    // await Supabase.instance.client.auth.signUp(
    //   email: _emailController.text.trim(),
    //   password: _passwordController.text,
    //   data: {'name': _nameController.text.trim(), 'department_id': _departmentId},
    // );
    // and map AuthException to a clear message.
    await Future<void>.delayed(const Duration(seconds: 1));
    if (!mounted) return;

    setState(() => _loading = false);
    context.go(AppConstants.homeScreen);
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
            hintText: 'Full name',
            textcolor: Appcolors.black,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            validator: Validators.fullName,
          ),
          SizedBox(height: 12.h),
          SharedTextFeild(
            controller: _emailController,
            hintText: 'Work email',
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
            text: 'Create account',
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
        ],
      ),
    );
  }
}
