import 'package:geolocator/geolocator.dart';
import 'package:masterscaf/generated/locale_keys.g.dart';

typedef OfficeFix = ({double lat, double lng, int accuracy});

/// A GPS problem; [messageKey] is the translation key to show.
class OfficeGpsException implements Exception {
  const OfficeGpsException(this.messageKey);

  final String messageKey;
}

/// Reads the phone's position (HR stands at the company).
/// Throws [OfficeGpsException] for GPS / permission problems.
Future<OfficeFix> readOfficeFix() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const OfficeGpsException(LocaleKeys.attendance_check_in_gps_disabled);
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw const OfficeGpsException(
      LocaleKeys.attendance_check_in_permission_required,
    );
  }
  if (permission == LocationPermission.deniedForever) {
    throw const OfficeGpsException(
      LocaleKeys.attendance_check_in_permission_blocked,
    );
  }
  final pos = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );
  return (
    lat: pos.latitude,
    lng: pos.longitude,
    accuracy: pos.accuracy.round(),
  );
}
