import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/data/firebase_guard.dart';

abstract class RemovalRemoteDataSource {
  Future<void> deleteRoom(String roomId);
  Future<void> deleteOffice(String officeId);
}

class RemovalRemoteDataSourceImpl implements RemovalRemoteDataSource {
  RemovalRemoteDataSourceImpl(this._db);

  final FirebaseFirestore _db;

  static const _server = GetOptions(source: Source.server);

  static const _documentsPerWrite = 10;

  @override
  Future<void> deleteRoom(String roomId) => guardFirebase(() async {
    await _db.runTransaction((tx) async {
      tx.delete(_db.collection('rooms').doc(roomId));
    });
  });

  @override
  Future<void> deleteOffice(String officeId) => guardFirebase(() async {
    final rooms = await _db
        .collection('rooms')
        .where('office_id', isEqualTo: officeId)
        .get(_server);
    final refs = <DocumentReference<Map<String, dynamic>>>[
      for (final room in rooms.docs) room.reference,
      _db.collection('offices').doc(officeId),
    ];
    for (var i = 0; i < refs.length; i += _documentsPerWrite) {
      final end = i + _documentsPerWrite < refs.length
          ? i + _documentsPerWrite
          : refs.length;
      final chunk = refs.sublist(i, end);
      await _db.runTransaction((tx) async {
        for (final ref in chunk) {
          tx.delete(ref);
        }
      });
    }
  });
}
