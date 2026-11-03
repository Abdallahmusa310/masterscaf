import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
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

  (String, String) _texts(BuildContext context) => switch (_status) {
    'pending' => (
      context.tr(LocaleKeys.pending_waiting_title),
      context.tr(LocaleKeys.pending_waiting_message),
    ),
    'rejected' => (
      context.tr(LocaleKeys.pending_rejected_title),
      context.tr(LocaleKeys.pending_contact_hr),
    ),
    'disabled' => (
      context.tr(LocaleKeys.pending_disabled_title),
      context.tr(LocaleKeys.pending_contact_hr),
    ),
    _ => (context.tr(LocaleKeys.pending_checking_title), ''),
  };

  @override
  Widget build(BuildContext context) {
    final (title, body) = _texts(context);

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
                text: context.tr(LocaleKeys.pending_check_again),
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
                child: Text(
                  context.tr(LocaleKeys.profile_log_out),
                  style: AppText.link,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
