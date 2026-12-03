// intl (re-exported by easy_localization) has its own TextDirection class,
// which hides Flutter's TextDirection.ltr. Hide it here.
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/features/profile/widgets/about%20lines.dart';
import 'package:masterscaf/features/profile/widgets/contact%20sheet.dart';
import 'package:masterscaf/features/profile/widgets/contact_info.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// About block at the bottom of the Profile tab: app version, contact us
/// (bottom sheet), copy app info, rights notice and developer credit.
class AboutSection extends StatefulWidget {
  const AboutSection({
    super.key,
    required this.employeeCode,
    required this.roleLabel,
  });

  final String? employeeCode;
  final String roleLabel;

  @override
  State<AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends State<AboutSection> {
  String _versionLabel = '—';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _versionLabel = 'v${info.version} (build ${info.buildNumber})';
      });
    } catch (e) {
      debugPrint('ABOUT VERSION ERROR: ${e.runtimeType} -> $e');
    }
  }

  // Kept in English on purpose: this text is read by the developer.
  String _appInfoText() =>
      'MasterScaff Attendance\n'
      'Version: $_versionLabel\n'
      'Employee ID: ${widget.employeeCode ?? '-'}\n'
      'Role: ${widget.roleLabel}';

  Future<void> _copyInfo() async {
    await Clipboard.setData(ClipboardData(text: _appInfoText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr(LocaleKeys.profile_about_copied))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = Appcolors.black.withAlpha(150);
    final mutedStyle = TextStyle(fontSize: 12.sp, color: muted);

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Appcolors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: Appcolors.border),
          ),
          child: Column(
            children: [
              AboutInfoLine(
                label: context.tr(LocaleKeys.profile_about_version),
                value: _versionLabel,
              ),
              Divider(height: 1, color: Appcolors.border),
              AboutActionLine(
                icon: Icons.support_agent_outlined,
                text: context.tr(LocaleKeys.profile_about_contact),
                onTap: () => showContactSheet(
                  context,
                  messageBody: '${_appInfoText()}\n\nDescribe the issue:\n',
                ),
              ),
              Divider(height: 1, color: Appcolors.border),
              AboutActionLine(
                icon: Icons.copy_outlined,
                text: context.tr(LocaleKeys.profile_about_copy_info),
                onTap: _copyInfo,
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        Text(
          context.tr(
            LocaleKeys.profile_about_rights,
            args: ['${DateTime.now().year}'],
          ),
          textAlign: TextAlign.center,
          style: mutedStyle,
        ),
        SizedBox(height: 4.h),
        Text(
          context.tr(LocaleKeys.profile_about_developed_by),
          textAlign: TextAlign.center,
          style: mutedStyle,
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            ContactInfo.email,
            textAlign: TextAlign.center,
            style: mutedStyle,
          ),
        ),
      ],
    );
  }
}
