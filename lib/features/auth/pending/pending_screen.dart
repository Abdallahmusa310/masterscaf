import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/Appcolors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/Sharedboutton.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/data/auth_session.dart';

class PendingScreen extends StatefulWidget {
  const PendingScreen({super.key});

  @override
  State<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends State<PendingScreen> {
  final _repo = AuthRepository();

  String? _status;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // If HR activated the account meanwhile, the router moves on by itself.
      await AuthSession.instance.refresh();
      final status = await _repo.fetchAccountStatus();
      if (!mounted) return;
      setState(() => _status = status);
    } catch (e) {
      debugPrint('PENDING ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  (String, String) get _texts => switch (_status) {
    'pending' => (
      'Waiting for HR approval',
      'You can use the app as soon as HR activates your account.',
    ),
    'rejected' => (
      'Account request rejected',
      'Please contact HR for more information.',
    ),
    'disabled' => (
      'Account disabled',
      'Please contact HR for more information.',
    ),
    _ => ('Checking your account…', ''),
  };

  @override
  Widget build(BuildContext context) {
    final (title, body) = _texts;
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.hourglass_top_rounded,
                size: 64.sp,
                color: Appcolors.orange,
              ),
              SizedBox(height: 16.h),
              Text(title, textAlign: TextAlign.center, style: AppText.h2),
              SizedBox(height: 8.h),
              Text(body, textAlign: TextAlign.center, style: AppText.secondary),
              SizedBox(height: 24.h),
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                SizedBox(height: 12.h),
              ],
              Sharedboutton(
                text: 'Check again',
                color: Appcolors.orange,
                width: double.infinity,
                height: 52.h,
                fontsize: 16.sp,
                isLoading: _loading,
                onTap: _load,
              ),
              SizedBox(height: 8.h),
              TextButton(
                onPressed: _repo.signOut,
                child: Text('Log out', style: AppText.link),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
