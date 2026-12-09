import '../../../../core/data/guard_result.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/booking.dart';
import '../../domain/repositories/booking_repository.dart';
import '../datasources/booking_remote_data_source.dart';

class BookingRepositoryImpl implements BookingRepository {
  BookingRepositoryImpl(this._remote);

  final BookingRemoteDataSource _remote;

  @override
  Future<Result<Booking>> createBooking({
    required String userId,
    required String roomId,
    required String officeId,
    required DateTime start,
    required DateTime end,
  }) => guardResult(
    () => _remote.createBooking(
      userId: userId,
      roomId: roomId,
      officeId: officeId,
      start: start,
      end: end,
    ),
  );

  @override
  Future<Result<Booking>> cancelBooking(Booking booking) =>
      guardResult(() => _remote.cancelBooking(booking));

  @override
  Future<Result<List<Booking>>> bookingsForUser(String userId) =>
      guardResult(() => _remote.bookingsForUser(userId));

  @override
  Future<Result<List<Booking>>> bookingsForOffice(String officeId) =>
      guardResult(() => _remote.bookingsForOffice(officeId));

  @override
  Future<Result<List<DateTime>>> busySlotStarts({
    required String roomId,
    required DateTime from,
    required DateTime to,
  }) => guardResult(
    () => _remote.busySlotStarts(roomId: roomId, from: from, to: to),
  );
}
