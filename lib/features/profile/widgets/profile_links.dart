import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/auth/data/auth_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// The link tiles of the profile, by role:
///  - Manager and HR check in and take leave too: their own attendance and
///    leave are reached from here.
///  - Only HR controls the company rules (settings, audit log).
///  - Everyone can change the app language.
class ProfileLinks extends StatelessWidget {
  const ProfileLinks({super.key, required this.role, required this.onLanguage});

  final AppRole role;
  final VoidCallback onLanguage;

  @override
  Widget build(BuildContext context) {
    final managerOrHr = role == AppRole.manager || role == AppRole.hr;

    final items = <(IconData, String, VoidCallback)>[
      if (managerOrHr) ...[
        (
          Icons.history,
          context.tr(LocaleKeys.profile_my_attendance),
          () => context.push(AppConstants.myAttendance),
        ),
        (
          Icons.beach_access_outlined,
          context.tr(LocaleKeys.profile_my_leave),
          () => context.push(AppConstants.myLeave),
        ),
      ],
      if (role == AppRole.hr) ...[
        (
          Icons.settings_outlined,
          context.tr(LocaleKeys.profile_settings),
          () => context.push(AppConstants.hrSettings),
        ),
        (
          Icons.fact_check_outlined,
          context.tr(LocaleKeys.profile_audit_log),
          () => context.push(AppConstants.hrAudit),
        ),
      ],
      (Icons.translate, context.tr(LocaleKeys.language_title), onLanguage),
    ];

    return Column(
      children: [
        for (final (icon, label, onTap) in items) ...[
          _LinkTile(icon: icon, label: label, onTap: onTap),
          SizedBox(height: 12.h),
        ],
      ],
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
}
