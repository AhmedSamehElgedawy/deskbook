import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/data/firebase_guard.dart';
import '../../../rooms/data/models/office_model.dart';
import '../../../rooms/domain/entities/office.dart';

abstract class OfficeListRemoteDataSource {
  Future<List<Office>> getAllOffices();
}

class OfficeListRemoteDataSourceImpl implements OfficeListRemoteDataSource {
  OfficeListRemoteDataSourceImpl(this._db);

  final FirebaseFirestore _db;

  @override
  Future<List<Office>> getAllOffices() => guardFirebase(() async {
    final snapshot = await _db
        .collection('offices')
        .get(const GetOptions(source: Source.server));
    return snapshot.docs
        .map((d) => OfficeModel.fromFirestore(d.id, d.data()))
        .toList();
  }, retryOnNetwork: true);
}
