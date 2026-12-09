import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/auth/domain/repositories/auth_repository.dart';

class SignOut extends UseCase<void, NoParams> {
  const SignOut(this._auth);

  final AuthRepository _auth;

  @override
  Future<Result<void>> call(NoParams params) => _auth.signOut();
}
