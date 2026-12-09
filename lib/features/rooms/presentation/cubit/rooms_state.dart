import 'package:equatable/equatable.dart';

import '../../../../core/location/geo_position.dart';
import '../../domain/entities/office.dart';
import '../../domain/entities/room.dart';
import '../../domain/room_location_filter.dart';

enum RoomsStatus { loading, success, failure }

class RoomsState extends Equatable {
  const RoomsState({
    this.status = RoomsStatus.loading,
    this.allRooms = const [],
    this.visibleRooms = const [],
    this.query = '',
    this.type,
    this.minCapacity = 1,
    this.errorMessage,
    this.offices = const {},
    this.city,
    this.locationQuery = '',
    this.nearMe = false,
    this.locating = false,
    this.userPosition,
    this.locationMessage,
  });

  final RoomsStatus status;

  final List<Room> allRooms;

  final List<Room> visibleRooms;
  final String query;
  final RoomType? type;
  final int minCapacity;
  final String? errorMessage;

  final Map<String, Office> offices;

  final String? city;

  final String locationQuery;

  final bool nearMe;
  final bool locating;
  final GeoPosition? userPosition;

  final String? locationMessage;

  List<String> get cities => RoomLocationFilter.cities(offices.values);

  double? distanceKmFor(Room room) {
    final from = userPosition;
    if (!nearMe || from == null) return null;
    return RoomLocationFilter.distanceKm(room, offices, from);
  }

  RoomsState copyWith({
    RoomsStatus? status,
    List<Room>? allRooms,
    List<Room>? visibleRooms,
    String? query,
    RoomType? type,
    bool clearType = false,
    int? minCapacity,
    String? errorMessage,
    bool clearError = false,
    Map<String, Office>? offices,
    String? city,
    bool clearCity = false,
    String? locationQuery,
    bool? nearMe,
    bool? locating,
    GeoPosition? userPosition,
    String? locationMessage,
    bool clearLocationMessage = false,
  }) => RoomsState(
    status: status ?? this.status,
    allRooms: allRooms ?? this.allRooms,
    visibleRooms: visibleRooms ?? this.visibleRooms,
    query: query ?? this.query,
    type: clearType ? null : (type ?? this.type),
    minCapacity: minCapacity ?? this.minCapacity,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    offices: offices ?? this.offices,
    city: clearCity ? null : (city ?? this.city),
    locationQuery: locationQuery ?? this.locationQuery,
    nearMe: nearMe ?? this.nearMe,
    locating: locating ?? this.locating,
    userPosition: userPosition ?? this.userPosition,
    locationMessage: clearLocationMessage
        ? null
        : (locationMessage ?? this.locationMessage),
  );

  @override
  List<Object?> get props => [
    status,
    allRooms,
    visibleRooms,
    query,
    type,
    minCapacity,
    errorMessage,
    offices,
    city,
    locationQuery,
    nearMe,
    locating,
    userPosition,
    locationMessage,
  ];
}
