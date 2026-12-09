import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/bookings/domain/repositories/booking_repository.dart';

List<Booking> _newestFirst(List<Booking> list) =>
    [...list]..sort((a, b) => b.startTime.compareTo(a.startTime));

class GetMyBookings extends UseCase<List<Booking>, String> {
  const GetMyBookings(this._bookings);

  final BookingRepository _bookings;

  @override
  Future<Result<List<Booking>>> call(String params) async {
    final result = await _bookings.bookingsForUser(params);
    if (result is Fail<List<Booking>>) return result;
    return Success(_newestFirst((result as Success<List<Booking>>).value));
  }
}

class GetOfficeBookings extends UseCase<List<Booking>, List<String>> {
  const GetOfficeBookings(this._bookings);

  final BookingRepository _bookings;

  @override
  Future<Result<List<Booking>>> call(List<String> params) async {
    final results = await Future.wait([
      for (final officeId in params) _bookings.bookingsForOffice(officeId),
    ]);
    final all = <Booking>[];
    for (final result in results) {
      if (result is Fail<List<Booking>>) return result;
      all.addAll((result as Success<List<Booking>>).value);
    }
    return Success(_newestFirst(all));
  }
}
