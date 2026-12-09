import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_info.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';
import '../../../home/presentation/pages/owner_home_page.dart';
import '../../../home/presentation/pages/user_home_page.dart';
import '../../domain/entities/app_user.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import 'login_page.dart';

typedef HomeBuilder = Widget Function(AppUser user);

Widget _userHome(AppUser user) => const UserHomePage(appName: kAppName);

Widget _ownerHome(AppUser user) => OwnerHomePage(appName: kAppName, user: user);

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    this.userHomeBuilder = _userHome,
    this.ownerHomeBuilder = _ownerHome,
  });

  final HomeBuilder userHomeBuilder;
  final HomeBuilder ownerHomeBuilder;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        switch (state.status) {
          case AuthStatus.checking:
            return const AppScaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppLogo(width: 220),
                    SizedBox(height: 32),
                    DeskBookLoader(height: 120),
                  ],
                ),
              ),
            );
          case AuthStatus.unauthenticated:
          case AuthStatus.loading:
            return const LoginPage();
          case AuthStatus.authenticated:
            final user = state.user!;
            return user.role == UserRole.owner
                ? ownerHomeBuilder(user)
                : userHomeBuilder(user);
        }
      },
    );
  }
}
