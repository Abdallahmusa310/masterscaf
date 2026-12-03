import 'package:intl/intl.dart';

/// Picks the Arabic name when the app language is Arabic and it exists,
/// otherwise the English name. The app sets Intl.defaultLocale to the
/// current language (masterscaff_app.dart), so no BuildContext is needed.
String pickName(String name, String? nameAr) {
  final ar = nameAr?.trim();
  final isArabic = (Intl.defaultLocale ?? '').startsWith('ar');
  return (isArabic && ar != null && ar.isNotEmpty) ? ar : name;
}
