import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:planner_app/login/cubit/login_cubit.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select<LoginCubit, LoginStatus>(
      (cubit) => cubit.state.status,
    );
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status == LoginStatus.failure)
              const Text('Could not sign in, try again'),
            FilledButton(
              onPressed: status == LoginStatus.submitting
                  ? null
                  : () => context.read<LoginCubit>().signInWithYandex(),
              child: const Text('Sign in with Yandex'),
            ),
          ],
        ),
      ),
    );
  }
}
