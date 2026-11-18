import 'package:auth_repository/auth_repository.dart';
import 'package:cabinet_app/app/bloc/app_bloc.dart';
import 'package:cabinet_app/home/view/home_page.dart';
import 'package:cabinet_app/login/view/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class App extends StatelessWidget {
  const App({required this.authRepository, super.key});

  final AuthRepository authRepository;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: authRepository,
      child: BlocProvider(
        create: (context) =>
            AppBloc(authRepository: authRepository)..add(const AppStarted()),
        child: const AppView(),
      ),
    );
  }
}

class AppView extends StatelessWidget {
  const AppView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppBloc>().state;
    return MaterialApp(
      title: 'Cabinet',
      themeMode: switch (state.user?.theme) {
        AppTheme.light => ThemeMode.light,
        AppTheme.dark => ThemeMode.dark,
        AppTheme.system || null => ThemeMode.system,
      },
      darkTheme: ThemeData.dark(),
      home: switch (state.status) {
        AppStatus.unknown => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        AppStatus.unauthenticated => const LoginPage(),
        AppStatus.onboarding => const OnboardingPage(),
        AppStatus.authenticated => const HomePage(),
      },
    );
  }
}
