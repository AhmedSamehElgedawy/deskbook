import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/bookings/domain/repositories/booking_repository.dart';
import 'package:deskbook/features/offices/domain/repositories/removal_repository.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';

List<Booking> bookingsInTheWay(Iterable<Booking> bookings, DateTime now) =>
    bookings
        .where(
          (b) => b.status == BookingStatus.confirmed && b.endTime.isAfter(now),
        )
        .toList();

String _blockedMessage(String what, int count) {
  final bookings = count == 1
      ? '1 upcoming booking'
      : '$count upcoming bookings';
  return 'This $what still has $bookings. Cancel '
      '${count == 1 ? 'it' : 'them'} first, then delete.';
}

class DeleteRoom extends UseCase<void, Room> {
  const DeleteRoom(this._removal, this._bookings, {DateTime Function()? clock})
    : _clockOverride = clock;

  final RemovalRepository _removal;
  final BookingRepository _bookings;
  final DateTime Function()? _clockOverride;

  @override
  Future<Result<void>> call(Room params) async {
    final result = await _bookings.bookingsForOffice(params.officeId);
    if (result is Fail<List<Booking>>) return Fail<void>(result.failure);
    final all = (result as Success<List<Booking>>).value;
    final inTheWay = bookingsInTheWay(
      all.where((b) => b.roomId == params.id),
      (_clockOverride?.call() ?? DateTime.now()).toUtc(),
    );
    if (inTheWay.isNotEmpty) {
      return Fail<void>(
        ValidationFailure(_blockedMessage('room', inTheWay.length)),
      );
    }
    return _removal.deleteRoom(params.id);
  }
}

class DeleteOffice extends UseCase<void, Office> {
  const DeleteOffice(
    this._removal,
    this._bookings, {
    DateTime Function()? clock,
  }) : _clockOverride = clock;

  final RemovalRepository _removal;
  final BookingRepository _bookings;
  final DateTime Function()? _clockOverride;

  @override
  Future<Result<void>> call(Office params) async {
    final result = await _bookings.bookingsForOffice(params.id);
    if (result is Fail<List<Booking>>) return Fail<void>(result.failure);
    final all = (result as Success<List<Booking>>).value;
    final inTheWay = bookingsInTheWay(
      all,
      (_clockOverride?.call() ?? DateTime.now()).toUtc(),
    );
    if (inTheWay.isNotEmpty) {
      return Fail<void>(
        ValidationFailure(_blockedMessage('office', inTheWay.length)),
      );
    }
    return _removal.deleteOffice(params.id);
  }
}
