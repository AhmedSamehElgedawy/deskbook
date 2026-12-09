import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../rooms/domain/entities/office.dart';
import '../../../rooms/domain/entities/room.dart';
import '../../../rooms/domain/usecases/get_owned_offices.dart';
import '../../../rooms/domain/usecases/get_rooms.dart';
import '../../../rooms/domain/usecases/manage_room.dart';
import 'owner_rooms_state.dart';

class OwnerRoomsCubit extends Cubit<OwnerRoomsState> {
  OwnerRoomsCubit(this._getOwnedOffices, this._getRooms, this._setRoomActive)
    : super(const OwnerRoomsState());

  final GetOwnedOffices _getOwnedOffices;
  final GetRooms _getRooms;
  final SetRoomActive _setRoomActive;

  late AppUser _owner;

  String get ownerId => _owner.id;

  Future<void> init(AppUser owner) {
    _owner = owner;
    return load();
  }

  Future<void> load({bool forceServer = false}) async {
    if (state.status != OwnerRoomsStatus.success) {
      emit(state.copyWith(status: OwnerRoomsStatus.loading));
    }
    final officesFuture = forceServer
        ? _getOwnedOffices.callFresh(_owner.id)
        : _getOwnedOffices(_owner.id);
    final roomsFuture = forceServer
        ? _getRooms.callFresh()
        : _getRooms(const NoParams());
    final officesResult = await officesFuture;
    final roomsResult = await roomsFuture;
    if (isClosed) return;
    if (officesResult is Fail<List<Office>>) {
      emit(
        state.copyWith(
          status: OwnerRoomsStatus.failure,
          errorMessage: officesResult.failure.message,
        ),
      );
      return;
    }
    final offices = (officesResult as Success<List<Office>>).value;
    roomsResult.when<void>(
      onSuccess: (rooms) {
        final ids = offices.map((o) => o.id).toSet();
        final mine = rooms.where((r) => ids.contains(r.officeId)).toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
        emit(
          state.copyWith(
            status: OwnerRoomsStatus.success,
            offices: offices,
            rooms: mine,
          ),
        );
      },
      onFailure: (failure) => emit(
        state.copyWith(
          status: OwnerRoomsStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> setActive(Room room, bool isActive) async {
    final result = await _setRoomActive(
      SetRoomActiveParams(room, isActive: isActive),
    );
    if (isClosed) return;
    await result.when<Future<void>>(
      onSuccess: (_) => load(),
      onFailure: (failure) async {
        emit(state.copyWith(actionError: failure.message));
        emit(state.copyWith(clearActionError: true));
      },
    );
  }

  String officeName(String officeId) {
    for (final office in state.offices) {
      if (office.id == officeId) return office.name;
    }
    return 'Office';
  }
}
