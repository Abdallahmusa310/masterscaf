import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/error/error_mapper.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/widgets/confirm_dialog.dart';
import 'package:masterscaf/core/widgets/info_card.dart';
import 'package:masterscaf/core/widgets/page_states.dart';
import 'package:masterscaf/core/widgets/pull_refresh.dart';
import 'package:masterscaf/core/widgets/shared_appbar.dart';
import 'package:masterscaf/core/widgets/shared_button.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/features/auth/data/auth_session.dart';
import 'package:masterscaf/features/profile/data/profile_repository.dart';
import 'package:masterscaf/features/profile/widgets/about_section.dart';
import 'package:masterscaf/features/profile/widgets/change_password_sheet.dart';
import 'package:masterscaf/features/profile/widgets/profile_header.dart';
import 'package:masterscaf/features/profile/widgets/profile_links.dart';
import 'package:masterscaf/features/profile/widgets/translation_bottom_sheet.dart';
import 'package:masterscaf/features/rating/widgets/my_rating_card.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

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
  bool _loggingOut = false;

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

  // context.tr (not 'key'.tr()) so the screen rebuilds when the language
  // changes.
  String _roleLabel(AppRole role) => switch (role) {
    AppRole.hr => context.tr(LocaleKeys.profile_role_hr),
    AppRole.manager => context.tr(LocaleKeys.profile_role_manager),
    AppRole.employee => context.tr(LocaleKeys.profile_role_employee),
    AppRole.none => '',
  };

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _changePassword() async {
    final changed = await showChangePasswordSheet(context, repo: _repo);
    if (!changed || !mounted) return;
    _snack(context.tr(LocaleKeys.profile_password_updated));
  }

  /// Asks before logging out. After signOut the router sends the user to the
  /// login screen.
  Future<void> _logout() async {
    if (_loggingOut) return;
    final ok = await showConfirmDialog(
      context,
      title: context.tr(LocaleKeys.profile_logout_title),
      message: context.tr(LocaleKeys.profile_logout_message),
      confirmText: context.tr(LocaleKeys.profile_log_out),
      destructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _loggingOut = true);
    try {
      await AuthRepository().signOut();
    } catch (e) {
      debugPrint('LOGOUT ERROR: ${e.runtimeType} -> $e');
      if (mounted) _snack(mapError(e));
    } finally {
      if (mounted) setState(() => _loggingOut = false);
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
    if (_loading) return const [SliverPageLoading()];
    if (_error != null) {
      return [SliverPageError(message: _error!, onRetry: _load)];
    }

    final p = _profile!;
    final role = AuthSession.instance.role;

    return [
      SliverPadding(
        padding: EdgeInsets.all(20.w),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            ProfileHeader(name: p.name, roleLabel: _roleLabel(role)),
            SizedBox(height: 20.h),
            InfoCard(
              children: [
                InfoRow(
                  context.tr(LocaleKeys.profile_employee_id),
                  p.employeeCode ?? context.tr(LocaleKeys.profile_not_assigned),
                ),
                InfoRow(context.tr(LocaleKeys.profile_email), p.email),
                InfoRow(
                  context.tr(LocaleKeys.profile_department),
                  p.departmentName ?? '—',
                ),
              ],
            ),
            // Employees see the rating their manager gave them.
            // Managers are never rated.
            if (role == AppRole.employee) ...[
              SizedBox(height: 12.h),
              const MyRatingCard(),
            ],
            SizedBox(height: 20.h),
            ProfileLinks(
              role: role,
              onLanguage: () => LanguageSheet.show(context),
            ),
            Sharedboutton(
              text: context.tr(LocaleKeys.profile_change_password),
              color: Appcolors.white,
              bordercolor: Appcolors.border,
              colortext: Appcolors.black,
              width: double.infinity,
              height: 52.h,
              fontsize: 16.sp,
              onTap: _changePassword,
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
              isLoading: _loggingOut,
              loaderColor: Appcolors.orange,
              onTap: _logout,
            ),
            SizedBox(height: 28.h),
            AboutSection(
              employeeCode: p.employeeCode,
              roleLabel: _roleLabel(role),
            ),
            SizedBox(height: 12.h),
          ]),
        ),
      ),
    ];
  }
}
