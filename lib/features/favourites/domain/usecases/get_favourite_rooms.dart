import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../rooms/domain/entities/room.dart';
import '../entities/favourite.dart';
import '../entities/favourite_room.dart';
import '../repositories/favourite_repository.dart';

class FavouriteRoomsParams extends Equatable {
  const FavouriteRoomsParams({required this.userId, required this.rooms});

  final String userId;
  final List<Room> rooms;

  @override
  List<Object?> get props => [userId, rooms];
}

class GetFavouriteRooms
    extends UseCase<List<FavouriteRoom>, FavouriteRoomsParams> {
  const GetFavouriteRooms(this._favourites);

  final FavouriteRepository _favourites;

  @override
  Future<Result<List<FavouriteRoom>>> call(FavouriteRoomsParams params) async {
    final result = await _favourites.getAll(params.userId);
    if (result is Fail<List<Favourite>>) {
      return Fail<List<FavouriteRoom>>(result.failure);
    }
    final favourites = (result as Success<List<Favourite>>).value;
    final byId = {for (final room in params.rooms) room.id: room};
    final items = <FavouriteRoom>[];
    for (final favourite in favourites) {
      final room = byId[favourite.roomId];
      if (room != null) {
        items.add(FavouriteRoom(room: room, note: favourite.note));
      }
    }
    items.sort(
      (a, b) => a.room.name.toLowerCase().compareTo(b.room.name.toLowerCase()),
    );
    return Success(items);
  }
}
