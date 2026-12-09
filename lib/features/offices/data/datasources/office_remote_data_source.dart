import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/data/firebase_guard.dart';
import '../../../rooms/data/models/office_model.dart';
import '../../../rooms/domain/entities/office.dart';

abstract class OfficeRemoteDataSource {
  Future<Office> addOffice(Office office);
  Future<Office> updateOffice(Office office);
}

class OfficeRemoteDataSourceImpl implements OfficeRemoteDataSource {
  OfficeRemoteDataSourceImpl(this._db);

  final FirebaseFirestore _db;

  @override
  Future<Office> addOffice(Office office) => guardFirebase(() async {
    final ref = _db.collection('offices').doc();
    await _db.runTransaction((tx) async {
      tx.set(ref, OfficeModel.toFirestore(office));
    });
    return Office(
      id: ref.id,
      name: office.name,
      address: office.address,
      ownerId: office.ownerId,
      openingMinutes: office.openingMinutes,
      closingMinutes: office.closingMinutes,
      city: office.city,
      latitude: office.latitude,
      longitude: office.longitude,
      coverImage: office.coverImage,
    );
  });

  @override
  Future<Office> updateOffice(Office office) => guardFirebase(() async {
    final ref = _db.collection('offices').doc(office.id);
    await _db.runTransaction((tx) async {
      tx.update(ref, OfficeModel.toEditFields(office, forUpdate: true));
    });
    return office;
  });
}
