import 'package:equatable/equatable.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/auth/domain/entities/app_user.dart';
import 'package:deskbook/features/bookings/domain/booking_policy.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/bookings/domain/repositories/booking_repository.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_repository.dart';

class CancelBookingParams extends Equatable {
  const CancelBookingParams({required this.booking, required this.user});

  final Booking booking;
  final AppUser user;

  @override
  List<Object?> get props => [booking, user];
}

class CancelBooking extends UseCase<Booking, CancelBookingParams> {
  CancelBooking(this._bookings, this._rooms, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final BookingRepository _bookings;
  final RoomRepository _rooms;
  final BookingPolicy _policy = const BookingPolicy();
  final DateTime Function() _now;

  @override
  Future<Result<Booking>> call(CancelBookingParams p) async {
    var ownsOffice = false;
    if (p.user.role == UserRole.owner) {
      final officeResult = await _rooms.getOffice(p.booking.officeId);
      if (officeResult is Fail<Office>) {
        return Fail<Booking>(officeResult.failure);
      }
      ownsOffice = (officeResult as Success<Office>).value.ownerId == p.user.id;
    }
    final problem = _policy.checkCancel(
      booking: p.booking,
      userId: p.user.id,
      ownsOffice: ownsOffice,
      now: _now(),
    );
    if (problem != null) return Fail<Booking>(problem);
    return _bookings.cancelBooking(p.booking);
  }
}
