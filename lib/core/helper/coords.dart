import 'package:masterscaf/core/helper/digits.dart';

/// Latitude / longitude typed by a user. Accepts a comma as the decimal
/// point and Arabic digits. Returns null when empty or not a number.
double? parseCoord(String text) {
  final t = westernDigits(text.trim()).replaceAll(',', '.');
  return t.isEmpty ? null : double.tryParse(t);
}

/// True when both values are real latitude / longitude numbers.
bool validCoords(double? lat, double? lng) =>
    lat != null &&
    lng != null &&
    lat >= -90 &&
    lat <= 90 &&
    lng >= -180 &&
    lng <= 180;
