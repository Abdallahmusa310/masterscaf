import 'package:flutter/foundation.dart';
import 'package:masterscaf/features/profile/widgets/contact_info.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the mail app, WhatsApp or the dialer.
/// Every method returns true if the target app was opened.
class ContactLauncher {
  const ContactLauncher._();

  static Future<bool> email({required String body}) => _open(
    Uri.parse(
      'mailto:${ContactInfo.email}'
      '?subject=${Uri.encodeComponent(ContactInfo.mailSubject)}'
      '&body=${Uri.encodeComponent(body)}',
    ),
  );

  static Future<bool> whatsApp({required String body}) => _open(
    Uri.parse(
      'https://wa.me/${ContactInfo.phone}'
      '?text=${Uri.encodeComponent(body)}',
    ),
    mode: LaunchMode.externalApplication,
  );

  static Future<bool> call() => _open(Uri.parse('tel:+${ContactInfo.phone}'));

  static Future<bool> _open(
    Uri uri, {
    LaunchMode mode = LaunchMode.platformDefault,
  }) async {
    try {
      return await launchUrl(uri, mode: mode);
    } catch (e) {
      debugPrint('CONTACT LAUNCH ERROR: ${e.runtimeType} -> $e');
      return false;
    }
  }
}
