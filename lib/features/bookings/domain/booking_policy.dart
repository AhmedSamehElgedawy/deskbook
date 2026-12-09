import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/bookings/domain/entities/time_slot.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

class BookingPolicy {
  const BookingPolicy();

  static const int slotMinutes = 30;
  static const int maxSlots = 8;
  static const int _slotMs = slotMinutes * 60 * 1000;

  static String slotId(String roomId, DateTime startUtc) =>
      '${roomId}_${startUtc.toUtc().millisecondsSinceEpoch}';

  static List<String> slotIds(String roomId, DateTime startUtc, int count) {
    final startMs = startUtc.toUtc().millisecondsSinceEpoch;
    return [
      for (var i = 0; i < count; i++) '${roomId}_${startMs + i * _slotMs}',
    ];
  }

  int slotCount(DateTime start, DateTime end) =>
      end.difference(start).inMinutes ~/ slotMinutes;

  bool isAligned(DateTime t) {
    final u = t.toUtc();
    return u.minute % slotMinutes == 0 &&
        u.second == 0 &&
        u.millisecond == 0 &&
        u.microsecond == 0;
  }

  Failure? validate({
    required DateTime start,
    required DateTime end,
    required Office office,
    required DateTime now,
    List<DateTime> busyStarts = const [],
  }) {
    final s = start.toUtc();
    final e = end.toUtc();

    if (!isAligned(s) || !isAligned(e)) {
      return const ValidationFailure('Times must start and end on :00 or :30');
    }
    if (!e.isAfter(s)) {
      return const ValidationFailure('The end must be after the start');
    }
    final count = slotCount(s, e);
    if (count > maxSlots) {
      return const ValidationFailure('A booking can be at most 4 hours');
    }
    if (!s.isAfter(now.toUtc())) {
      return const ValidationFailure('The start must be in the future');
    }

    final ls = s.toLocal();
    final le = e.toLocal();
    final sameDay =
        ls.year == le.year && ls.month == le.month && ls.day == le.day;
    final startMin = ls.hour * 60 + ls.minute;
    final endMin = le.hour * 60 + le.minute;
    if (!sameDay ||
        startMin < office.openingMinutes ||
        endMin > office.closingMinutes) {
      return const ValidationFailure('Outside the office opening hours');
    }

    final busy = busyStarts
        .map((d) => d.toUtc().millisecondsSinceEpoch)
        .toSet();
    final startMs = s.millisecondsSinceEpoch;
    for (var i = 0; i < count; i++) {
      if (busy.contains(startMs + i * _slotMs)) {
        return const ValidationFailure('This time is already booked');
      }
    }
    return null;
  }

  Failure? checkCancel({
    required Booking booking,
    required String userId,
    required bool ownsOffice,
    required DateTime now,
  }) {
    if (booking.isCancelled) {
      return const ValidationFailure('This booking is already cancelled');
    }
    final t = now.toUtc();
    if (userId == booking.userId && t.isBefore(booking.startTime.toUtc())) {
      return null;
    }
    if (ownsOffice && t.isBefore(booking.endTime.toUtc())) {
      return null;
    }
    return const PermissionFailure('This booking can no longer be cancelled');
  }

  List<TimeSlot> daySlots({
    required Office office,
    required DateTime day,
    required Iterable<DateTime> busyStarts,
    required DateTime now,
  }) {
    final busy = busyStarts
        .map((d) => d.toUtc().millisecondsSinceEpoch)
        .toSet();
    final nowUtc = now.toUtc();
    final slots = <TimeSlot>[];
    for (
      var m = office.openingMinutes;
      m + slotMinutes <= office.closingMinutes;
      m += slotMinutes
    ) {
      final start = DateTime(day.year, day.month, day.day, 0, m).toUtc();
      if (!isAligned(start)) continue;
      final free =
          start.isAfter(nowUtc) && !busy.contains(start.millisecondsSinceEpoch);
      slots.add(TimeSlot(start: start, isAvailable: free));
    }
    return slots;
  }
}
