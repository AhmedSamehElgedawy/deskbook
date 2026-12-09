import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/auth/domain/entities/app_user.dart';

abstract class AuthRepository {
  Future<Result<AppUser>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  });

  Future<Result<AppUser>> signIn({
    required String email,
    required String password,
  });

  Future<Result<void>> signOut();

  Future<Result<AppUser?>> currentUser();
}
