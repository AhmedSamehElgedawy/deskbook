import 'package:equatable/equatable.dart';

import '../../../rooms/domain/entities/room.dart';
import '../../domain/entities/booking.dart';

enum MyBookingsStatus { loading, success, failure }

class MyBookingsState extends Equatable {
  const MyBookingsState({
    this.status = MyBookingsStatus.loading,
    this.bookings = const [],
    this.rooms = const {},
    this.cancellingId,
    this.errorMessage,
    this.actionError,
  });

  final MyBookingsStatus status;
  final List<Booking> bookings;

  final Map<String, Room> rooms;

  final String? cancellingId;
  final String? errorMessage;

  final String? actionError;

  MyBookingsState copyWith({
    MyBookingsStatus? status,
    List<Booking>? bookings,
    Map<String, Room>? rooms,
    String? cancellingId,
    String? errorMessage,
    String? actionError,
    bool clearCancelling = false,
    bool clearActionError = false,
  }) => MyBookingsState(
    status: status ?? this.status,
    bookings: bookings ?? this.bookings,
    rooms: rooms ?? this.rooms,
    cancellingId: clearCancelling ? null : (cancellingId ?? this.cancellingId),
    errorMessage: errorMessage ?? this.errorMessage,
    actionError: clearActionError ? null : (actionError ?? this.actionError),
  );

  @override
  List<Object?> get props => [
    status,
    bookings,
    rooms,
    cancellingId,
    errorMessage,
    actionError,
  ];

  String roomName(String roomId) => rooms[roomId]?.name ?? 'Room';
}
