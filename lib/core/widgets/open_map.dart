import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:masterscaf/features/attendance/data/map_launcher.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// Opens the coordinates in a maps app.
/// Shows a snackbar if no app could open it.
Future<void> openMapWithFeedback(
  BuildContext context,
  double lat,
  double lng,
) async {
  var opened = false;
  try {
    opened = await openInMaps(lat, lng);
  } catch (e) {
    debugPrint('MAP ERROR: ${e.runtimeType} -> $e');
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.tr(LocaleKeys.attendance_details_map_error)),
      ),
    );
  }
}
