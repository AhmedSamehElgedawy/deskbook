import 'package:equatable/equatable.dart';

enum UserRole {
  user,
  owner;

  static UserRole fromString(String value) =>
      value == 'owner' ? UserRole.owner : UserRole.user;
}

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;

  @override
  List<Object?> get props => [id, name, email, role];
}
