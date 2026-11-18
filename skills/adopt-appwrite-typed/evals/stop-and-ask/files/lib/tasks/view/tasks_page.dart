import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:planner_app/login/cubit/login_cubit.dart';
import 'package:planner_app/tasks/cubit/tasks_cubit.dart';
import 'package:planner_repository/planner_repository.dart';

class TasksPage extends StatelessWidget {
  const TasksPage({required this.member, super.key});

  final Member member;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final cubit = TasksCubit(
          tasksRepository: context.read<TasksRepository>(),
          member: member,
        );
        unawaited(cubit.load());
        return cubit;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(member.name),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => context.read<LoginCubit>().signOut(),
            ),
          ],
        ),
        body: BlocBuilder<TasksCubit, TasksState>(
          builder: (context, state) => switch (state.status) {
            TasksStatus.initial || TasksStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            TasksStatus.failure => const Center(
              child: Text('Something went wrong'),
            ),
            TasksStatus.success => ListView(
              children: [
                for (final task in state.tasks)
                  CheckboxListTile(
                    value: task.isDone,
                    title: Text(task.title),
                    subtitle: Text(task.project?.name ?? 'Inbox'),
                    onChanged: (_) =>
                        context.read<TasksCubit>().complete(task.id),
                  ),
              ],
            ),
          },
        ),
      ),
    );
  }
}
