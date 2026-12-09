import '../../domain/entities/app_user.dart';

class UserModel {
  const UserModel._();

  static AppUser fromFirestore(String id, Map<String, dynamic> data) {
    final role = data['role'];
    return AppUser(
      id: id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      role: UserRole.fromString(role is String ? role : 'user'),
    );
  }
}
