import 'package:equatable/equatable.dart';

enum BookingStatus {
  confirmed,
  cancelled;

  static BookingStatus fromString(String value) =>
      value == 'cancelled' ? BookingStatus.cancelled : BookingStatus.confirmed;
}

class Booking extends Equatable {
  const Booking({
    required this.id,
    required this.userId,
    required this.roomId,
    required this.officeId,
    required this.startTime,
    required this.endTime,
    required this.slotCount,
    required this.slotIds,
    required this.status,
    required this.createdAt,
    this.cancelledAt,
  });

  final String id;
  final String userId;
  final String roomId;
  final String officeId;
  final DateTime startTime;
  final DateTime endTime;
  final int slotCount;
  final List<String> slotIds;
  final BookingStatus status;
  final DateTime createdAt;
  final DateTime? cancelledAt;

  bool get isCancelled => status == BookingStatus.cancelled;

  @override
  List<Object?> get props => [
    id,
    userId,
    roomId,
    officeId,
    startTime,
    endTime,
    slotCount,
    slotIds,
    status,
    createdAt,
    cancelledAt,
  ];
}
