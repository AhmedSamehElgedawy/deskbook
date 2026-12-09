import '../../../../core/data/guard_result.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  @override
  Future<Result<AppUser>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) => guardResult(
    () => _remote.register(
      name: name,
      email: email,
      password: password,
      role: role,
    ),
  );

  @override
  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  }) => guardResult(() => _remote.signIn(email: email, password: password));

  @override
  Future<Result<void>> signOut() => guardResult<void>(_remote.signOut);

  @override
  Future<Result<AppUser?>> currentUser() =>
      guardResult<AppUser?>(_remote.currentUser);
}
