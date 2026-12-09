import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/offices/domain/usecases/delete_listing.dart';

import 'delete_fakes.dart';

DeleteRoom _deleteRoom(FakeRemoval removal, List<Booking> bookings) =>
    DeleteRoom(
      removal,
      FakeBookingList(Success<List<Booking>>(bookings)),
      clock: () => deleteNow,
    );

DeleteOffice _deleteOffice(FakeRemoval removal, List<Booking> bookings) =>
    DeleteOffice(
      removal,
      FakeBookingList(Success<List<Booking>>(bookings)),
      clock: () => deleteNow,
    );

void main() {
  final soon = deleteNow.add(const Duration(hours: 5));
  final earlier = deleteNow.subtract(const Duration(days: 1));

  group('bookingsInTheWay', () {
    test('only confirmed bookings that have not ended count', () {
      final list = [
        bookingEndingAt('upcoming', end: soon),
        bookingEndingAt(
          'inProgress',
          end: deleteNow.add(const Duration(minutes: 10)),
        ),
        bookingEndingAt('finished', end: earlier),
        bookingEndingAt('endsNow', end: deleteNow),
        bookingEndingAt(
          'cancelled',
          end: soon,
          status: BookingStatus.cancelled,
        ),
      ];
      expect(bookingsInTheWay(list, deleteNow).map((b) => b.id), [
        'upcoming',
        'inProgress',
      ]);
    });
  });

  group('DeleteRoom', () {
    test('deletes the room when it has no upcoming booking', () async {
      final removal = FakeRemoval();
      final result = await _deleteRoom(removal, [
        bookingEndingAt('old', end: earlier),
        bookingEndingAt(
          'cancelled',
          end: soon,
          status: BookingStatus.cancelled,
        ),
      ])(deskRoom);
      expect(result, isA<Success<void>>());
      expect(removal.deletedRooms, ['r1']);
    });

    test('bookings of OTHER rooms of the office do not block it', () async {
      final removal = FakeRemoval();
      final result = await _deleteRoom(removal, [
        bookingEndingAt('other', roomId: 'r2', end: soon),
      ])(deskRoom);
      expect(result, isA<Success<void>>());
      expect(removal.deletedRooms, ['r1']);
    });

    test(
      'an upcoming booking blocks it, with a message, and nothing is deleted',
      () async {
        final removal = FakeRemoval();
        final result = await _deleteRoom(removal, [
          bookingEndingAt('b1', end: soon),
          bookingEndingAt('b2', end: soon.add(const Duration(days: 1))),
        ])(deskRoom);
        expect(result, isA<Fail<void>>());
        expect(
          (result as Fail<void>).failure,
          const ValidationFailure(
            'This room still has 2 upcoming bookings. Cancel them first, then delete.',
          ),
        );
        expect(removal.deletedRooms, isEmpty);
      },
    );

    test('one booking uses the singular', () async {
      final result = await _deleteRoom(FakeRemoval(), [
        bookingEndingAt('b1', end: soon),
      ])(deskRoom);
      expect(
        (result as Fail<void>).failure.message,
        'This room still has 1 upcoming booking. Cancel it first, then delete.',
      );
    });

    test('a failure while reading the bookings is passed on and nothing is deleted', () async {
      final removal = FakeRemoval();
      final useCase = DeleteRoom(
        removal,
        FakeBookingList(const Fail<List<Booking>>(NetworkFailure())),
        clock: () => deleteNow,
      );
      final result = await useCase(deskRoom);
      expect((result as Fail<void>).failure, const NetworkFailure());
      expect(removal.deletedRooms, isEmpty);
    });

    test('it asks for the bookings of the room\'s office', () async {
      final bookings = FakeBookingList(const Success<List<Booking>>([]));
      await DeleteRoom(FakeRemoval(), bookings, clock: () => deleteNow)(
        deskRoom,
      );
      expect(bookings.askedOffice, 'o1');
    });
  });

  group('DeleteOffice', () {
    test(
      'deletes the office when none of its rooms has an upcoming booking',
      () async {
        final removal = FakeRemoval();
        final result = await _deleteOffice(removal, [
          bookingEndingAt('old', end: earlier),
        ])(deskOffice);
        expect(result, isA<Success<void>>());
        expect(removal.deletedOffices, ['o1']);
      },
    );

    test('an upcoming booking in ANY room blocks it', () async {
      final removal = FakeRemoval();
      final result = await _deleteOffice(removal, [
        bookingEndingAt('b', roomId: 'r9', end: soon),
      ])(deskOffice);
      expect(
        (result as Fail<void>).failure.message,
        'This office still has 1 upcoming booking. Cancel it first, then delete.',
      );
      expect(removal.deletedOffices, isEmpty);
    });
  });
}
