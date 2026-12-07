import 'dart:async';

import 'package:auth_repository/auth_repository.dart';
import 'package:cabinet_app/login/cubit/login_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          LoginCubit(authRepository: context.read<AuthRepository>()),
      child: const LoginView(),
    );
  }
}

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LoginCubit>().state;
    final cubit = context.read<LoginCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            if (state.error case final error?)
              Text(switch (error) {
                LoginError.invalidCredentials => 'Wrong email or password',
                LoginError.emailTaken => 'This email is already registered',
                LoginError.tooManyAttempts => 'Too many attempts, try later',
                LoginError.unknown => 'Something went wrong',
              }),
            if (state.recoveryEmailSent) const Text('Check your mailbox'),
            FilledButton(
              onPressed: state.status == LoginStatus.submitting
                  ? null
                  : () => unawaited(
                      cubit.signIn(
                        email: _email.text,
                        password: _password.text,
                      ),
                    ),
              child: const Text('Sign in'),
            ),
            TextButton(
              onPressed: () => unawaited(cubit.forgotPassword(_email.text)),
              child: const Text('Forgot password?'),
            ),
          ],
        ),
      ),
    );
  }
}
