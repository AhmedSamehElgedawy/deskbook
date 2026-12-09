import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/offices/domain/office_policy.dart';
import 'package:deskbook/features/offices/domain/usecases/manage_office.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

import 'office_fakes.dart';

Office office({
  String name = 'Hub',
  String address = 'Cairo',
  int opening = 480,
  int closing = 1200,
}) => Office(
  id: 'o1',
  name: name,
  address: address,
  ownerId: 'ownerN',
  openingMinutes: opening,
  closingMinutes: closing,
);

void main() {
  test('policy: limits are accepted, one more is refused (same limits as the rules)', () {
    expect(OfficePolicy.validate(office()), isNull);
    expect(
      OfficePolicy.validate(office(name: 'a' * 80, address: 'b' * 200)),
      isNull,
    );
    expect(
      OfficePolicy.validate(office(opening: 0, closing: 23 * 60 + 59)),
      isNull,
    );
    expect(
      OfficePolicy.validate(office(name: 'a' * 81)),
      isA<ValidationFailure>(),
    );
    expect(
      OfficePolicy.validate(office(address: 'b' * 201)),
      isA<ValidationFailure>(),
    );
    expect(
      OfficePolicy.validate(office(name: '   ')),
      isA<ValidationFailure>(),
    );
    expect(
      OfficePolicy.validate(office(address: '')),
      isA<ValidationFailure>(),
    );
  });

  test('policy: opening must be earlier than closing, times must be inside one day', () {
    expect(
      OfficePolicy.validate(office(opening: 1200, closing: 1200)),
      isA<ValidationFailure>(),
    );
    expect(
      OfficePolicy.validate(office(opening: 1260, closing: 480)),
      isA<ValidationFailure>(),
    );
    expect(
      OfficePolicy.validate(office(opening: -1)),
      isA<ValidationFailure>(),
    );
    expect(
      OfficePolicy.validate(office(closing: 24 * 60)),
      isA<ValidationFailure>(),
    );
    expect(OfficePolicy.validate(office(opening: 570, closing: 571)), isNull);
  });

  test('use cases: an invalid office never reaches the repository; a valid one is trimmed', () async {
    final repo = FakeOffices();
    final bad = await AddOffice(repo)(office(name: ' '));
    expect(bad, isA<Fail<Office>>());
    final badEdit = await UpdateOffice(repo)(
      office(opening: 1300, closing: 1200),
    );
    expect(badEdit, isA<Fail<Office>>());
    expect(repo.added, isEmpty);
    expect(repo.updated, isEmpty);

    final ok = await AddOffice(repo)(
      office(name: '  Hub  ', address: ' Cairo '),
    );
    expect(ok, isA<Success<Office>>());
    expect(repo.added.single.name, 'Hub');
    expect(repo.added.single.address, 'Cairo');
    await UpdateOffice(repo)(office(name: ' New '));
    expect(repo.updated.single.name, 'New');
    expect(repo.updated.single.id, 'o1');
  });
}
