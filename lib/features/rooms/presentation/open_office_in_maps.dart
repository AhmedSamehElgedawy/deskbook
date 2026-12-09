import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/location/geo_position.dart';
import '../../../core/location/open_in_maps.dart';

Future<void> openOfficeInGoogleMaps(
  BuildContext context,
  GeoPosition position,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final opened = await openInGoogleMaps(position);
  if (opened) return;
  try {
    await Clipboard.setData(
      ClipboardData(text: googleMapsUri(position).toString()),
    );
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'No app on this phone can open Google Maps. The link was copied',
        ),
      ),
    );
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open Google Maps')),
    );
  }
}
