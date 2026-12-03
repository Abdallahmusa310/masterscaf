import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/audit/data/audit_entry.dart';
import 'package:masterscaf/features/audit/widgets/log/audit_format.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Shows one change in full: who, when, the reason and what changed.
Future<void> showAuditDetails(BuildContext context, AuditEntry e) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Appcolors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (_) => _AuditDetails(entry: e),
  );
}

class _AuditDetails extends StatelessWidget {
  const _AuditDetails({required this.entry});

  final AuditEntry entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final reason = e.reason;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(e.title, style: AppText.title),
            SizedBox(height: 4.h),
            Text(
              '${e.actorName} · ${auditStamp(context, e.createdAt)}',
              style: AppText.caption,
            ),
            if (reason != null && reason.isNotEmpty) ...[
              SizedBox(height: 12.h),
              Text(
                context.tr(LocaleKeys.audit_log_reason),
                style: AppText.caption,
              ),
              Text(reason, style: AppText.body),
            ],
            if (e.changes.isNotEmpty) ...[
              SizedBox(height: 16.h),
              Text(
                context.tr(LocaleKeys.audit_log_what_changed),
                style: AppText.bodyBold,
              ),
              SizedBox(height: 8.h),
              for (final c in e.changes) ...[
                Text(c.label, style: AppText.caption),
                Text('${c.from}  →  ${c.to}', style: AppText.body),
                SizedBox(height: 8.h),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
