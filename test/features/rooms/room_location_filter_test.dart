import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/location/geo_position.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:deskbook/features/rooms/domain/room_location_filter.dart';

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

void main() {
  final offices = {
    'cairo': office('cairo', city: 'Cairo', lat: 30.0444, lng: 31.2357),
    'alex': office('alex', city: ' alexandria ', lat: 31.2001, lng: 29.9187),
    'aswan': office('aswan', city: 'Aswan', lat: 24.0889, lng: 32.8998),
    'nopin': office('nopin', city: 'cairo'),
    'nothing': office('nothing'),
  };
  final rooms = [
    room('r1', 'aswan'),
    room('r2', 'nopin'),
    room('r3', 'alex'),
    room('r4', 'cairo'),
    room('r5', 'nothing'),
    room('r6', 'unknownOffice'),
  ];
  const nearCairo = GeoPosition(30.05, 31.24);

  test(
    'cities: distinct, trimmed, case-insensitive, sorted, no empty ones',
    () {
      expect(RoomLocationFilter.cities(offices.values), [
        'alexandria',
        'Aswan',
        'Cairo',
      ]);
      expect(RoomLocationFilter.cities(const []), isEmpty);
    },
  );

  test('city filter keeps the rooms of that city (any spelling) and drops rooms without one', () {
    final ids = RoomLocationFilter.apply(
      rooms: rooms,
      offices: offices,
      city: 'Cairo',
    ).map((r) => r.id).toList();
    expect(ids, ['r2', 'r4']);
    expect(
      RoomLocationFilter.apply(rooms: rooms, offices: offices, city: 'Luxor'),
      isEmpty,
    );
  });

  test('no city and no position: the list is returned as it is', () {
    expect(RoomLocationFilter.apply(rooms: rooms, offices: offices), rooms);
  });

  test('near me: nearest first, rooms whose office has no pin go last in their own order', () {
    final ids = RoomLocationFilter.apply(
      rooms: rooms,
      offices: offices,
      from: nearCairo,
    ).map((r) => r.id).toList();
    expect(ids, ['r4', 'r3', 'r1', 'r2', 'r5', 'r6']);
  });

  test('city filter and near me work together', () {
    final ids = RoomLocationFilter.apply(
      rooms: rooms,
      offices: offices,
      city: 'Cairo',
      from: nearCairo,
    ).map((r) => r.id).toList();
    expect(ids, ['r4', 'r2']);
  });

  test('equal distances keep the original order (stable)', () {
    final twin = {
      'a': office('a', lat: 30, lng: 31),
      'b': office('b', lat: 30, lng: 31),
    };
    final list = [room('x', 'b'), room('y', 'a'), room('z', 'b')];
    final ids = RoomLocationFilter.apply(
      rooms: list,
      offices: twin,
      from: const GeoPosition(29, 30),
    ).map((r) => r.id).toList();
    expect(ids, ['x', 'y', 'z']);
  });

  test('distanceKm is null without a pin or an unknown office', () {
    expect(
      RoomLocationFilter.distanceKm(room('r', 'cairo'), offices, nearCairo),
      closeTo(0.6, 0.3),
    );
    expect(
      RoomLocationFilter.distanceKm(room('r', 'nopin'), offices, nearCairo),
      isNull,
    );
    expect(
      RoomLocationFilter.distanceKm(room('r', 'missing'), offices, nearCairo),
      isNull,
    );
  });

  test(
    'location text matches the office address, city or name, in any case',
    () {
      const places = {
        'a': Office(
          id: 'a',
          name: 'Nile Hub',
          address: '12 Tahrir Square',
          ownerId: 'o',
          openingMinutes: 480,
          closingMinutes: 1200,
          city: 'Cairo',
        ),
        'b': Office(
          id: 'b',
          name: 'Delta Desk',
          address: '4 Corniche Road',
          ownerId: 'o',
          openingMinutes: 480,
          closingMinutes: 1200,
          city: 'Alexandria',
        ),
      };
      final list = [room('r1', 'a'), room('r2', 'b'), room('r3', 'missing')];
      List<String> idsFor(String query) => RoomLocationFilter.apply(
        rooms: list,
        offices: places,
        locationQuery: query,
      ).map((r) => r.id).toList();

      expect(idsFor('tahrir'), ['r1']);
      expect(idsFor('  ALEX '), ['r2']);
      expect(idsFor('nile'), ['r1']);
      expect(idsFor('nowhere'), isEmpty);
      expect(idsFor(''), [
        'r1',
        'r2',
        'r3',
      ]);
    },
  );

  test('location text works together with near me', () {
    final ids = RoomLocationFilter.apply(
      rooms: rooms,
      offices: offices,
      locationQuery: 'cairo',
      from: nearCairo,
    ).map((r) => r.id).toList();
    expect(ids, ['r4', 'r2']);
  });
}
