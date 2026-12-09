import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/location/geo_position.dart';
import 'package:deskbook/core/location/location_service.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/offices/domain/repositories/office_directory.dart';
import 'package:deskbook/features/offices/domain/usecases/get_all_offices.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_repository.dart';
import 'package:deskbook/features/rooms/domain/usecases/filter_rooms.dart';
import 'package:deskbook/features/rooms/domain/usecases/get_rooms.dart';
import 'package:deskbook/features/rooms/presentation/cubit/rooms_cubit.dart';

class _Rooms implements RoomRepository {
  _Rooms(this.rooms);

  final List<Room> rooms;

  @override
  Future<Result<List<Room>>> getRooms({bool forceServer = false}) async =>
      Success<List<Room>>(rooms);
  @override
  Future<Result<Office>> getOffice(String officeId) =>
      throw UnimplementedError();
  @override
  Future<Result<List<Office>>> getOwnedOffices(
    String ownerId, {
    bool forceServer = false,
  }) => throw UnimplementedError();
  @override
  Future<Result<Room>> addRoom(Room room) => throw UnimplementedError();
  @override
  Future<Result<Room>> updateRoom(Room room) => throw UnimplementedError();
}

class _Directory implements OfficeDirectory {
  _Directory(this.result);

  final Result<List<Office>> result;

  @override
  Future<Result<List<Office>>> getAllOffices() async => result;
}

class _Location implements LocationService {
  _Location(this.result);

  final Result<GeoPosition> result;
  int calls = 0;

  @override
  Future<Result<GeoPosition>> currentPosition() async {
    calls++;
    return result;
  }
}

Office office(String id, {String? city, double? lat, double? lng}) => Office(
  id: id,
  name: 'Office $id',
  address: 'Somewhere',
  ownerId: 'o',
  openingMinutes: 480,
  closingMinutes: 1200,
  city: city,
  latitude: lat,
  longitude: lng,
);

Room room(String id, String officeId) => Room(
  id: id,
  officeId: officeId,
  name: 'Room $id',
  type: RoomType.desk,
  capacity: 2,
  amenities: const [],
  isActive: true,
);

final rooms = [
  room('far', 'aswan'),
  room('nopin', 'plain'),
  room('near', 'cairo'),
];
final offices = [
  office('cairo', city: 'Cairo', lat: 30.0444, lng: 31.2357),
  office('aswan', city: 'Aswan', lat: 24.0889, lng: 32.8998),
  office('plain', city: 'Cairo'),
];
const nearCairo = GeoPosition(30.05, 31.24);

RoomsCubit makeCubit({
  Result<List<Office>>? officesResult,
  LocationService? location,
  bool withOffices = true,
}) {
  final cubit = RoomsCubit(
    GetRooms(_Rooms(rooms)),
    const FilterRooms(),
    getOffices: withOffices
        ? GetAllOffices(
            _Directory(officesResult ?? Success<List<Office>>(offices)),
          )
        : null,
    location: location,
  );
  addTearDown(cubit.close);
  return cubit;
}

List<String> ids(RoomsCubit c) =>
    c.state.visibleRooms.map((r) => r.id).toList();

