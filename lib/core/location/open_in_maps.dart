import 'package:url_launcher/url_launcher.dart';

import 'geo_position.dart';

Uri googleMapsUri(GeoPosition position) => Uri.https(
  'www.google.com',
  '/maps/search/',
  {'api': '1', 'query': '${position.latitude},${position.longitude}'},
);

Uri geoUri(GeoPosition position) {
  final point = '${position.latitude},${position.longitude}';
  return Uri.parse('geo:$point?q=$point');
}

Future<bool> openInGoogleMaps(GeoPosition position) async {
  final attempts = <(Uri, LaunchMode)>[
    (geoUri(position), LaunchMode.externalApplication),
    (googleMapsUri(position), LaunchMode.externalApplication),
    (googleMapsUri(position), LaunchMode.inAppBrowserView),
  ];
  for (final (uri, mode) in attempts) {
    try {
      if (await launchUrl(uri, mode: mode)) return true;
    } catch (_) {
    }
  }
  return false;
}
