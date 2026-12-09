import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../../rooms/domain/entities/room.dart';
import '../../domain/booking_policy.dart';
import '../../domain/entities/booking.dart';
import '../../domain/usecases/cancel_booking.dart';
import '../../domain/usecases/get_bookings.dart';
import 'my_bookings_state.dart';

class MyBookingsCubit extends Cubit<MyBookingsState> {
  MyBookingsCubit(this._getMyBookings, this._cancelBooking)
    : super(const MyBookingsState());

  final GetMyBookings _getMyBookings;
  final CancelBooking _cancelBooking;
  static const _policy = BookingPolicy();

  late AppUser _user;

  Future<void> init(AppUser user) {
    _user = user;
    return load();
  }

  void setRooms(List<Room> rooms) =>
      emit(state.copyWith(rooms: {for (final r in rooms) r.id: r}));

  Future<void> load() async {
    if (state.status != MyBookingsStatus.success) {
      emit(state.copyWith(status: MyBookingsStatus.loading));
    }
    final result = await _getMyBookings(_user.id);
    if (isClosed) return;
    result.when<void>(
      onSuccess: (bookings) => emit(
        state.copyWith(status: MyBookingsStatus.success, bookings: bookings),
      ),
      onFailure: (failure) => emit(
        state.copyWith(
          status: MyBookingsStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  bool canCancel(Booking booking) =>
      _policy.checkCancel(
        booking: booking,
        userId: _user.id,
        ownsOffice: false,
        now: DateTime.now(),
      ) ==
      null;

  String statusLabel(Booking booking) {
    if (booking.isCancelled) return 'Cancelled';
    return booking.endTime.isBefore(DateTime.now().toUtc())
        ? 'Completed'
        : 'Confirmed';
  }

  Future<bool> cancel(Booking booking) async {
    emit(state.copyWith(cancellingId: booking.id, clearActionError: true));
    final result = await _cancelBooking(
      CancelBookingParams(booking: booking, user: _user),
    );
    if (isClosed) return false;
    emit(state.copyWith(clearCancelling: true));
    return result.when<Future<bool>>(
      onSuccess: (cancelled) async {
        emit(
          state.copyWith(
            bookings: [
              for (final b in state.bookings)
                if (b.id == cancelled.id) cancelled else b,
            ],
          ),
        );
        return true;
      },
      onFailure: (failure) async {
        emit(state.copyWith(actionError: failure.message));
        emit(state.copyWith(clearActionError: true));
        return false;
      },
    );
  }
}
