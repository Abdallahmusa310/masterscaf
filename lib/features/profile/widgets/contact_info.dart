/// Support contact details. This is the only place to edit them.
abstract final class ContactInfo {
  static const email = 'abdallahali3102004@gmail.com';

  /// Support phone in international format: digits only, no '+', no leading
  /// zeros (Egypt example: 201012345678). While this is empty, the WhatsApp
  /// and Call options are hidden and only Email is shown.
  static const phone = '0201028681952';

  static const mailSubject = 'MasterScaff Attendance - Support';

  /// WhatsApp SVG. It must be declared under `flutter: assets:` in
  /// pubspec.yaml.
  static const whatsAppIconAsset = 'assets/svg/whatsapp.svg';

  static bool get hasPhone => phone.isNotEmpty;
}
