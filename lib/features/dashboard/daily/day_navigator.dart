import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:masterscaf/core/helper/digits.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Previous / next day arrows around the selected day.
/// [onChange] gets -1 or +1.
class DayNavigator extends StatelessWidget {
  const DayNavigator({
    super.key,
    required this.day,
    required this.isToday,
    required this.onChange,
  });

  final DateTime day;
  final bool isToday;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // chevron icons flip by themselves in right-to-left languages.
        IconButton(
          onPressed: () => onChange(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          isToday
              ? context.tr(LocaleKeys.daily_today)
              : westernDigits(DateFormat('EEE, d MMM yyyy').format(day)),
          style: AppText.bodyBold,
        ),
        IconButton(
          // Future days have no data (everyone would look absent).
          onPressed: isToday ? null : () => onChange(1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
