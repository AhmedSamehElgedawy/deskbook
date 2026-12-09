import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/bookings/domain/repositories/booking_repository.dart';

Booking bookingAt(
  DateTime startUtc, {
  String id = 'b1',
  BookingStatus status = BookingStatus.confirmed,
  int slots = 3,
}) => Booking(
  id: id,
  userId: 'u1',
  roomId: 'r1',
  officeId: 'o1',
  startTime: startUtc,
  endTime: startUtc.add(Duration(minutes: 30 * slots)),
  slotCount: slots,
  slotIds: const [],
  status: status,
  createdAt: DateTime.utc(2026, 1, 1),
);

Booking upcoming({BookingStatus status = BookingStatus.confirmed}) {
  final now = DateTime.now().toUtc().add(const Duration(days: 2));
  return bookingAt(
    DateTime.utc(now.year, now.month, now.day, 10),
    status: status,
  );
}

Booking past() {
  final now = DateTime.now().toUtc().subtract(const Duration(days: 2));
  return bookingAt(DateTime.utc(now.year, now.month, now.day, 10));
}

class FakeBookings implements BookingRepository {
  FakeBookings(this.bookings);

  final List<Booking> bookings;
  final List<Booking> cancelled = [];

  @override
  Future<Result<List<Booking>>> bookingsForUser(String userId) async =>
      Success<List<Booking>>(bookings);

  @override
  Future<Result<Booking>> cancelBooking(Booking booking) async {
    cancelled.add(booking);
    return Success<Booking>(booking);
  }

  @override
  Future<Result<Booking>> createBooking({
    required String userId,
    required String roomId,
    required String officeId,
    required DateTime start,
    required DateTime end,
  }) => throw UnimplementedError();
  @override
  Future<Result<List<Booking>>> bookingsForOffice(String officeId) =>
      throw UnimplementedError();
  @override
  Future<Result<List<DateTime>>> busySlotStarts({
    required String roomId,
    required DateTime from,
    required DateTime to,
  }) => throw UnimplementedError();
}
