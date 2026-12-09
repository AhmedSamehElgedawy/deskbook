import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/auth/domain/entities/app_user.dart';
import 'package:deskbook/features/auth/domain/repositories/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.account, this.saved, this.signInFailure});

  final AppUser? account;

  final AppUser? saved;

  final Failure? signInFailure;

  UserRole? registeredRole;
  int signOuts = 0;

  @override
  Future<Result<AppUser>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final failure = signInFailure;
    if (failure != null) return Fail<AppUser>(failure);
    registeredRole = role;
    return Success<AppUser>(
      AppUser(id: 'new', name: name, email: email, role: role),
    );
  }

  @override
  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  }) async {
    final failure = signInFailure;
    if (failure != null) return Fail<AppUser>(failure);
    return Success<AppUser>(account!);
  }

  @override
  Future<Result<void>> signOut() async {
    signOuts++;
    return const Success<void>(null);
  }

  @override
  Future<Result<AppUser?>> currentUser() async => Success<AppUser?>(saved);
}

const userAccount = AppUser(
  id: 'u1',
  name: 'Una User',
  email: 'una@test.dev',
  role: UserRole.user,
);
const ownerAccount = AppUser(
  id: 'o1',
  name: 'Omar Owner',
  email: 'omar@test.dev',
  role: UserRole.owner,
);
