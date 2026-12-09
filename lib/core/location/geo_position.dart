import 'dart:math' as math;

import 'package:equatable/equatable.dart';

class GeoPosition extends Equatable {
  const GeoPosition(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  static bool isValid(double latitude, double longitude) =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  double distanceKmTo(GeoPosition other) {
    const earthRadiusKm = 6371.0;
    final dLat = _radians(other.latitude - latitude);
    final dLng = _radians(other.longitude - longitude);
    final sinLat = math.sin(dLat / 2);
    final sinLng = math.sin(dLng / 2);
    final a =
        sinLat * sinLat +
        math.cos(_radians(latitude)) *
            math.cos(_radians(other.latitude)) *
            sinLng *
            sinLng;
    return 2 * earthRadiusKm * math.asin(math.min(1.0, math.sqrt(a)));
  }

  static double _radians(double degrees) => degrees * math.pi / 180;

  @override
  List<Object?> get props => [latitude, longitude];
}

String formatDistanceKm(double km) {
  if (km < 1) {
    final metres = (km * 1000 / 10).round() * 10;
    return '${metres < 10 ? 10 : metres} m';
  }
  if (km < 100) return '${km.toStringAsFixed(1)} km';
  return '${km.round()} km';
}
