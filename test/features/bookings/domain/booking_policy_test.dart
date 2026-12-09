import 'package:flutter_test/flutter_test.dart';
import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/features/bookings/domain/booking_policy.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

DateTime local(int day, int hour, [int minute = 0]) =>
    DateTime(2030, 1, day, hour, minute).toUtc();

const policy = BookingPolicy();
const office = Office(
  id: 'o1',
  name: 'Cairo',
  address: 'Cairo',
  ownerId: 'owner1',
  openingMinutes: 8 * 60,
  closingMinutes: 20 * 60,
);
final now = local(10, 9);

Booking bookingAt(DateTime start, DateTime end, {BookingStatus? status}) =>
    Booking(
      id: 'b1',
      userId: 'u1',
      roomId: 'r1',
      officeId: 'o1',
      startTime: start,
      endTime: end,
      slotCount: policy.slotCount(start, end),
      slotIds: BookingPolicy.slotIds('r1', start, policy.slotCount(start, end)),
      status: status ?? BookingStatus.confirmed,
      createdAt: now,
    );

void main() {
  test('slot arithmetic and alignment', () {
    final start = local(15, 10);
    expect(policy.slotCount(start, local(15, 12)), 4);
    expect(policy.slotCount(start, local(15, 10, 30)), 1);
    expect(BookingPolicy.slotIds('r1', start, 2), [
      'r1_${start.millisecondsSinceEpoch}',
      'r1_${start.millisecondsSinceEpoch + 1800000}',
    ]);
    expect(policy.isAligned(start), isTrue);
    expect(policy.isAligned(local(15, 10, 15)), isFalse);
    expect(policy.isAligned(start.add(const Duration(seconds: 1))), isFalse);
    expect(
      policy.validate(
        start: local(15, 10, 15),
        end: local(15, 11),
        office: office,
        now: now,
      ),
      isA<ValidationFailure>(),
    );
  });

  test('a booking has 1 to 8 slots', () {
    final start = local(15, 10);
    expect(
      policy.validate(
        start: start,
        end: local(15, 14),
        office: office,
        now: now,
      ),
      isNull,
    );
    expect(
      policy.validate(
        start: start,
        end: local(15, 14, 30),
        office: office,
        now: now,
      ),
      isA<ValidationFailure>(),
    );
    expect(
      policy.validate(start: start, end: start, office: office, now: now),
      isA<ValidationFailure>(),
    );
    expect(
      policy.validate(
        start: start,
        end: local(15, 10, 30),
        office: office,
        now: now,
      ),
      isNull,
    );
  });

  test('overlap is rejected, back-to-back is allowed', () {
    final busy = [
      local(15, 10),
      local(15, 10, 30),
    ];
    expect(
      policy.validate(
        start: local(15, 10, 30),
        end: local(15, 11, 30),
        office: office,
        now: now,
        busyStarts: busy,
      ),
      isA<ValidationFailure>(),
    );
    expect(
      policy.validate(
        start: local(15, 11),
        end: local(15, 12),
        office: office,
        now: now,
        busyStarts: busy,
      ),
      isNull,
    );
    expect(
      policy.validate(
        start: local(15, 9),
        end: local(15, 10),
        office: office,
        now: now,
        busyStarts: busy,
      ),
      isNull,
    );
  });

  test('cancellation timing (Option C)', () {
    final start = local(15, 10);
    final end = local(15, 11);
    final b = bookingAt(start, end);
    Failure? check(
      DateTime at, {
      String uid = 'u1',
      bool owner = false,
      Booking? booking,
    }) => policy.checkCancel(
      booking: booking ?? b,
      userId: uid,
      ownsOffice: owner,
      now: at,
    );

    expect(check(local(15, 9, 59)), isNull);
    expect(check(start), isA<PermissionFailure>());
    expect(
      check(local(15, 10, 30)),
      isA<PermissionFailure>(),
    );
    expect(
      check(local(15, 10, 30), uid: 'owner1', owner: true),
      isNull,
    );
    expect(
      check(end, uid: 'owner1', owner: true),
      isA<PermissionFailure>(),
    );
    expect(
      check(local(15, 9), uid: 'u2'),
      isA<PermissionFailure>(),
    );
    expect(
      check(
        local(15, 9),
        booking: bookingAt(start, end, status: BookingStatus.cancelled),
      ),
      isA<ValidationFailure>(),
    );
  });

  test('opening hours and past start are rejected', () {
    expect(
      policy.validate(
        start: local(15, 7, 30),
        end: local(15, 8, 30),
        office: office,
        now: now,
      ),
      isA<ValidationFailure>(),
    );
    expect(
      policy.validate(
        start: local(15, 19, 30),
        end: local(15, 20, 30),
        office: office,
        now: now,
      ),
      isA<ValidationFailure>(),
    );
    expect(
      policy.validate(
        start: local(15, 19, 30),
        end: local(15, 20),
        office: office,
        now: now,
      ),
      isNull,
    );
    expect(
      policy.validate(
        start: local(15, 8),
        end: local(15, 9),
        office: office,
        now: now,
      ),
      isNull,
    );
    expect(
      policy.validate(
        start: local(10, 8),
        end: local(10, 9),
        office: office,
        now: now,
      ),
      isA<ValidationFailure>(),
    );
    expect(
      policy.validate(
        start: local(10, 9),
        end: local(10, 10),
        office: office,
        now: now,
      ),
      isA<ValidationFailure>(),
    );
  });
}
