import 'package:cloud_firestore/cloud_firestore.dart' show FieldValue;

import '../../../../core/format/time_format.dart';
import '../../../../core/location/geo_position.dart';
import '../../domain/entities/office.dart';

class OfficeModel {
  const OfficeModel._();

  static Office fromFirestore(String id, Map<String, dynamic> data) {
    final lat = _number(data['lat']);
    final lng = _number(data['lng']);
    final hasPin = lat != null && lng != null && GeoPosition.isValid(lat, lng);
    return Office(
      id: id,
      name: data['name'] as String? ?? '',
      address: data['address'] as String? ?? '',
      ownerId: data['owner_id'] as String? ?? '',
      openingMinutes: _minutes(data['opening_time'] as String?, 8 * 60),
      closingMinutes: _minutes(data['closing_time'] as String?, 20 * 60),
      city: _city(data['city']),
      latitude: hasPin ? lat : null,
      longitude: hasPin ? lng : null,
      coverImage: _cover(data['cover_base64']),
    );
  }

  static Map<String, Object?> toRow(Office office) => {
    'id': office.id,
    'owner_id': office.ownerId,
    'name': office.name,
    'address': office.address,
    'opening_minutes': office.openingMinutes,
    'closing_minutes': office.closingMinutes,
    'city': office.city,
    'latitude': office.latitude,
    'longitude': office.longitude,
    'cover_base64': office.coverImage,
  };

  static Office fromRow(Map<String, Object?> row) => Office(
    id: row['id'] as String,
    ownerId: row['owner_id'] as String,
    name: row['name'] as String,
    address: row['address'] as String,
    openingMinutes: (row['opening_minutes'] as num).toInt(),
    closingMinutes: (row['closing_minutes'] as num).toInt(),
    city: row['city'] as String?,
    latitude: (row['latitude'] as num?)?.toDouble(),
    longitude: (row['longitude'] as num?)?.toDouble(),
    coverImage: row['cover_base64'] as String?,
  );

  static Map<String, Object?> toFirestore(Office o) => {
    'name': o.name.trim(),
    'address': o.address.trim(),
    'owner_id': o.ownerId,
    'opening_time': formatMinutes(o.openingMinutes),
    'closing_time': formatMinutes(o.closingMinutes),
    ..._optionalFields(o),
  };

  static Map<String, Object?> toEditFields(Office o, {bool forUpdate = false}) {
    final optional = _optionalFields(o);
    return {
      'name': o.name.trim(),
      'address': o.address.trim(),
      'opening_time': formatMinutes(o.openingMinutes),
      'closing_time': formatMinutes(o.closingMinutes),
      ...optional,
      if (forUpdate)
        for (final key in const ['city', 'lat', 'lng', 'cover_base64'])
          if (!optional.containsKey(key)) key: FieldValue.delete(),
    };
  }

  static Map<String, Object?> _optionalFields(Office o) {
    final city = o.city?.trim() ?? '';
    final lat = o.latitude;
    final lng = o.longitude;
    return {
      if (city.isNotEmpty) 'city': city,
      if (lat != null && lng != null) ...{'lat': lat, 'lng': lng},
      if (o.coverImage?.isNotEmpty ?? false) 'cover_base64': o.coverImage,
    };
  }

  static String? _city(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String? _cover(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  static double? _number(Object? value) =>
      value is num ? value.toDouble() : null;

  static int _minutes(String? hhmm, int fallback) {
    final parts = (hhmm ?? '').split(':');
    if (parts.length != 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return fallback;
    return h * 60 + m;
  }
}
