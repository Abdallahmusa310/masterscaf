import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/theme/app_colors.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/location/work_location.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// One work location in the list: name, coordinates, radius, employee count.
class WorkLocationTile extends StatelessWidget {
  const WorkLocationTile({
    super.key,
    required this.location,
    required this.employees,
    required this.onTap,
    required this.onDelete,
  });

  final WorkLocation location;
  final int employees;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = location;
    final radius = BorderRadius.circular(14.r);
    final radiusText = context.tr(
      LocaleKeys.work_locations_radius_value,
      namedArgs: {'radius': '${l.radiusM}'},
    );

    return Material(
      color: Appcolors.white,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          child: Row(
            children: [
              const Icon(Icons.place_outlined, color: Appcolors.orange),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.name, style: AppText.bodyBold),
                    Text(
                      '${l.lat.toStringAsFixed(6)}, ${l.lng.toStringAsFixed(6)}',
                      style: AppText.caption,
                    ),
                    Text(
                      '$radiusText · ${LocaleKeys.work_locations_employees.plural(employees)}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr(LocaleKeys.company_settings_delete),
                icon: const Icon(Icons.delete_outline, color: Appcolors.error),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
