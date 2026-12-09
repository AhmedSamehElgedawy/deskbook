import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/bookings/domain/entities/booking.dart';
import 'package:deskbook/features/bookings/domain/repositories/booking_repository.dart';
import 'package:deskbook/features/offices/domain/repositories/removal_repository.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';

final deleteNow = DateTime.utc(2026, 12, 7, 12);

Booking bookingEndingAt(
  String id, {
  String roomId = 'r1',
  BookingStatus status = BookingStatus.confirmed,
  required DateTime end,
}) => Booking(
  id: id,
  userId: 'u1',
  roomId: roomId,
  officeId: 'o1',
  startTime: end.subtract(const Duration(hours: 1)),
  endTime: end,
  slotCount: 2,
  slotIds: const [],
  status: status,
  createdAt: DateTime.utc(2026, 1, 1),
);

const deskRoom = Room(
  id: 'r1',
  officeId: 'o1',
  name: 'Desk A',
  type: RoomType.desk,
  capacity: 1,
  amenities: [],
  isActive: true,
);

const deskOffice = Office(
  id: 'o1',
  name: 'Zamalek hub',
  address: 'Zamalek, Cairo',
  ownerId: 'ownerN',
  openingMinutes: 480,
  closingMinutes: 1200,
);

class FakeRemoval implements RemovalRepository {
  final List<String> deletedRooms = [];
  final List<String> deletedOffices = [];

  @override
  Future<Result<void>> deleteRoom(String roomId) async {
    deletedRooms.add(roomId);
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> deleteOffice(String officeId) async {
    deletedOffices.add(officeId);
    return const Success<void>(null);
  }
}

class FakeBookingList implements BookingRepository {
  FakeBookingList(this.result);

  final Result<List<Booking>> result;
  String? askedOffice;

  @override
  Future<Result<List<Booking>>> bookingsForOffice(String officeId) async {
    askedOffice = officeId;
    return result;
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
  Future<Result<Booking>> cancelBooking(Booking booking) =>
      throw UnimplementedError();
  @override
  Future<Result<List<Booking>>> bookingsForUser(String userId) =>
      throw UnimplementedError();
  @override
  Future<Result<List<DateTime>>> busySlotStarts({
    required String roomId,
    required DateTime from,
    required DateTime to,
  }) => throw UnimplementedError();
}
