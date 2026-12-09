import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../rooms/domain/entities/room.dart';
import '../../domain/entities/favourite.dart';
import '../../domain/entities/favourite_room.dart';
import '../../domain/usecases/favourite_usecases.dart';
import '../../domain/usecases/get_favourite_rooms.dart';
import 'favourites_state.dart';

class FavouritesCubit extends Cubit<FavouritesState> {
  FavouritesCubit(
    this.userId,
    this._getFavouriteRooms,
    this._addFavourite,
    this._updateNote,
    this._removeFavourite,
  ) : super(const FavouritesState());

  final String userId;
  final GetFavouriteRooms _getFavouriteRooms;
  final AddFavourite _addFavourite;
  final UpdateFavouriteNote _updateNote;
  final RemoveFavourite _removeFavourite;

  List<Room> _rooms = const [];

  Future<void> setRooms(List<Room> rooms) {
    _rooms = rooms;
    return _load();
  }

  void roomsUnavailable(String message) => emit(
    FavouritesState(status: FavouritesStatus.failure, errorMessage: message),
  );

  Future<void> toggle(String roomId) async {
    final result = state.isFavourite(roomId)
        ? await _removeFavourite(Favourite(userId: userId, roomId: roomId))
        : await _addFavourite(Favourite(userId: userId, roomId: roomId));
    await _afterAction(result);
  }

  Future<void> updateNote(String roomId, String note) async {
    final trimmed = note.trim();
    final result = await _updateNote(
      Favourite(
        userId: userId,
        roomId: roomId,
        note: trimmed.isEmpty ? null : trimmed,
      ),
    );
    await _afterAction(result);
  }

  Future<void> remove(String roomId) async => _afterAction(
    await _removeFavourite(Favourite(userId: userId, roomId: roomId)),
  );

  Future<void> _afterAction(Result<void> result) async {
    await _load();
    if (result is Fail<void>) {
      emit(
        FavouritesState(
          status: state.status,
          items: state.items,
          actionError: result.failure.message,
        ),
      );
      emit(FavouritesState(status: state.status, items: state.items));
    }
  }

  Future<void> _load() async {
    final result = await _getFavouriteRooms(
      FavouriteRoomsParams(userId: userId, rooms: _rooms),
    );
    result.when<void>(
      onSuccess: (List<FavouriteRoom> items) =>
          emit(FavouritesState(status: FavouritesStatus.success, items: items)),
      onFailure: (failure) => emit(
        FavouritesState(
          status: FavouritesStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
