import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:masterscaf/core/error/error_banner.dart';
import 'package:masterscaf/core/theme/app_text.dart';
import 'package:masterscaf/features/attendance/data/location_service.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

/// GPS / permission problem with the matching actions.
class LocationProblem extends StatelessWidget {
  const LocationProblem({
    super.key,
    required this.failure,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final LocationFailure failure;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final (message, needsSettings) = switch (failure) {
      LocationFailure.serviceDisabled => (
        LocaleKeys.attendance_check_in_gps_disabled.tr(),
        true,
      ),
      LocationFailure.permissionDenied => (
        LocaleKeys.attendance_check_in_permission_required.tr(),
        false,
      ),
      LocationFailure.permissionDeniedForever => (
        LocaleKeys.attendance_check_in_permission_blocked.tr(),
        true,
      ),
      LocationFailure.unavailable => (
        LocaleKeys.attendance_check_in_location_unavailable.tr(),
        false,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ErrorBanner(message: message),
        Wrap(
          alignment: WrapAlignment.end,
          children: [
            if (needsSettings)
              TextButton(
                onPressed: onOpenSettings,
                child: Text(
                  LocaleKeys.attendance_check_in_open_settings.tr(),
                  style: AppText.link,
                ),
              ),
            TextButton(
              onPressed: onRetry,
              child: Text(
                LocaleKeys.attendance_check_in_try_again.tr(),
                style: AppText.link,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
