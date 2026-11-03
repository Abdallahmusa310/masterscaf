import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:masterscaf/core/helper/app_constans.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Row that opens the work-locations screen (places away from the company).
class WorkLocationsEntry extends StatelessWidget {
  const WorkLocationsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Appcolors.white,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(14.r),
        onTap: () => context.push(AppConstants.hrWorkLocations),
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Row(
            children: [
              const Icon(Icons.place_outlined, color: Appcolors.orange),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(LocaleKeys.work_locations_title),
                      style: AppText.bodyBold,
                    ),
                    Text(
                      context.tr(LocaleKeys.work_locations_entry_hint),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
