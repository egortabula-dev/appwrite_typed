import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:planner_app/tasks/cubit/tasks_cubit.dart';
import 'package:planner_repository/planner_repository.dart';

class _MockTasksRepository extends Mock implements TasksRepository {}

void main() {
  const member = Member(id: 'user-1', name: 'Ada', email: 'ada@example.com');
  const task = Task(
    id: 'task-1',
    title: 'Call the supplier',
    isDone: false,
    priority: TaskPriority.high,
    project: Project(id: 'project-1', name: 'Launch', color: '#ff8800'),
  );

  late TasksRepository tasksRepository;

  setUp(() {
    tasksRepository = _MockTasksRepository();
  });

  TasksCubit build() =>
      TasksCubit(tasksRepository: tasksRepository, member: member);

  group('TasksCubit', () {
    blocTest<TasksCubit, TasksState>(
      'load emits the open tasks of the member',
      setUp: () {
        when(
          () => tasksRepository.getOpenTasks(assigneeId: 'user-1'),
        ).thenAnswer((_) async => [task]);
      },
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        TasksState(status: TasksStatus.loading),
        TasksState(status: TasksStatus.success, tasks: [task]),
      ],
    );

    blocTest<TasksCubit, TasksState>(
      'load emits failure when the repository fails',
      setUp: () {
        when(
          () => tasksRepository.getOpenTasks(assigneeId: 'user-1'),
        ).thenThrow(const PlannerUnknownFailure('boom'));
      },
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        TasksState(status: TasksStatus.loading),
        TasksState(status: TasksStatus.failure),
      ],
    );

    blocTest<TasksCubit, TasksState>(
      'complete removes the task from the list',
      setUp: () {
        when(() => tasksRepository.complete('task-1')).thenAnswer((_) async {});
      },
      build: build,
      seed: () => const TasksState(status: TasksStatus.success, tasks: [task]),
      act: (cubit) => cubit.complete('task-1'),
      expect: () => const [TasksState(status: TasksStatus.success)],
    );
  });
}
