import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/rating/data/rating_repository.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// "Current rating: 8 / 10" and the date it was last updated.
class RatingCurrentRow extends StatelessWidget {
  const RatingCurrentRow({super.key, required this.current});

  final EmployeeRating? current;

  @override
  Widget build(BuildContext context) {
    final c = current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.tr(LocaleKeys.rating_current),
              style: AppText.secondary,
            ),
            Text(
              c == null
                  ? context.tr(LocaleKeys.rating_none)
                  : '${c.rating} / 10',
              style: AppText.bodyBold,
            ),
          ],
        ),
        if (c != null) ...[
          SizedBox(height: 2.h),
          Align(
            // End of the line in both directions (right in English, left in
            // Arabic).
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              context.tr(
                LocaleKeys.rating_updated,
                namedArgs: {
                  'date': westernDigits(
                    DateFormat('d MMM yyyy').format(c.updatedAt),
                  ),
                },
              ),
              style: AppText.caption,
            ),
          ),
        ],
      ],
    );
  }
}
