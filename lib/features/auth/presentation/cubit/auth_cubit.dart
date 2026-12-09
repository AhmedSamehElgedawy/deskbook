import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/get_current_user.dart';
import '../../domain/usecases/register.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_out.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._signIn, this._register, this._signOut, this._getCurrentUser)
    : super(const AuthState.checking());

  final SignIn _signIn;
  final Register _register;
  final SignOut _signOut;
  final GetCurrentUser _getCurrentUser;

  Future<void> checkSession() async {
    var result = await _getCurrentUser(const NoParams());
    for (final delay in const [Duration(seconds: 1), Duration(seconds: 2)]) {
      if (result is Fail<AppUser?> && result.failure is NetworkFailure) {
        await Future<void>.delayed(delay);
        if (isClosed) return;
        result = await _getCurrentUser(const NoParams());
      } else {
        break;
      }
    }
    if (result is Success<AppUser?> && result.value != null) {
      emit(AuthState.authenticated(result.value!));
    } else {
      emit(const AuthState.unauthenticated());
    }
  }

  Future<void> signIn(String email, String password) async {
    emit(const AuthState.loading());
    final result = await _signIn(
      SignInParams(email: email, password: password),
    );
    _publish(result);
  }

  Future<void> register(
    String name,
    String email,
    String password,
    UserRole role,
  ) async {
    emit(const AuthState.loading());
    final result = await _register(
      RegisterParams(name: name, email: email, password: password, role: role),
    );
    _publish(result);
  }

  Future<void> signOut() async {
    await _signOut(const NoParams());
    emit(const AuthState.unauthenticated());
  }

  void _publish(Result<AppUser> result) {
    result.when<void>(
      onSuccess: (user) => emit(AuthState.authenticated(user)),
      onFailure: (failure) =>
          emit(AuthState.unauthenticated(errorMessage: failure.message)),
    );
  }
}
