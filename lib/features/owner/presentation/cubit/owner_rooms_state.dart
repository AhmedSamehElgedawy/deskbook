import 'package:equatable/equatable.dart';

import '../../../rooms/domain/entities/office.dart';
import '../../../rooms/domain/entities/room.dart';

enum OwnerRoomsStatus { loading, success, failure }

class OwnerRoomsState extends Equatable {
  const OwnerRoomsState({
    this.status = OwnerRoomsStatus.loading,
    this.offices = const [],
    this.rooms = const [],
    this.errorMessage,
    this.actionError,
  });

  final OwnerRoomsStatus status;

  final List<Office> offices;

  final List<Room> rooms;
  final String? errorMessage;
  final String? actionError;

  OwnerRoomsState copyWith({
    OwnerRoomsStatus? status,
    List<Office>? offices,
    List<Room>? rooms,
    String? errorMessage,
    String? actionError,
    bool clearActionError = false,
  }) => OwnerRoomsState(
    status: status ?? this.status,
    offices: offices ?? this.offices,
    rooms: rooms ?? this.rooms,
    errorMessage: errorMessage ?? this.errorMessage,
    actionError: clearActionError ? null : (actionError ?? this.actionError),
  );

  @override
  List<Object?> get props => [
    status,
    offices,
    rooms,
    errorMessage,
    actionError,
  ];
}
