import 'package:equatable/equatable.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';

class FilterRoomsParams extends Equatable {
  const FilterRoomsParams({
    required this.rooms,
    this.query = '',
    this.type,
    this.minCapacity = 1,
    this.includeInactive = false,
  });

  final List<Room> rooms;
  final String query;
  final RoomType? type;
  final int minCapacity;
  final bool includeInactive;

  @override
  List<Object?> get props => [rooms, query, type, minCapacity, includeInactive];
}

class FilterRooms extends UseCase<List<Room>, FilterRoomsParams> {
  const FilterRooms();

  @override
  Future<Result<List<Room>>> call(FilterRoomsParams params) async {
    final q = params.query.trim().toLowerCase();
    final filtered = params.rooms.where((r) {
      if (!params.includeInactive && !r.isActive) return false;
      if (params.type != null && r.type != params.type) return false;
      if (r.capacity < params.minCapacity) return false;
      if (q.isEmpty) return true;
      return r.name.toLowerCase().contains(q) ||
          r.amenities.any((a) => a.toLowerCase().contains(q));
    }).toList();
    return Success(filtered);
  }
}
