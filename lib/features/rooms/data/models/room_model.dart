import 'dart:convert';

import '../../domain/entities/room.dart';
import '../../domain/room_price.dart';

class RoomModel {
  const RoomModel._();

  static Room fromFirestore(String id, Map<String, dynamic> data) => Room(
    id: id,
    officeId: data['office_id'] as String? ?? '',
    name: data['name'] as String? ?? '',
    type: RoomType.fromString(data['type'] as String? ?? ''),
    capacity: (data['capacity'] as num?)?.toInt() ?? 1,
    amenities: ((data['amenities'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    isActive: data['is_active'] as bool? ?? true,
    images: _imagesFrom(data['images_base64'], data['image_base64']),
    pricePerHour: _priceFrom(data['price_per_hour']),
  );

  static int? _priceFrom(Object? value) =>
      value is int && value >= RoomPrice.lowestShownPerHour ? value : null;

  static List<String> _imagesFrom(Object? list, Object? legacy) {
    if (list is List) {
      return list.whereType<String>().where((s) => s.isNotEmpty).toList();
    }
    if (legacy is String && legacy.isNotEmpty) return [legacy];
    return const [];
  }

  static Map<String, Object?> toFirestore(Room r) => {
    'office_id': r.officeId,
    'name': r.name,
    'type': r.type.value,
    'capacity': r.capacity,
    'amenities': r.amenities,
    'is_active': r.isActive,
    if (r.images.isNotEmpty) 'images_base64': r.images,
    if (r.pricePerHour != null) 'price_per_hour': r.pricePerHour,
  };

  static Map<String, Object?> toRow(Room r) => {
    'id': r.id,
    'office_id': r.officeId,
    'name': r.name,
    'type': r.type.value,
    'capacity': r.capacity,
    'amenities': jsonEncode(r.amenities),
    'is_active': r.isActive ? 1 : 0,
    'images_json': jsonEncode(r.images),
    'price_per_hour': r.pricePerHour,
  };

  static Room fromRow(Map<String, Object?> row) => Room(
    id: row['id'] as String,
    officeId: row['office_id'] as String,
    name: row['name'] as String,
    type: RoomType.fromString(row['type'] as String),
    capacity: (row['capacity'] as num).toInt(),
    amenities: (jsonDecode(row['amenities'] as String) as List)
        .map((e) => e.toString())
        .toList(),
    isActive: row['is_active'] == 1,
    images: _imagesFromRow(row['images_json'], row['image_base64']),
    pricePerHour: _priceFrom((row['price_per_hour'] as num?)?.toInt()),
  );

  static List<String> _imagesFromRow(Object? json, Object? legacy) {
    if (json is String) {
      return (jsonDecode(json) as List).whereType<String>().toList();
    }
    if (legacy is String && legacy.isNotEmpty) return [legacy];
    return const [];
  }
}
