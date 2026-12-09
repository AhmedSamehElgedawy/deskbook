import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../rooms/domain/entities/office.dart';
import '../../../rooms/domain/entities/room.dart';
import '../../../rooms/domain/usecases/get_office.dart';
import '../../domain/booking_policy.dart';
import '../../domain/usecases/create_booking.dart';
import '../../domain/usecases/get_availability.dart';
import 'book_room_state.dart';

class BookRoomCubit extends Cubit<BookRoomState> {
  BookRoomCubit(this._getOffice, this._getAvailability, this._createBooking)
    : super(BookRoomState(day: _dateOnly(DateTime.now())));

  final GetOffice _getOffice;
  final GetAvailability _getAvailability;
  final CreateBooking _createBooking;

  late Room _room;
  late String _userId;
  Office? _office;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> init(Room room, String userId) async {
    _room = room;
    _userId = userId;
    emit(state.copyWith(status: BookRoomStatus.loading));
    final result = await _getOffice(room.officeId);
    if (isClosed) return;
    await result.when<Future<void>>(
      onSuccess: (office) {
        _office = office;
        return selectDay(state.day);
      },
      onFailure: (failure) async => emit(
        state.copyWith(
          status: BookRoomStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  Future<void> retry() =>
      _office == null ? init(_room, _userId) : selectDay(state.day);

  Future<void> selectDay(DateTime day) async {
    final office = _office;
    if (office == null) return;
    emit(
      state.copyWith(
        day: _dateOnly(day),
        status: BookRoomStatus.loading,
        clearSelection: true,
        clearSubmitError: true,
      ),
    );
    final result = await _getAvailability(
      GetAvailabilityParams(roomId: _room.id, office: office, day: state.day),
    );
    if (isClosed) return;
    result.when<void>(
      onSuccess: (slots) =>
          emit(state.copyWith(status: BookRoomStatus.ready, slots: slots)),
      onFailure: (failure) => emit(
        state.copyWith(
          status: BookRoomStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  void selectStart(DateTime start) {
    final withStart = state.copyWith(selectedStart: start);
    final count = math.max(
      1,
      math.min(state.slotCount, withStart.maxSlotCount),
    );
    emit(withStart.copyWith(slotCount: count));
  }

  void setSlotCount(int count) => emit(state.copyWith(slotCount: count));

  Future<void> submit() async {
    final start = state.selectedStart;
    final office = _office;
    if (start == null || office == null || state.isSubmitting) return;
    emit(state.copyWith(isSubmitting: true, clearSubmitError: true));
    final end = start.add(
      Duration(minutes: BookingPolicy.slotMinutes * state.slotCount),
    );
    final result = await _createBooking(
      CreateBookingParams(
        userId: _userId,
        room: _room,
        office: office,
        start: start,
        end: end,
      ),
    );
    if (isClosed) return;
    await result.when<Future<void>>(
      onSuccess: (_) async =>
          emit(state.copyWith(isSubmitting: false, booked: true)),
      onFailure: (failure) async {
        emit(state.copyWith(isSubmitting: false, submitError: failure.message));
        await selectDay(state.day);
      },
    );
  }
}
