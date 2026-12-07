part of 'tasks_cubit.dart';

enum TasksStatus { initial, loading, success, failure }

class TasksState extends Equatable {
  const TasksState({
    this.status = TasksStatus.initial,
    this.tasks = const [],
  });

  final TasksStatus status;
  final List<Task> tasks;

  @override
  List<Object?> get props => [status, tasks];
}
