import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';

abstract class BookingRepository {
  Future<Result<Booking>> createBooking({
    required String userId,
    required String roomId,
    required String officeId,
    required DateTime start,
    required DateTime end,
  });

  Future<Result<Booking>> cancelBooking(Booking booking);

  Future<Result<List<Booking>>> bookingsForUser(String userId);

  Future<Result<List<Booking>>> bookingsForOffice(String officeId);

  Future<Result<List<DateTime>>> busySlotStarts({
    required String roomId,
    required DateTime from,
    required DateTime to,
  });
}
