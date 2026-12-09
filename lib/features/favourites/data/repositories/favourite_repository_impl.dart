import '../../../../core/data/guard_result.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/favourite.dart';
import '../../domain/repositories/favourite_repository.dart';
import '../datasources/favourite_local_data_source.dart';

class FavouriteRepositoryImpl implements FavouriteRepository {
  FavouriteRepositoryImpl(this._local);

  final FavouriteLocalDataSource _local;

  @override
  Future<Result<void>> add(Favourite favourite) =>
      guardResult<void>(() => _local.add(favourite));

  @override
  Future<Result<List<Favourite>>> getAll(String userId) =>
      guardResult(() => _local.getAll(userId));

  @override
  Future<Result<void>> updateNote(String userId, String roomId, String? note) =>
      guardResult<void>(() => _local.updateNote(userId, roomId, note));

  @override
  Future<Result<void>> remove(String userId, String roomId) =>
      guardResult<void>(() => _local.remove(userId, roomId));
}
