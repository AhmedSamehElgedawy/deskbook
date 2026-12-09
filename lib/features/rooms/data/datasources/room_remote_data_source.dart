import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/data/firebase_guard.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/office.dart';
import '../../domain/entities/room.dart';
import '../models/office_model.dart';
import '../models/room_model.dart';

abstract class RoomRemoteDataSource {
  Future<List<Room>> getRooms();
  Future<Office> getOffice(String officeId);
  Future<List<Office>> getOwnedOffices(String ownerId);
  Future<Room> addRoom(Room room);
  Future<Room> updateRoom(Room room);
}

class RoomRemoteDataSourceImpl implements RoomRemoteDataSource {
  RoomRemoteDataSourceImpl(this._db);

  final FirebaseFirestore _db;

  static const _server = GetOptions(source: Source.server);

  final Map<String, Future<List<Office>>> _ownedOfficeLoads = {};

  @override
  Future<List<Room>> getRooms() => guardFirebase(() async {
    final snapshot = await _db.collection('rooms').get(_server);
    return snapshot.docs
        .map((d) => RoomModel.fromFirestore(d.id, d.data()))
        .toList();
  });

  @override
  Future<Office> getOffice(String officeId) => guardFirebase(() async {
    final snapshot = await _db.collection('offices').doc(officeId).get(_server);
    final data = snapshot.data();
    if (data == null) throw const ServerException('Office not found');
    return OfficeModel.fromFirestore(snapshot.id, data);
  }, retryOnNetwork: true);

  @override
  Future<List<Office>> getOwnedOffices(String ownerId) {
    final existing = _ownedOfficeLoads[ownerId];
    if (existing != null) return existing;

    final request = guardFirebase(() async {
      final snapshot = await _db
          .collection('offices')
          .where('owner_id', isEqualTo: ownerId)
          .get(_server);
      return snapshot.docs
          .map((d) => OfficeModel.fromFirestore(d.id, d.data()))
          .toList();
    });
    _ownedOfficeLoads[ownerId] = request;
    return request.whenComplete(() {
      if (identical(_ownedOfficeLoads[ownerId], request)) {
        _ownedOfficeLoads.remove(ownerId);
      }
    });
  }

  @override
  Future<Room> addRoom(Room room) => guardFirebase(() async {
    final ref = _db.collection('rooms').doc();
    await _db.runTransaction((tx) async {
      tx.set(ref, RoomModel.toFirestore(room));
    });
    return Room(
      id: ref.id,
      officeId: room.officeId,
      name: room.name,
      type: room.type,
      capacity: room.capacity,
      amenities: room.amenities,
      isActive: room.isActive,
      images: room.images,
      pricePerHour: room.pricePerHour,
    );
  });

  @override
  Future<Room> updateRoom(Room room) => guardFirebase(() async {
    final ref = _db.collection('rooms').doc(room.id);
    await _db.runTransaction((tx) async {
      tx.set(ref, RoomModel.toFirestore(room));
    });
    return room;
  });
}
