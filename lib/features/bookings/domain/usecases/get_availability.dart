import 'package:equatable/equatable.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/bookings/domain/booking_policy.dart';
import 'package:deskbook/features/bookings/domain/entities/time_slot.dart';
import 'package:deskbook/features/bookings/domain/repositories/booking_repository.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

class GetAvailabilityParams extends Equatable {
  const GetAvailabilityParams({
    required this.roomId,
    required this.office,
    required this.day,
  });

  final String roomId;
  final Office office;

  final DateTime day;

  @override
  List<Object?> get props => [roomId, office, day];
}

class GetAvailability extends UseCase<List<TimeSlot>, GetAvailabilityParams> {
  GetAvailability(this._bookings, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final BookingRepository _bookings;
  final BookingPolicy _policy = const BookingPolicy();
  final DateTime Function() _now;

  @override
  Future<Result<List<TimeSlot>>> call(GetAvailabilityParams p) async {
    final from = DateTime(p.day.year, p.day.month, p.day.day).toUtc();
    final to = DateTime(p.day.year, p.day.month, p.day.day + 1).toUtc();
    final busyResult = await _bookings.busySlotStarts(
      roomId: p.roomId,
      from: from,
      to: to,
    );
    if (busyResult is Fail<List<DateTime>>) {
      return Fail<List<TimeSlot>>(busyResult.failure);
    }
    final busy = (busyResult as Success<List<DateTime>>).value;
    return Success(
      _policy.daySlots(
        office: p.office,
        day: p.day,
        busyStarts: busy,
        now: _now(),
      ),
    );
  }
}
