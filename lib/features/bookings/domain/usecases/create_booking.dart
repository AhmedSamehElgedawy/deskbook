import 'package:equatable/equatable.dart';
import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/bookings/domain/booking_policy.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/bookings/domain/repositories/booking_repository.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';

class CreateBookingParams extends Equatable {
  const CreateBookingParams({
    required this.userId,
    required this.room,
    required this.office,
    required this.start,
    required this.end,
  });

  final String userId;
  final Room room;
  final Office office;
  final DateTime start;
  final DateTime end;

  @override
  List<Object?> get props => [userId, room, office, start, end];
}

class CreateBooking extends UseCase<Booking, CreateBookingParams> {
  CreateBooking(this._bookings, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final BookingRepository _bookings;
  final BookingPolicy _policy = const BookingPolicy();
  final DateTime Function() _now;

  @override
  Future<Result<Booking>> call(CreateBookingParams p) async {
    if (!p.room.isActive) {
      return Fail<Booking>(
        const ValidationFailure('This room is not available'),
      );
    }
    final early = _policy.validate(
      start: p.start,
      end: p.end,
      office: p.office,
      now: _now(),
    );
    if (early != null) return Fail<Booking>(early);

    final busyResult = await _bookings.busySlotStarts(
      roomId: p.room.id,
      from: p.start.toUtc(),
      to: p.end.toUtc(),
    );
    if (busyResult is Fail<List<DateTime>>) {
      return Fail<Booking>(busyResult.failure);
    }
    final busy = (busyResult as Success<List<DateTime>>).value;

    final problem = _policy.validate(
      start: p.start,
      end: p.end,
      office: p.office,
      now: _now(),
      busyStarts: busy,
    );
    if (problem != null) return Fail<Booking>(problem);

    return _bookings.createBooking(
      userId: p.userId,
      roomId: p.room.id,
      officeId: p.office.id,
      start: p.start.toUtc(),
      end: p.end.toUtc(),
    );
  }
}
