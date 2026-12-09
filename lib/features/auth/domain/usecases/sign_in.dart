import 'package:equatable/equatable.dart';
import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/auth/domain/entities/app_user.dart';
import 'package:deskbook/features/auth/domain/repositories/auth_repository.dart';

class SignInParams extends Equatable {
  const SignInParams({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

class SignIn extends UseCase<AppUser, SignInParams> {
  const SignIn(this._auth);

  final AuthRepository _auth;

  @override
  Future<Result<AppUser>> call(SignInParams params) async {
    if (!params.email.contains('@') || params.password.isEmpty) {
      return Fail<AppUser>(
        const ValidationFailure('Enter your email and password'),
      );
    }
    return _auth.signIn(email: params.email.trim(), password: params.password);
  }
}
