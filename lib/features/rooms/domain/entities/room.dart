import 'package:equatable/equatable.dart';

enum RoomType {
  desk('desk'),
  meetingRoom('meeting_room');

  const RoomType(this.value);

  final String value;

  static RoomType fromString(String value) => RoomType.values.firstWhere(
    (t) => t.value == value,
    orElse: () => RoomType.desk,
  );
}

class Room extends Equatable {
  const Room({
    required this.id,
    required this.officeId,
    required this.name,
    required this.type,
    required this.capacity,
    required this.amenities,
    required this.isActive,
    this.images = const [],
    this.pricePerHour,
  });

  final String id;
  final String officeId;
  final String name;
  final RoomType type;
  final int capacity;
  final List<String> amenities;
  final bool isActive;

  final List<String> images;

  final int? pricePerHour;

  String? get coverImage => images.isEmpty ? null : images.first;

  Room copyWith({
    String? name,
    RoomType? type,
    int? capacity,
    List<String>? amenities,
    bool? isActive,
    List<String>? images,
    int? pricePerHour,
    bool clearPrice = false,
  }) => Room(
    id: id,
    officeId: officeId,
    name: name ?? this.name,
    type: type ?? this.type,
    capacity: capacity ?? this.capacity,
    amenities: amenities ?? this.amenities,
    isActive: isActive ?? this.isActive,
    images: images ?? this.images,
    pricePerHour: clearPrice ? null : (pricePerHour ?? this.pricePerHour),
  );

  @override
  List<Object?> get props => [
    id,
    officeId,
    name,
    type,
    capacity,
    amenities,
    isActive,
    images,
    pricePerHour,
  ];
}
