import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:planner_app/login/cubit/login_cubit.dart';
import 'package:planner_app/login/view/login_page.dart';
import 'package:planner_app/login/yandex_token_provider.dart';
import 'package:planner_app/tasks/view/tasks_page.dart';
import 'package:planner_repository/planner_repository.dart';

class App extends StatelessWidget {
  const App({
    required this.sessionRepository,
    required this.tasksRepository,
    required this.yandexTokenProvider,
    super.key,
  });

  final SessionRepository sessionRepository;
  final TasksRepository tasksRepository;
  final YandexTokenProvider yandexTokenProvider;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: sessionRepository),
        RepositoryProvider.value(value: tasksRepository),
      ],
      child: BlocProvider(
        create: (context) => LoginCubit(
          sessionRepository: sessionRepository,
          yandexTokenProvider: yandexTokenProvider,
        ),
        child: MaterialApp(
          title: 'Planner',
          home: BlocBuilder<LoginCubit, LoginState>(
            builder: (context, state) => switch (state.member) {
              final Member member => TasksPage(member: member),
              null => const LoginPage(),
            },
          ),
        ),
      ),
    );
  }
}
