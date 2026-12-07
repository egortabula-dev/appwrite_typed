import 'package:planner_api_client/planner_api_client.dart';
import 'package:planner_repository/src/guard.dart';
import 'package:planner_repository/src/models/project.dart';
import 'package:planner_repository/src/models/task.dart';

/// Tasks and projects. Every method throws a `PlannerFailure`.
class TasksRepository {
  const TasksRepository({required this._tasksApiClient});

  final TasksApiClient _tasksApiClient;

  /// The open tasks of the member, the most urgent first.
  Future<List<Task>> getOpenTasks({required String assigneeId}) => guard(
    () async => [
      for (final dto in await _tasksApiClient.getOpenTasksOfAssignee(
        assigneeId,
      ))
        _toTask(dto),
    ],
  );

  Future<List<Task>> getOpenTasksOfProject(String projectId) => guard(
    () async => [
      for (final dto in await _tasksApiClient.getOpenTasksOfProject(projectId))
        _toTask(dto),
    ],
  );

  /// Adds a task to a project on behalf of the member.
  Future<Task> addTask({
    required String title,
    required String projectId,
    required String memberId,
    TaskPriority priority = TaskPriority.normal,
    DateTime? dueAt,
  }) => guard(
    () async => _toTask(
      await _tasksApiClient.createTask(
        title: title,
        projectId: projectId,
        assigneeId: memberId,
        ownerId: memberId,
        priority: priority.name,
        dueAt: dueAt,
      ),
    ),
  );

  /// Adds a task to the inbox: no project, no due date.
  Future<Task> quickAdd({required String title, required String assigneeId}) =>
      guard(
        () async => _toTask(
          await _tasksApiClient.createInboxTask(
            title: title,
            assigneeId: assigneeId,
          ),
        ),
      );

  Future<void> complete(String taskId) =>
      guard(() => _tasksApiClient.updateTask(taskId, isDone: true));

  Future<void> deleteTask(String taskId) =>
      guard(() => _tasksApiClient.deleteTask(taskId));

  Future<List<Project>> getProjects() => guard(
    () async => [
      for (final dto in await _tasksApiClient.getActiveProjects())
        _toProject(dto),
    ],
  );

  Future<Project> createProject({
    required String name,
    required String color,
    required String memberId,
  }) => guard(
    () async => _toProject(
      await _tasksApiClient.createProject(
        name: name,
        color: color,
        ownerId: memberId,
      ),
    ),
  );

  Task _toTask(TaskDto dto) => Task(
    id: dto.id,
    title: dto.title,
    isDone: dto.isDone,
    priority: TaskPriority.values.byName(dto.priority),
    dueAt: dto.dueAt,
    project: switch (dto.project) {
      final ProjectDto project => _toProject(project),
      null => null,
    },
  );

  Project _toProject(ProjectDto dto) =>
      Project(id: dto.id, name: dto.name, color: dto.color);
}
