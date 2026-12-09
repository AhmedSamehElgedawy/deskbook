import '../domain/entities/booking.dart';

String bookerLabel(String userId) {
  if (userId.isEmpty) return 'Unknown user';
  final short = userId.length <= 6 ? userId : userId.substring(0, 6);
  return 'User $short';
}

String bookingStatusLabel(Booking booking) {
  if (booking.isCancelled) return 'Cancelled';
  return booking.endTime.isBefore(DateTime.now().toUtc())
      ? 'Completed'
      : 'Confirmed';
}
