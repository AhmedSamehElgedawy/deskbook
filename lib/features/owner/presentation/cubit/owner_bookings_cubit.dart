import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../bookings/domain/booking_policy.dart';
import '../../../bookings/domain/entities/booking.dart';
import '../../../bookings/domain/usecases/cancel_booking.dart';
import '../../../bookings/domain/usecases/get_bookings.dart';
import '../../../bookings/presentation/cubit/my_bookings_state.dart';
import '../../../rooms/domain/entities/office.dart';
import '../../../rooms/domain/entities/room.dart';
import '../../../rooms/domain/usecases/get_owned_offices.dart';

class OwnerBookingsCubit extends Cubit<MyBookingsState> {
  OwnerBookingsCubit(
    this._getOwnedOffices,
    this._getOfficeBookings,
    this._cancelBooking,
  ) : super(const MyBookingsState());

  final GetOwnedOffices _getOwnedOffices;
  final GetOfficeBookings _getOfficeBookings;
  final CancelBooking _cancelBooking;
  static const _policy = BookingPolicy();

  late AppUser _owner;

  Future<void> init(AppUser owner) {
    _owner = owner;
    return load();
  }

  void setRooms(List<Room> rooms) =>
      emit(state.copyWith(rooms: {for (final r in rooms) r.id: r}));

  Future<void> load({bool forceServer = false}) async {
    if (state.status != MyBookingsStatus.success) {
      emit(state.copyWith(status: MyBookingsStatus.loading));
    }
    final officesResult = forceServer
        ? await _getOwnedOffices.callFresh(_owner.id)
        : await _getOwnedOffices(_owner.id);
    if (isClosed) return;
    if (officesResult is Fail<List<Office>>) {
      emit(
        state.copyWith(
          status: MyBookingsStatus.failure,
          errorMessage: officesResult.failure.message,
        ),
      );
      return;
    }
    final officeIds = (officesResult as Success<List<Office>>).value
        .map((o) => o.id)
        .toList();
    final result = await _getOfficeBookings(officeIds);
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
        userId: _owner.id,
        ownsOffice: true,
        now: DateTime.now(),
      ) ==
      null;

  Future<void> cancel(Booking booking) async {
    emit(state.copyWith(cancellingId: booking.id, clearActionError: true));
    final result = await _cancelBooking(
      CancelBookingParams(booking: booking, user: _owner),
    );
    if (isClosed) return;
    emit(state.copyWith(clearCancelling: true));
    await result.when<Future<void>>(
      onSuccess: (cancelled) async => emit(
        state.copyWith(
          bookings: [
            for (final b in state.bookings)
              if (b.id == cancelled.id) cancelled else b,
          ],
        ),
      ),
      onFailure: (failure) async {
        emit(state.copyWith(actionError: failure.message));
        emit(state.copyWith(clearActionError: true));
      },
    );
  }
}
