import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/features/profile/widgets/about%20lines.dart';
import 'package:masterscaf/features/profile/widgets/contact_info.dart';
import 'package:masterscaf/features/profile/widgets/contact_launcher.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// [ContactInfo.phone] is set. [messageBody] is pre-filled in the message.
Future<void> showContactSheet(
  BuildContext context, {
  required String messageBody,
}) {
  // Closes the sheet, runs the action and shows a snack if it did not open.
  Future<void> launch(
    BuildContext sheetContext,
    Future<bool> Function() action,
    String Function() failedMessage,
  ) async {
    Navigator.pop(sheetContext);
    final opened = await action();
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(failedMessage())));
  }

  String launchFailed() => context.tr(LocaleKeys.profile_about_launch_failed);

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Appcolors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 16.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Appcolors.border,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              context.tr(LocaleKeys.profile_about_contact_title),
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: Appcolors.black,
              ),
            ),
            SizedBox(height: 8.h),
            AboutActionLine(
              icon: Icons.mail_outline,
              text: context.tr(LocaleKeys.profile_about_contact_email),
              onTap: () => launch(
                sheetContext,
                () => ContactLauncher.email(body: messageBody),
                () => context.tr(
                  LocaleKeys.profile_about_mail_failed,
                  args: [ContactInfo.email],
                ),
              ),
            ),
            if (ContactInfo.hasPhone) ...[
              AboutActionLine(
                svgAsset: ContactInfo.whatsAppIconAsset,
                text: context.tr(LocaleKeys.profile_about_contact_whatsapp),
                onTap: () => launch(
                  sheetContext,
                  () => ContactLauncher.whatsApp(body: messageBody),
                  launchFailed,
                ),
              ),
              AboutActionLine(
                icon: Icons.phone_outlined,
                text: context.tr(LocaleKeys.profile_about_contact_call),
                onTap: () =>
                    launch(sheetContext, ContactLauncher.call, launchFailed),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
