import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/features/auth/domain/entities/app_user.dart';
import 'package:deskbook/features/auth/domain/usecases/get_current_user.dart';
import 'package:deskbook/features/auth/domain/usecases/register.dart';
import 'package:deskbook/features/auth/domain/usecases/sign_in.dart';
import 'package:deskbook/features/auth/domain/usecases/sign_out.dart';
import 'package:deskbook/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:deskbook/features/auth/presentation/cubit/auth_state.dart';

import 'fake_auth_repository.dart';

AuthCubit cubitFor(FakeAuthRepository repo) => AuthCubit(
  SignIn(repo),
  Register(repo),
  SignOut(repo),
  GetCurrentUser(repo),
);

void main() {
  test(
    'sign-in: both roles are accepted and the state carries the account role',
    () async {
      for (final account in [userAccount, ownerAccount]) {
        final repo = FakeAuthRepository(account: account);
        final cubit = cubitFor(repo);
        await cubit.signIn('a@test.dev', 'secret1');
        expect(cubit.state.status, AuthStatus.authenticated);
        expect(cubit.state.user!.role, account.role);
        expect(
          repo.signOuts,
          0,
        );
        await cubit.close();
      }
      final bad = cubitFor(FakeAuthRepository(account: userAccount));
      await bad.signIn('not-an-email', '');
      expect(bad.state.status, AuthStatus.unauthenticated);
      expect(bad.state.errorMessage, 'Enter your email and password');
      await bad.close();
      final denied = cubitFor(
        FakeAuthRepository(
          signInFailure: const PermissionFailure('Not allowed'),
        ),
      );
      await denied.signIn('a@test.dev', 'secret1');
      expect(denied.state.status, AuthStatus.unauthenticated);
      expect(denied.state.errorMessage, 'Not allowed');
      await denied.close();
    },
  );

  test(
    'sign-up: the role picked at sign-up is the role of the new account',
    () async {
      for (final role in UserRole.values) {
        final repo = FakeAuthRepository();
        final cubit = cubitFor(repo);
        await cubit.register('New Person', 'new@test.dev', 'secret1', role);
        expect(repo.registeredRole, role);
        expect(cubit.state.status, AuthStatus.authenticated);
        expect(cubit.state.user!.role, role);
        await cubit.close();
      }
      final repo = FakeAuthRepository();
      final cubit = cubitFor(repo);
      await cubit.register('', 'new@test.dev', 'secret1', UserRole.owner);
      expect(cubit.state.errorMessage, 'Enter your name');
      await cubit.register('N', 'new@test.dev', '123', UserRole.owner);
      expect(
        cubit.state.errorMessage,
        'Password must be at least 6 characters',
      );
      expect(repo.registeredRole, isNull);
      await cubit.close();
      final refused = cubitFor(
        FakeAuthRepository(
          signInFailure: const PermissionFailure('Not allowed'),
        ),
      );
      await refused.register('N', 'new@test.dev', 'secret1', UserRole.owner);
      expect(refused.state.status, AuthStatus.unauthenticated);
      expect(refused.state.errorMessage, 'Not allowed');
      await refused.close();
    },
  );

  test('saved session: any role stays signed in, nobody saved means signed out, sign-out works', () async {
    for (final account in [userAccount, ownerAccount]) {
      final repo = FakeAuthRepository(saved: account);
      final cubit = cubitFor(repo);
      await cubit.checkSession();
      expect(cubit.state.status, AuthStatus.authenticated);
      expect(cubit.state.user, account);
      await cubit.signOut();
      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(repo.signOuts, 1);
      await cubit.close();
    }
    final none = cubitFor(FakeAuthRepository());
    await none.checkSession();
    expect(none.state.status, AuthStatus.unauthenticated);
    await none.close();
  });
}
