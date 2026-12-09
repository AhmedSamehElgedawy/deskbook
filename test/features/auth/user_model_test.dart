import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/features/auth/data/models/user_model.dart';
import 'package:deskbook/features/auth/domain/entities/app_user.dart';

void main() {
  test('role from the users document: owner, user, and anything else or missing is a user', () {
    Map<String, dynamic> doc([Object? role]) => {
      'name': 'N',
      'email': 'n@test.dev',
      'role': ?role,
    };
    expect(UserModel.fromFirestore('1', doc('owner')).role, UserRole.owner);
    expect(UserModel.fromFirestore('1', doc('user')).role, UserRole.user);
    expect(UserModel.fromFirestore('1', doc()).role, UserRole.user);
    expect(UserModel.fromFirestore('1', doc('admin')).role, UserRole.user);
    expect(UserModel.fromFirestore('1', doc('Owner')).role, UserRole.user);
    expect(UserModel.fromFirestore('1', doc(5)).role, UserRole.user);
  });
}
