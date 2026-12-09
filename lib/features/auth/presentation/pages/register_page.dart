import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../domain/entities/app_user.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.user;
  bool _hidePassword = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (_, current) => current.status == AuthStatus.authenticated,
      listener: (context, _) =>
          Navigator.of(context).popUntil((r) => r.isFirst),
      child: AppScaffold(
        appBar: AppBar(title: const Text('Create account')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: BlocBuilder<AuthCubit, AuthState>(
                  builder: (context, state) {
                    final loading = state.status == AuthStatus.loading;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: AppLogo(width: 300)),
                        const SizedBox(height: 24),
                        AppTextField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            hintText: 'Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: 'Email',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          controller: _password,
                          obscureText: _hidePassword,
                          decoration: InputDecoration(
                            hintText: 'Password (min. 6 characters)',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _hidePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const SectionLabel('I want to'),
                        const SizedBox(height: 8),
                        SegmentedButton<UserRole>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: UserRole.user,
                              icon: Icon(Icons.event_available_outlined),
                              label: Text('Book rooms'),
                            ),
                            ButtonSegment(
                              value: UserRole.owner,
                              icon: Icon(Icons.apartment_outlined),
                              label: Text('Manage rooms'),
                            ),
                          ],
                          selected: {_role},
                          onSelectionChanged: loading
                              ? null
                              : (s) => setState(() => _role = s.first),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _role == UserRole.owner
                              ? 'Owner account: manages the offices assigned to it. The role '
                                    'cannot be changed later.'
                              : 'User account: books rooms. The role cannot be changed later.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.tertiary),
                        ),
                        if (state.errorMessage != null) ...[
                          const SizedBox(height: 12),
                          ErrorText(state.errorMessage!),
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: loading
                              ? null
                              : () => context.read<AuthCubit>().register(
                                  _name.text,
                                  _email.text,
                                  _password.text,
                                  _role,
                                ),
                          child: loading
                              ? const ButtonSpinner()
                              : const Text('Create account'),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
