import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/audit/data/audit_entry.dart';
import 'package:masterscaf/features/audit/widgets/log/audit_format.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// One change in the audit list: icon, title, who and when, and the reason.
class AuditEntryTile extends StatelessWidget {
  const AuditEntryTile({super.key, required this.entry, required this.onTap});

  final AuditEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final reason = e.reason;
    final hasReason = reason != null && reason.isNotEmpty;
    final radius = BorderRadius.circular(14.r);

    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18.r,
                backgroundColor: Appcolors.black,
                child: Icon(
                  auditIcon(e.entity),
                  size: 18.sp,
                  color: Appcolors.orange,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.title, style: AppText.bodyBold),
                    SizedBox(height: 2.h),
                    Text(
                      '${e.actorName} · ${auditStamp(context, e.createdAt)}',
                      style: AppText.caption,
                    ),
                    if (hasReason) ...[
                      SizedBox(height: 2.h),
                      Text(
                        '${context.tr(LocaleKeys.audit_log_reason)}: $reason',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption,
                      ),
                    ],
                  ],
                ),
              ),
              if (e.changes.isNotEmpty || hasReason)
                const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
