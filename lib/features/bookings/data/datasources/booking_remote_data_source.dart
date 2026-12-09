import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/data/firebase_guard.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/booking_policy.dart';
import '../../domain/entities/booking.dart';
import '../models/booking_model.dart';

abstract class BookingRemoteDataSource {
  Future<Booking> createBooking({
    required String userId,
    required String roomId,
    required String officeId,
    required DateTime start,
    required DateTime end,
  });
  Future<Booking> cancelBooking(Booking booking);
  Future<List<Booking>> bookingsForUser(String userId);
  Future<List<Booking>> bookingsForOffice(String officeId);
  Future<List<DateTime>> busySlotStarts({
    required String roomId,
    required DateTime from,
    required DateTime to,
  });
}

class BookingRemoteDataSourceImpl implements BookingRemoteDataSource {
  BookingRemoteDataSourceImpl(this._db);

  final FirebaseFirestore _db;

  static const _server = GetOptions(source: Source.server);
  static const _policy = BookingPolicy();
  static const _writeTimeout = Duration(seconds: 30);

  Future<bool> _exists(String collection, String id) async {
    try {
      final doc = await _db
          .collection(collection)
          .doc(id)
          .get(_server)
          .timeout(const Duration(seconds: 8));
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _isCancelled(String bookingId) async {
    try {
      final doc = await _db
          .collection('bookings')
          .doc(bookingId)
          .get(_server)
          .timeout(const Duration(seconds: 8));
      return doc.data()?['status'] == 'cancelled';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Booking> createBooking({
    required String userId,
    required String roomId,
    required String officeId,
    required DateTime start,
    required DateTime end,
  }) async {
    final startUtc = start.toUtc();
    final endUtc = end.toUtc();
    final count = _policy.slotCount(startUtc, endUtc);
    final slotIds = BookingPolicy.slotIds(roomId, startUtc, count);
    final createdAt = DateTime.now().toUtc();
    final ref = _db.collection('bookings').doc();

    try {
      await guardFirebase(
        () => _db.runTransaction((tx) async {
          tx.set(ref, {
            'user_id': userId,
            'room_id': roomId,
            'office_id': officeId,
            'start_time': Timestamp.fromDate(startUtc),
            'end_time': Timestamp.fromDate(endUtc),
            'slot_count': count,
            'slot_ids': slotIds,
            'status': 'confirmed',
            'created_at': Timestamp.fromDate(createdAt),
            'cancelled_at': null,
          });
          for (var i = 0; i < count; i++) {
            tx.set(_db.collection('slots').doc(slotIds[i]), {
              'room_id': roomId,
              'booking_id': ref.id,
              'user_id': userId,
              'start_time': Timestamp.fromDate(
                startUtc.add(Duration(minutes: BookingPolicy.slotMinutes * i)),
              ),
            });
          }
        }),
        timeout: _writeTimeout,
      );
    } on PermissionException {
      throw const PermissionException(
        'Could not book: the time may have just been taken',
      );
    } on NetworkException {
      if (!await _exists('bookings', ref.id)) rethrow;
    }

    return Booking(
      id: ref.id,
      userId: userId,
      roomId: roomId,
      officeId: officeId,
      startTime: startUtc,
      endTime: endUtc,
      slotCount: count,
      slotIds: slotIds,
      status: BookingStatus.confirmed,
      createdAt: createdAt,
    );
  }

  @override
  Future<Booking> cancelBooking(Booking booking) async {
    final cancelledAt = DateTime.now().toUtc();
    try {
      await guardFirebase(
        () => _db.runTransaction((tx) async {
          tx.update(_db.collection('bookings').doc(booking.id), {
            'status': 'cancelled',
            'cancelled_at': Timestamp.fromDate(cancelledAt),
          });
          for (final slotId in booking.slotIds) {
            tx.delete(_db.collection('slots').doc(slotId));
          }
        }),
        timeout: _writeTimeout,
      );
    } on PermissionException {
      throw const PermissionException(
        'This booking can no longer be cancelled',
      );
    } on NetworkException {
      if (!await _isCancelled(booking.id)) rethrow;
    }
    return Booking(
      id: booking.id,
      userId: booking.userId,
      roomId: booking.roomId,
      officeId: booking.officeId,
      startTime: booking.startTime,
      endTime: booking.endTime,
      slotCount: booking.slotCount,
      slotIds: booking.slotIds,
      status: BookingStatus.cancelled,
      createdAt: booking.createdAt,
      cancelledAt: cancelledAt,
    );
  }

  @override
  Future<List<Booking>> bookingsForUser(String userId) =>
      guardFirebase(() async {
        final snapshot = await _db
            .collection('bookings')
            .where('user_id', isEqualTo: userId)
            .orderBy('start_time', descending: true)
            .get(_server);
        return snapshot.docs
            .map((d) => BookingModel.fromFirestore(d.id, d.data()))
            .toList();
      }, retryOnNetwork: true);

  @override
  Future<List<Booking>> bookingsForOffice(String officeId) =>
      guardFirebase(() async {
        final snapshot = await _db
            .collection('bookings')
            .where('office_id', isEqualTo: officeId)
            .orderBy('start_time', descending: true)
            .get(_server);
        return snapshot.docs
            .map((d) => BookingModel.fromFirestore(d.id, d.data()))
            .toList();
      }, retryOnNetwork: true);

  @override
  Future<List<DateTime>> busySlotStarts({
    required String roomId,
    required DateTime from,
    required DateTime to,
  }) => guardFirebase(() async {
    final snapshot = await _db
        .collection('slots')
        .where('room_id', isEqualTo: roomId)
        .where(
          'start_time',
          isGreaterThanOrEqualTo: Timestamp.fromDate(from.toUtc()),
        )
        .where('start_time', isLessThan: Timestamp.fromDate(to.toUtc()))
        .orderBy('start_time')
        .get(_server);
    return snapshot.docs
        .map((d) => (d.data()['start_time'] as Timestamp).toDate().toUtc())
        .toList();
  }, retryOnNetwork: true);
}
