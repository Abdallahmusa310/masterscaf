import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:masterscaf/core/helper/digits.dart';

/// "21 Oct, 03:10 PM": month names follow the app language, digits are 0-9.
String auditStamp(BuildContext context, DateTime date) => westernDigits(
  DateFormat('d MMM, hh:mm a', context.locale.toString()).format(date),
);

/// Icon for the kind of record that changed.
IconData auditIcon(String entity) => switch (entity) {
  'attendance' => Icons.edit_calendar_outlined,
  'settings' => Icons.settings_outlined,
  'profiles' => Icons.manage_accounts_outlined,
  'holidays' => Icons.event_outlined,
  'departments' => Icons.apartment_outlined,
  _ => Icons.history,
};
