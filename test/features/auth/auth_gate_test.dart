import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/features/auth/domain/usecases/get_current_user.dart';
import 'package:deskbook/features/auth/domain/usecases/register.dart';
import 'package:deskbook/features/auth/domain/usecases/sign_in.dart';
import 'package:deskbook/features/auth/domain/usecases/sign_out.dart';
import 'package:deskbook/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:deskbook/features/auth/presentation/pages/auth_gate.dart';

import 'fake_auth_repository.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

Future<AuthCubit> pumpGate(WidgetTester tester, FakeAuthRepository repo) async {
  final cubit = AuthCubit(
    SignIn(repo),
    Register(repo),
    SignOut(repo),
    GetCurrentUser(repo),
  );
  await tester.pumpWidget(
    BlocProvider<AuthCubit>.value(
      value: cubit,
      child: MaterialApp(
        home: AuthGate(
          userHomeBuilder: (_) => const Text('USER HOME'),
          ownerHomeBuilder: (_) => const Text('OWNER HOME'),
        ),
      ),
    ),
  );
  return cubit;
}

void main() {
  testWidgets(
    'gate: a user account reaches the user side and never the owner side',
    (tester) async {
      final cubit = await pumpGate(
        tester,
        FakeAuthRepository(account: userAccount),
      );
      await cubit.checkSession();
      await settle(tester);
      expect(
        find.text('Sign in'),
        findsOneWidget,
      );
      await cubit.signIn('una@test.dev', 'secret1');
      await settle(tester);
      expect(find.text('USER HOME'), findsOneWidget);
      expect(find.text('OWNER HOME'), findsNothing);
      await cubit.signOut();
      await settle(tester);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('USER HOME'), findsNothing);
      await cubit.close();
    },
  );

  testWidgets(
    'gate: an owner account (sign-in or saved session) reaches the owner side only',
    (tester) async {
      final cubit = await pumpGate(
        tester,
        FakeAuthRepository(account: ownerAccount),
      );
      await cubit.signIn('omar@test.dev', 'secret1');
      await settle(tester);
      expect(find.text('OWNER HOME'), findsOneWidget);
      expect(find.text('USER HOME'), findsNothing);
      await cubit.close();

      final saved = await pumpGate(
        tester,
        FakeAuthRepository(saved: ownerAccount),
      );
      await saved.checkSession();
      await settle(tester);
      expect(find.text('OWNER HOME'), findsOneWidget);
      expect(find.text('USER HOME'), findsNothing);
      await saved.close();
    },
  );
}
