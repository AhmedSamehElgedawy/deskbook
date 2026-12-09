import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/favourites/domain/entities/favourite.dart';

abstract class FavouriteRepository {
  Future<Result<void>> add(Favourite favourite);
  Future<Result<List<Favourite>>> getAll(String userId);
  Future<Result<void>> updateNote(String userId, String roomId, String? note);
  Future<Result<void>> remove(String userId, String roomId);
}
