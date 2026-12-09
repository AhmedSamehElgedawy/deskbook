import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../error/failures.dart';
import '../result/result.dart';
import 'geo_position.dart';
import 'location_service.dart';

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<Result<GeoPosition>> currentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const Fail<GeoPosition>(
          PermissionFailure(
            'Turn on location (GPS) on your phone and try again',
          ),
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const Fail<GeoPosition>(
          PermissionFailure(
            'Location is blocked for this app. Allow it in the phone settings',
          ),
        );
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        return const Fail<GeoPosition>(
          PermissionFailure('Location permission was not given'),
        );
      }
      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 15),
          ),
        );
        return Success<GeoPosition>(
          GeoPosition(position.latitude, position.longitude),
        );
      } on TimeoutException {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          return Success<GeoPosition>(
            GeoPosition(last.latitude, last.longitude),
          );
        }
        return const Fail<GeoPosition>(
          UnknownFailure(
            'The phone did not give a location. Check that GPS has a fix '
            '(on an emulator: set a location in its Extended controls) and try again',
          ),
        );
      }
    } catch (_) {
      return const Fail<GeoPosition>(
        UnknownFailure('Could not get your location'),
      );
    }
  }
}
