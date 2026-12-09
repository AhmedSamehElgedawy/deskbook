import 'package:equatable/equatable.dart';

import '../../../rooms/domain/entities/room.dart';

class FavouriteRoom extends Equatable {
  const FavouriteRoom({required this.room, this.note});

  final Room room;
  final String? note;

  @override
  List<Object?> get props => [room, note];
}
