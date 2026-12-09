import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/location/geo_position.dart';
import 'package:deskbook/features/offices/domain/office_policy.dart';
import 'package:deskbook/features/offices/domain/usecases/manage_office.dart';
import 'package:deskbook/features/owner/presentation/cubit/office_form_cubit.dart';
import 'package:deskbook/features/rooms/data/models/office_model.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

import 'office_fakes.dart';

const pinned = Office(
  id: 'o1',
  name: ' Hub ',
  address: ' Cairo ',
  ownerId: 'ownerN',
  openingMinutes: 480,
  closingMinutes: 1200,
  city: ' Cairo ',
  latitude: 30.0444,
  longitude: 31.2357,
);

Office withLocation({String? city, double? lat, double? lng}) => Office(
  id: '',
  name: 'Hub',
  address: 'Cairo',
  ownerId: 'ownerN',
  openingMinutes: 480,
  closingMinutes: 1200,
  city: city,
  latitude: lat,
  longitude: lng,
);

void main() {
  group('Office entity', () {
    test('position is set only when both coordinates are', () {
      expect(pinned.position, const GeoPosition(30.0444, 31.2357));
      expect(pinned.hasLocation, isTrue);
      expect(validOffice.position, isNull);
      expect(validOffice.hasLocation, isFalse);
      expect(withLocation(lat: 30).hasLocation, isFalse);
    });
  });

  group('OfficeModel', () {
    test('new office with city and pin: the three optional keys are added, trimmed', () {
      final data = OfficeModel.toFirestore(pinned);
      expect(data['city'], 'Cairo');
      expect(data['lat'], 30.0444);
      expect(data['lng'], 31.2357);
      expect(data.keys.toSet(), {
        'name',
        'address',
        'owner_id',
        'opening_time',
        'closing_time',
        'city',
        'lat',
        'lng',
      });
    });

    test('an office without city and pin writes none of the optional keys', () {
      final data = OfficeModel.toFirestore(validOffice);
      expect(data.containsKey('city'), isFalse);
      expect(data.containsKey('lat'), isFalse);
      expect(data.containsKey('lng'), isFalse);
    });

    test(
      'a blank city is not written, and a lone coordinate is never written',
      () {
        final blank = OfficeModel.toFirestore(withLocation(city: '   '));
        expect(blank.containsKey('city'), isFalse);
        final lone = OfficeModel.toFirestore(withLocation(lat: 30));
        expect(lone.containsKey('lat'), isFalse);
        expect(lone.containsKey('lng'), isFalse);
      },
    );

    test('edit fields carry the city and the pin when they are set', () {
      final fields = OfficeModel.toEditFields(pinned);
      expect(fields['city'], 'Cairo');
      expect(fields['lat'], 30.0444);
      expect(fields['lng'], 31.2357);
      expect(fields.containsKey('owner_id'), isFalse);
      expect(fields.containsKey('time_zone'), isFalse);
    });

    test('reading: city and pin round trip; ints count as numbers', () {
      final back = OfficeModel.fromFirestore(
        'o1',
        OfficeModel.toFirestore(pinned),
      );
      expect(back.city, 'Cairo');
      expect(back.latitude, 30.0444);
      expect(back.longitude, 31.2357);
      final ints = OfficeModel.fromFirestore('o2', {
        ...OfficeModel.toFirestore(validOffice),
        'lat': 30,
        'lng': 31,
      });
      expect(ints.latitude, 30.0);
      expect(ints.longitude, 31.0);
    });

    test('reading an old office (no city, no pin) gives nulls', () {
      final old = OfficeModel.fromFirestore(
        'o3',
        OfficeModel.toFirestore(validOffice),
      );
      expect(old.city, isNull);
      expect(old.latitude, isNull);
      expect(old.longitude, isNull);
      expect(old.hasLocation, isFalse);
    });

    test('reading ignores a broken pin: one coordinate, out of range, or not a number', () {
      Office read(Map<String, Object?> extra) => OfficeModel.fromFirestore(
        'o4',
        {...OfficeModel.toFirestore(validOffice), ...extra},
      );
      expect(read({'lat': 30.0}).hasLocation, isFalse);
      expect(read({'lat': 95.0, 'lng': 10.0}).hasLocation, isFalse);
      expect(read({'lat': 'x', 'lng': 10.0}).hasLocation, isFalse);
      expect(read({'city': '  '}).city, isNull);
    });
  });

  group('OfficePolicy', () {
    test('a valid pin and city pass; no pin and no city pass', () {
      expect(
        OfficePolicy.validate(withLocation(city: 'Cairo', lat: 30, lng: 31)),
        isNull,
      );
      expect(OfficePolicy.validate(withLocation()), isNull);
      expect(OfficePolicy.validate(withLocation(lat: 90, lng: 180)), isNull);
      expect(OfficePolicy.validate(withLocation(lat: -90, lng: -180)), isNull);
    });

    test('one coordinate alone is refused', () {
      expect(
        OfficePolicy.validate(withLocation(lat: 30)),
        isA<ValidationFailure>(),
      );
      expect(
        OfficePolicy.validate(withLocation(lng: 31)),
        isA<ValidationFailure>(),
      );
    });

    test('coordinates out of range or not finite are refused', () {
      expect(
        OfficePolicy.validate(withLocation(lat: 90.5, lng: 0)),
        isA<ValidationFailure>(),
      );
      expect(
        OfficePolicy.validate(withLocation(lat: 0, lng: -181)),
        isA<ValidationFailure>(),
      );
      expect(
        OfficePolicy.validate(withLocation(lat: double.nan, lng: 0)),
        isA<ValidationFailure>(),
      );
    });

    test('a city of 60 characters passes, 61 is refused', () {
      expect(OfficePolicy.validate(withLocation(city: 'c' * 60)), isNull);
      expect(
        OfficePolicy.validate(withLocation(city: 'c' * 61)),
        isA<ValidationFailure>(),
      );
    });
  });

  group('Add and edit office keep the city and the pin', () {
    test('AddOffice passes city and pin to the repository, trimmed', () async {
      final repo = FakeOffices();
      final result = await AddOffice(repo)(pinned);
      expect(
        result.when(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      final saved = repo.added.single;
      expect(saved.city, 'Cairo');
      expect(saved.latitude, 30.0444);
      expect(saved.longitude, 31.2357);
    });

    test('UpdateOffice keeps them too, and refuses an invalid pin', () async {
      final repo = FakeOffices();
      await UpdateOffice(repo)(pinned);
      expect(repo.updated.single.latitude, 30.0444);
      final bad = await UpdateOffice(repo)(withLocation(lat: 120, lng: 10));
      expect(bad.when(onSuccess: (_) => false, onFailure: (_) => true), isTrue);
      expect(repo.updated, hasLength(1));
    });
  });

  group('OfficeFormCubit pin', () {
    OfficeFormCubit cubit(FakeOffices repo) =>
        OfficeFormCubit(AddOffice(repo), UpdateOffice(repo));

    test(
      'adding with a pin and a city saves both; no pin saves none',
      () async {
        final repo = FakeOffices();
        final c = cubit(repo);
        addTearDown(c.close);
        c.start(null);
        c.setPin(const GeoPosition(30.0444, 31.2357));
        await c.submit(
          ownerId: 'ownerN',
          name: 'Hub',
          address: 'Cairo',
          city: ' Cairo ',
        );
        expect(repo.added.single.city, 'Cairo');
        expect(repo.added.single.position, const GeoPosition(30.0444, 31.2357));

        final repo2 = FakeOffices();
        final c2 = cubit(repo2);
        addTearDown(c2.close);
        c2.start(null);
        await c2.submit(ownerId: 'ownerN', name: 'Hub', address: 'Cairo');
        expect(repo2.added.single.city, isNull);
        expect(repo2.added.single.hasLocation, isFalse);
      },
    );

    test('editing starts with the office pin, clearPin removes it, setPin changes it', () async {
      final repo = FakeOffices();
      final c = cubit(repo);
      addTearDown(c.close);
      c.start(pinned);
      expect(c.state.pin, const GeoPosition(30.0444, 31.2357));
      c.clearPin();
      expect(c.state.pin, isNull);
      await c.submit(
        existing: pinned,
        ownerId: 'ownerN',
        name: 'Hub',
        address: 'Cairo',
      );
      expect(repo.updated.single.hasLocation, isFalse);
      expect(repo.updated.single.city, isNull);

      c.setPin(const GeoPosition(31.2, 29.9));
      expect(c.state.pin, const GeoPosition(31.2, 29.9));
    });
  });
}
