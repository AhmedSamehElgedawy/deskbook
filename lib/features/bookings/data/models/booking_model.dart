import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/booking.dart';

class BookingModel {
  const BookingModel._();

  static Booking fromFirestore(String id, Map<String, dynamic> data) => Booking(
    id: id,
    userId: data['user_id'] as String? ?? '',
    roomId: data['room_id'] as String? ?? '',
    officeId: data['office_id'] as String? ?? '',
    startTime: _time(data['start_time']),
    endTime: _time(data['end_time']),
    slotCount: (data['slot_count'] as num?)?.toInt() ?? 0,
    slotIds: ((data['slot_ids'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    status: BookingStatus.fromString(data['status'] as String? ?? 'confirmed'),
    createdAt: _time(data['created_at']),
    cancelledAt: data['cancelled_at'] == null
        ? null
        : _time(data['cancelled_at']),
  );

  static DateTime _time(Object? value) => (value as Timestamp).toDate().toUtc();
}
