import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/features/auth/domain/usecases/get_current_user.dart';
import 'package:deskbook/features/auth/domain/usecases/register.dart';
import 'package:deskbook/features/auth/domain/usecases/sign_in.dart';
import 'package:deskbook/features/auth/domain/usecases/sign_out.dart';
import 'package:deskbook/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:deskbook/features/auth/presentation/widgets/sign_out_button.dart';

import 'fake_auth_repository.dart';

void main() {
  testWidgets(
    'log out asks first: Cancel keeps the session, Log out signs out',
    (tester) async {
      final repo = FakeAuthRepository(account: userAccount);
      final cubit = AuthCubit(
        SignIn(repo),
        Register(repo),
        SignOut(repo),
        GetCurrentUser(repo),
      );
      addTearDown(cubit.close);
      await tester.pumpWidget(
        BlocProvider<AuthCubit>.value(
          value: cubit,
          child: MaterialApp(
            home: Scaffold(appBar: AppBar(actions: const [SignOutButton()])),
          ),
        ),
      );

      await tester.tap(find.byTooltip('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Are you sure you want to log out?'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Are you sure you want to log out?'), findsNothing);
      expect(repo.signOuts, 0);

      await tester.tap(find.byTooltip('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Are you sure you want to log out?'), findsNothing);
      expect(repo.signOuts, 1);
    },
  );
}
