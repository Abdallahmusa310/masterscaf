import 'package:easy_localization/easy_localization.dart';
import 'package:masterscaf/core/widgets/pull_refresh.dart';
import 'package:masterscaf/features/profile/widgets/translation_bottom_sheet.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/helper/validators.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/core/widgets/shared_text_field.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/data/auth_session.dart';
import 'package:masterscaf/features/profile/data/profile_repository.dart';
import 'package:masterscaf/features/rating/widgets/my_rating_card.dart';

/// Shared by Employee, Manager and HR. It is a tab, so no back button.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _repo = ProfileRepository();

  MyProfile? _profile;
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
      final p = await _repo.fetchMyProfile();
      if (!mounted) return;
      setState(() => _profile = p);
    } catch (e) {
      debugPrint('PROFILE ERROR: ${e.runtimeType} -> $e');
      if (!mounted) return;
      setState(() => _error = mapError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // context.tr (not 'key'.tr()) so the screen rebuilds when the language changes.
  String get _roleLabel => switch (AuthSession.instance.role) {
    AppRole.hr => context.tr(LocaleKeys.profile_role_hr),
    AppRole.manager => context.tr(LocaleKeys.profile_role_manager),
    AppRole.employee => context.tr(LocaleKeys.profile_role_employee),
    AppRole.none => '',
  };

  bool get _isManagerOrHr =>
      AuthSession.instance.role == AppRole.manager ||
      AuthSession.instance.role == AppRole.hr;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  Future<void> _openChangePassword() async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Appcolors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => _ChangePasswordSheet(repo: _repo),
    );
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr(LocaleKeys.profile_password_updated)),
        ),
      );
    }
  }

  /// Asks before logging out. After signOut the router sends the user to the login screen.
  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          ctx.tr(LocaleKeys.profile_logout_title),
          style: AppText.title,
        ),
        content: Text(
          ctx.tr(LocaleKeys.profile_logout_message),
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr(LocaleKeys.common_cancel), style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              ctx.tr(LocaleKeys.profile_log_out),
              style: AppText.link.copyWith(color: Appcolors.error),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      await AuthRepository().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundcolor,
      body: SafeArea(
        top: false,
        child: PullRefresh(
          child: CustomScrollView(
            slivers: [const SharedSliverAppBar(), ..._body()],
          ),
        ),
      ),
    );
  }

  List<Widget> _body() {
    if (_loading) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(color: Appcolors.orange),
          ),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ErrorBanner(message: _error!),
                TextButton(
                  onPressed: _load,
                  child: Text(
                    context.tr(LocaleKeys.common_retry),
                    style: AppText.link,
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    final p = _profile!;
    return [
      SliverPadding(
        padding: EdgeInsets.all(20.w),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            Center(
              child: CircleAvatar(
                radius: 36.r,
                backgroundColor: Appcolors.black,
                child: Text(
                  _initials(p.name),
                  style: AppText.h2.copyWith(color: Appcolors.orange),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Center(child: Text(p.name, style: AppText.h2)),
            if (_roleLabel.isNotEmpty)
              Center(child: Text(_roleLabel, style: AppText.secondary)),
            SizedBox(height: 20.h),
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Appcolors.white,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Column(
                children: [
                  _row(
                    context.tr(LocaleKeys.profile_employee_id),
                    p.employeeCode ??
                        context.tr(LocaleKeys.profile_not_assigned),
                  ),
                  _row(context.tr(LocaleKeys.profile_email), p.email),
                  _row(
                    context.tr(LocaleKeys.profile_department),
                    p.departmentName ?? '—',
                  ),
                ],
              ),
            ),
            // Employees see the rating their manager gave them. Managers are never rated.
            if (AuthSession.instance.role == AppRole.employee) ...[
              SizedBox(height: 12.h),
              const MyRatingCard(),
            ],
            SizedBox(height: 20.h),

            // Managers and HR check in and take leave too: their own
            // attendance and leave are reached from here.
            if (_isManagerOrHr) ...[
              _linkTile(
                Icons.history,
                context.tr(LocaleKeys.profile_my_attendance),
                () => context.push(AppConstants.myAttendance),
              ),
              SizedBox(height: 12.h),
              _linkTile(
                Icons.beach_access_outlined,
                context.tr(LocaleKeys.profile_my_leave),
                () => context.push(AppConstants.myLeave),
              ),
              SizedBox(height: 12.h),
            ],

            // Only HR controls the company rules.
            if (AuthSession.instance.role == AppRole.hr) ...[
              _linkTile(
                Icons.settings_outlined,
                context.tr(LocaleKeys.profile_settings),
                () => context.push(AppConstants.hrSettings),
              ),
              SizedBox(height: 12.h),
              _linkTile(
                Icons.fact_check_outlined,
                context.tr(LocaleKeys.profile_audit_log),
                () => context.push(AppConstants.hrAudit),
              ),
              SizedBox(height: 12.h),
            ],

            // Everyone can change the app language.
            _linkTile(
              Icons.translate,
              context.tr(LocaleKeys.language_title),
              () => LanguageSheet.show(context),
            ),
            SizedBox(height: 12.h),

            Sharedboutton(
              text: context.tr(LocaleKeys.profile_change_password),
              color: Appcolors.white,
              bordercolor: Appcolors.border,
              colortext: Appcolors.black,
              width: double.infinity,
              height: 52.h,
              fontsize: 16.sp,
              onTap: _openChangePassword,
            ),
            SizedBox(height: 12.h),
            Sharedboutton(
              text: context.tr(LocaleKeys.profile_log_out),
              color: Appcolors.white,
              bordercolor: Appcolors.error,
              colortext: Appcolors.error,
              width: double.infinity,
              height: 52.h,
              fontsize: 16.sp,
              onTap: _confirmLogout,
            ),
          ]),
        ),
      ),
    ];
  }

  Widget _linkTile(IconData icon, String label, VoidCallback onTap) {
    final radius = BorderRadius.circular(14.r);
    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Row(
            children: [
              Icon(icon, color: Appcolors.orange),
              SizedBox(width: 12.w),
              Expanded(child: Text(label, style: AppText.bodyBold)),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: EdgeInsets.symmetric(vertical: 6.h),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppText.secondary),
        SizedBox(width: 12.w),
        Flexible(
          child: Text(value, textAlign: TextAlign.end, style: AppText.bodyBold),
        ),
      ],
    ),
  );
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
