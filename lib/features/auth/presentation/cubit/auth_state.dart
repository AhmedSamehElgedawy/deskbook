import 'package:equatable/equatable.dart';

import '../../domain/entities/app_user.dart';

enum AuthStatus { checking, unauthenticated, loading, authenticated }

class AuthState extends Equatable {
  const AuthState._(this.status, {this.user, this.errorMessage});

  const AuthState.checking() : this._(AuthStatus.checking);

  const AuthState.loading() : this._(AuthStatus.loading);

  const AuthState.unauthenticated({String? errorMessage})
    : this._(AuthStatus.unauthenticated, errorMessage: errorMessage);

  const AuthState.authenticated(AppUser user)
    : this._(AuthStatus.authenticated, user: user);

  final AuthStatus status;
  final AppUser? user;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, user, errorMessage];
}
