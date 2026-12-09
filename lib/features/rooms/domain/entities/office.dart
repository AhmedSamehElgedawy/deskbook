import 'package:equatable/equatable.dart';

import '../../../../core/location/geo_position.dart';

class Office extends Equatable {
  const Office({
    required this.id,
    required this.name,
    required this.address,
    required this.ownerId,
    required this.openingMinutes,
    required this.closingMinutes,
    this.city,
    this.latitude,
    this.longitude,
    this.coverImage,
  });

  final String id;
  final String name;
  final String address;
  final String ownerId;

  final int openingMinutes;
  final int closingMinutes;

  final String? city;

  final double? latitude;
  final double? longitude;

  final String? coverImage;

  GeoPosition? get position {
    final lat = latitude;
    final lng = longitude;
    if (lat == null || lng == null) return null;
    return GeoPosition(lat, lng);
  }

  bool get hasLocation => position != null;

  @override
  List<Object?> get props => [
    id,
    name,
    address,
    ownerId,
    openingMinutes,
    closingMinutes,
    city,
    latitude,
    longitude,
    coverImage,
  ];
}
