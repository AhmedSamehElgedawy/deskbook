import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/config/app_info.dart';
import 'core/di/injection_container.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/pages/auth_gate.dart';

class DeskBookApp extends StatelessWidget {
  const DeskBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>(
      create: (_) => sl<AuthCubit>()..checkSession(),
      child: MaterialApp(
        title: kAppName,
        theme: AppTheme.light,
        home: const AuthGate(),
      ),
    );
  }
}
