import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/favourites/domain/entities/favourite.dart';
import 'package:deskbook/features/favourites/domain/repositories/favourite_repository.dart';

const int maxNoteLength = 200;

class AddFavourite extends UseCase<void, Favourite> {
  const AddFavourite(this._repo);

  final FavouriteRepository _repo;

  @override
  Future<Result<void>> call(Favourite params) async {
    if ((params.note ?? '').length > maxNoteLength) {
      return Fail<void>(const ValidationFailure('Note is too long'));
    }
    return _repo.add(params);
  }
}

class GetFavourites extends UseCase<List<Favourite>, String> {
  const GetFavourites(this._repo);

  final FavouriteRepository _repo;

  @override
  Future<Result<List<Favourite>>> call(String params) => _repo.getAll(params);
}

class UpdateFavouriteNote extends UseCase<void, Favourite> {
  const UpdateFavouriteNote(this._repo);

  final FavouriteRepository _repo;

  @override
  Future<Result<void>> call(Favourite params) async {
    if ((params.note ?? '').length > maxNoteLength) {
      return Fail<void>(const ValidationFailure('Note is too long'));
    }
    return _repo.updateNote(params.userId, params.roomId, params.note);
  }
}

class RemoveFavourite extends UseCase<void, Favourite> {
  const RemoveFavourite(this._repo);

  final FavouriteRepository _repo;

  @override
  Future<Result<void>> call(Favourite params) =>
      _repo.remove(params.userId, params.roomId);
}
