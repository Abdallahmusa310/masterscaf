import 'package:url_launcher/url_launcher.dart';

/// Opens the point in Google Maps (or the browser). No API key needed.
/// Returns false if nothing on the phone could open the link.
Future<bool> openInMaps(double lat, double lng) {
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': '$lat,$lng',
  });
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
