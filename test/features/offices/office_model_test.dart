import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/format/time_format.dart';
import 'package:deskbook/features/rooms/data/models/office_model.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

const office = Office(
  id: 'o1',
  name: ' Hub ',
  address: ' Cairo ',
  ownerId: 'ownerN',
  openingMinutes: 7 * 60 + 5,
  closingMinutes: 18 * 60,
);

void main() {
  test('formatMinutes writes HH:mm with leading zeros', () {
    expect(formatMinutes(0), '00:00');
    expect(formatMinutes(480), '08:00');
    expect(formatMinutes(7 * 60 + 5), '07:05');
    expect(formatMinutes(23 * 60 + 59), '23:59');
  });

  test('new office: exactly the five keys the rules require, no time_zone', () {
    expect(OfficeModel.toFirestore(office), {
      'name': 'Hub',
      'address': 'Cairo',
      'owner_id': 'ownerN',
      'opening_time': '07:05',
      'closing_time': '18:00',
    });
  });

  test('edit: only the four editable fields; owner_id and time_zone are never sent', () {
    final fields = OfficeModel.toEditFields(office);
    expect(fields.keys.toSet(), {
      'name',
      'address',
      'opening_time',
      'closing_time',
    });
    expect(fields['opening_time'], '07:05');
  });

  test('a stored office reads back the same minutes (round trip) and ignores time_zone', () {
    final stored = {
      ...OfficeModel.toFirestore(office),
      'time_zone': 'Africa/Cairo',
    };
    final back = OfficeModel.fromFirestore('o1', stored);
    expect(back.openingMinutes, office.openingMinutes);
    expect(back.closingMinutes, office.closingMinutes);
    expect(back.ownerId, 'ownerN');
  });
}
