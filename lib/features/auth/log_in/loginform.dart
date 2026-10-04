import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/appfont_extntion.dart';
import 'package:masterscaf/core/widgets/shared_boutton.dart';
import 'package:masterscaf/core/widgets/shared_textfield.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/password_textfield%20.dart'; // after renaming the file

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = AuthRepository();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    // UX validation only. Real security is enforced by the backend.
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }
    if (!email.contains('@')) {
      setState(() => _error = 'Enter a valid email.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final role = await _auth.signIn(email: email, password: password);
      if (!mounted) return;
      _onSignedIn(role);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSignedIn(AppRole role) {
    // TODO (next step): context.go(...) by role once the router redirect exists.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Signed in as ${role.name}')));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SharedTextFeild(
          controller: _emailController,
          hintText: 'Email',
          textcolor: Appcolors.black,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
        ),
        SizedBox(height: 12.h),
        PasswordTextField(
          controller: _passwordController,
          onFieldSubmitted: (_) => _submit(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {}, // TODO: forgot password (Week 2)
            child: Text(
              'Forgot password?',
              style: const TextStyle().appFont.copyWith(
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                color: Appcolors.orange,
              ),
            ),
          ),
        ),
        SizedBox(height: 4.h),
        Sharedboutton(
          text: 'Login',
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
    );
  }
}
