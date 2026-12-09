import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/auth/domain/entities/app_user.dart';
import 'package:deskbook/features/auth/domain/repositories/auth_repository.dart';

class GetCurrentUser extends UseCase<AppUser?, NoParams> {
  const GetCurrentUser(this._auth);

  final AuthRepository _auth;

  @override
  Future<Result<AppUser?>> call(NoParams params) => _auth.currentUser();
}
