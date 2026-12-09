import 'package:equatable/equatable.dart';
import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/auth/domain/entities/app_user.dart';
import 'package:deskbook/features/auth/domain/repositories/auth_repository.dart';

class RegisterParams extends Equatable {
  const RegisterParams({
    required this.name,
    required this.email,
    required this.password,
    required this.role,
  });

  final String name;
  final String email;
  final String password;

  final UserRole role;

  @override
  List<Object?> get props => [name, email, password, role];
}

class Register extends UseCase<AppUser, RegisterParams> {
  const Register(this._auth);

  final AuthRepository _auth;

  @override
  Future<Result<AppUser>> call(RegisterParams params) {
    if (params.name.trim().isEmpty) {
      return Future.value(
        Fail<AppUser>(const ValidationFailure('Enter your name')),
      );
    }
    if (!params.email.contains('@')) {
      return Future.value(
        Fail<AppUser>(const ValidationFailure('Enter a valid email')),
      );
    }
    if (params.password.length < 6) {
      return Future.value(
        Fail<AppUser>(
          const ValidationFailure('Password must be at least 6 characters'),
        ),
      );
    }
    return _auth.register(
      name: params.name.trim(),
      email: params.email.trim(),
      password: params.password,
      role: params.role,
    );
  }
}