void main() {
  test(
    'load: rooms and offices arrive, the city list is built from the offices',
    () async {
      final cubit = makeCubit();
      await cubit.load();
      expect(ids(cubit), ['far', 'nopin', 'near']);
      expect(cubit.state.cities, ['Aswan', 'Cairo']);
      expect(cubit.state.status.name, 'success');
    },
  );

  test(
    'city filter keeps the rooms of that city; null shows every city again',
    () async {
      final cubit = makeCubit();
      await cubit.load();
      await cubit.setCity('Cairo');
      expect(ids(cubit), ['nopin', 'near']);
      await cubit.setCity(null);
      expect(ids(cubit), ['far', 'nopin', 'near']);
    },
  );

  test(
    'near me: sorted nearest first, distances only for offices with a pin',
    () async {
      final location = _Location(const Success<GeoPosition>(nearCairo));
      final cubit = makeCubit(location: location);
      await cubit.load();
      await cubit.setNearMe(true);
      expect(location.calls, 1);
      expect(cubit.state.nearMe, isTrue);
      expect(cubit.state.locating, isFalse);
      expect(ids(cubit), ['near', 'far', 'nopin']);
      expect(
        cubit.state.distanceKmFor(room('near', 'cairo')),
        closeTo(0.7, 0.3),
      );
      expect(cubit.state.distanceKmFor(room('nopin', 'plain')), isNull);
    },
  );

  test('near me works together with the city filter', () async {
    final cubit = makeCubit(
      location: _Location(const Success<GeoPosition>(nearCairo)),
    );
    await cubit.load();
    await cubit.setNearMe(true);
    await cubit.setCity('Cairo');
    expect(ids(cubit), ['near', 'nopin']);
  });

  test('near me off: the original order and no distances', () async {
    final cubit = makeCubit(
      location: _Location(const Success<GeoPosition>(nearCairo)),
    );
    await cubit.load();
    await cubit.setNearMe(true);
    await cubit.setNearMe(false);
    expect(cubit.state.nearMe, isFalse);
    expect(ids(cubit), ['far', 'nopin', 'near']);
    expect(cubit.state.distanceKmFor(room('near', 'cairo')), isNull);
  });

  test('permission denied: near me stays off, the message is set, the city filter still works', () async {
    final cubit = makeCubit(
      location: _Location(
        const Fail<GeoPosition>(
          PermissionFailure('Location permission was not given'),
        ),
      ),
    );
    await cubit.load();
    await cubit.setNearMe(true);
    expect(cubit.state.nearMe, isFalse);
    expect(cubit.state.locating, isFalse);
    expect(cubit.state.locationMessage, 'Location permission was not given');
    expect(ids(cubit), ['far', 'nopin', 'near']);

    await cubit.setCity('Aswan');
    expect(ids(cubit), ['far']);
    expect(cubit.state.locationMessage, isNull);
  });

  test(
    'offices that fail to load do not break the rooms: no cities, no distances',
    () async {
      final cubit = makeCubit(
        officesResult: const Fail<List<Office>>(NetworkFailure()),
        location: _Location(const Success<GeoPosition>(nearCairo)),
      );
      await cubit.load();
      expect(ids(cubit), ['far', 'nopin', 'near']);
      expect(cubit.state.cities, isEmpty);
      await cubit.setNearMe(true);
      expect(ids(cubit), ['far', 'nopin', 'near']);
    },
  );

  test(
    'without a location service near me does nothing; the rest still works',
    () async {
      final cubit = makeCubit(withOffices: false);
      await cubit.load();
      await cubit.setNearMe(true);
      expect(cubit.state.nearMe, isFalse);
      expect(ids(cubit), ['far', 'nopin', 'near']);
      await cubit.setQuery('near');
      expect(ids(cubit), ['near']);
    },
  );

  test(
    'location text filter keeps matching offices; an empty text clears it',
    () async {
      final cubit = makeCubit();
      await cubit.load();
      await cubit.setLocationQuery('aswan');
      expect(ids(cubit), ['far']);
      await cubit.setLocationQuery('  cairo ');
      expect(cubit.state.locationQuery, 'cairo');
      expect(ids(cubit), ['nopin', 'near']);
      await cubit.setLocationQuery('');
      expect(ids(cubit), ['far', 'nopin', 'near']);
    },
  );

  test('location text filter works together with near me', () async {
    final cubit = makeCubit(
      location: _Location(const Success<GeoPosition>(nearCairo)),
    );
    await cubit.load();
    await cubit.setNearMe(true);
    await cubit.setLocationQuery('cairo');
    expect(ids(cubit), ['near', 'nopin']);
  });
}
