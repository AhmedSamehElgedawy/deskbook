import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/location/geo_position.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../offices/domain/usecases/get_all_offices.dart';
import '../../domain/entities/office.dart';
import '../../domain/entities/room.dart';
import '../../domain/room_location_filter.dart';
import '../../domain/usecases/filter_rooms.dart';
import '../../domain/usecases/get_rooms.dart';
import 'rooms_state.dart';

class RoomsCubit extends Cubit<RoomsState> {
  RoomsCubit(
    this._getRooms,
    this._filterRooms, {
    this._getOffices,
    this._location,
  }) : super(const RoomsState());

  final GetRooms _getRooms;
  final FilterRooms _filterRooms;
  final GetAllOffices? _getOffices;
  final LocationService? _location;

  Future<void> load({bool forceServer = false}) async {
    emit(state.copyWith(status: RoomsStatus.loading, clearError: true));
    final roomsFuture = forceServer
        ? _getRooms.callFresh()
        : _getRooms(const NoParams());
    final officesFuture = _getOffices?.call(const NoParams());
    final result = await roomsFuture;
    if (isClosed) return;
    if (result is Success<List<Room>>) {
      await _apply(
        state.copyWith(
          status: RoomsStatus.success,
          allRooms: result.value,
          clearError: true,
        ),
      );
      if (officesFuture != null) {
        final officeResult = await officesFuture;
        if (isClosed) return;
        if (officeResult is Success<List<Office>>) {
          await _apply(
            state.copyWith(
              offices: {for (final o in officeResult.value) o.id: o},
            ),
          );
        }
      }
    } else if (result is Fail<List<Room>>) {
      emit(
        state.copyWith(
          status: RoomsStatus.failure,
          allRooms: const [],
          visibleRooms: const [],
          errorMessage: result.failure.message,
        ),
      );
    }
  }

  Future<void> setQuery(String query) => _apply(state.copyWith(query: query));

  Future<void> setType(RoomType? type) => _apply(
    type == null ? state.copyWith(clearType: true) : state.copyWith(type: type),
  );

  Future<void> setMinCapacity(int minCapacity) =>
      _apply(state.copyWith(minCapacity: minCapacity));

  Future<void> setCity(String? city) => _apply(
    city == null
        ? state.copyWith(clearCity: true, clearLocationMessage: true)
        : state.copyWith(city: city, clearLocationMessage: true),
  );

  Future<void> setLocationQuery(String text) =>
      _apply(state.copyWith(locationQuery: text.trim()));

  Future<void> setNearMe(bool on) async {
    if (!on) {
      await _apply(
        state.copyWith(
          nearMe: false,
          locating: false,
          clearLocationMessage: true,
        ),
      );
      return;
    }
    final service = _location;
    if (service == null) return;
    emit(state.copyWith(locating: true, clearLocationMessage: true));
    final result = await service.currentPosition();
    if (isClosed) return;
    if (result is Success<GeoPosition>) {
      await _apply(
        state.copyWith(
          nearMe: true,
          locating: false,
          userPosition: result.value,
        ),
      );
    } else if (result is Fail<GeoPosition>) {
      emit(
        state.copyWith(
          nearMe: false,
          locating: false,
          locationMessage: result.failure.message,
        ),
      );
    }
  }

  Future<void> _apply(RoomsState next) async {
    final filtered = await _filterRooms(
      FilterRoomsParams(
        rooms: next.allRooms,
        query: next.query,
        type: next.type,
        minCapacity: next.minCapacity,
      ),
    );
    final base = filtered is Success<List<Room>>
        ? filtered.value
        : next.allRooms;
    final visible = RoomLocationFilter.apply(
      rooms: base,
      offices: next.offices,
      city: next.city,
      locationQuery: next.locationQuery,
      from: next.nearMe ? next.userPosition : null,
    );
    if (isClosed) return;
    emit(next.copyWith(visibleRooms: visible));
  }
}
