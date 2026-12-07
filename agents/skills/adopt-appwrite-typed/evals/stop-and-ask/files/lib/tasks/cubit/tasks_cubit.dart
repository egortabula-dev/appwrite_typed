import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:planner_repository/planner_repository.dart';

part 'tasks_state.dart';

class TasksCubit extends Cubit<TasksState> {
  TasksCubit({required this._tasksRepository, required this._member})
    : super(const TasksState());

  final TasksRepository _tasksRepository;
  final Member _member;

  /// Loads the open tasks assigned to the member.
  Future<void> load() async {
    emit(TasksState(status: TasksStatus.loading, tasks: state.tasks));
    try {
      final tasks = await _tasksRepository.getOpenTasks(
        assigneeId: _member.id,
      );
      emit(TasksState(status: TasksStatus.success, tasks: tasks));
    } on PlannerFailure {
      emit(TasksState(status: TasksStatus.failure, tasks: state.tasks));
    }
  }

  /// Adds a task to the inbox: no project, no due date.
  Future<void> quickAdd(String title) async {
    try {
      final task = await _tasksRepository.quickAdd(
        title: title,
        assigneeId: _member.id,
      );
      emit(
        TasksState(status: TasksStatus.success, tasks: [task, ...state.tasks]),
      );
    } on PlannerFailure {
      emit(TasksState(status: TasksStatus.failure, tasks: state.tasks));
    }
  }

  Future<void> complete(String taskId) async {
    try {
      await _tasksRepository.complete(taskId);
      emit(
        TasksState(
          status: TasksStatus.success,
          tasks: [
            for (final task in state.tasks)
              if (task.id != taskId) task,
          ],
        ),
      );
    } on PlannerFailure {
      emit(TasksState(status: TasksStatus.failure, tasks: state.tasks));
    }
  }
}
