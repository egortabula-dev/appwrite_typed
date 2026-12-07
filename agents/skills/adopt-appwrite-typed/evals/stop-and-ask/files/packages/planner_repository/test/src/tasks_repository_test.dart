import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:planner_api_client/planner_api_client.dart';
import 'package:planner_repository/planner_repository.dart';

class _MockTasksApiClient extends Mock implements TasksApiClient {}

void main() {
  const dto = TaskDto(
    id: 'task-1',
    title: 'Call the supplier',
    isDone: false,
    priority: 'high',
    assigneeId: 'user-1',
    project: ProjectDto(
      id: 'project-1',
      name: 'Launch',
      color: '#ff8800',
      isArchived: false,
    ),
  );

  late TasksApiClient client;
  late TasksRepository repository;

  setUp(() {
    client = _MockTasksApiClient();
    repository = TasksRepository(tasksApiClient: client);
  });

  test('getOpenTasks maps the rows to tasks with their project', () async {
    when(
      () => client.getOpenTasksOfAssignee('user-1'),
    ).thenAnswer((_) async => [dto]);

    expect(await repository.getOpenTasks(assigneeId: 'user-1'), const [
      Task(
        id: 'task-1',
        title: 'Call the supplier',
        isDone: false,
        priority: TaskPriority.high,
        project: Project(id: 'project-1', name: 'Launch', color: '#ff8800'),
      ),
    ]);
  });

  test('addTask makes the member the owner and the assignee', () async {
    when(
      () => client.createTask(
        title: 'Call the supplier',
        projectId: 'project-1',
        assigneeId: 'user-1',
        ownerId: 'user-1',
      ),
    ).thenAnswer((_) async => dto);

    final task = await repository.addTask(
      title: 'Call the supplier',
      projectId: 'project-1',
      memberId: 'user-1',
    );

    expect(task.id, 'task-1');
  });

  test('complete throws NotFound when the task is gone', () {
    when(
      () => client.updateTask('task-1', isDone: true),
    ).thenThrow(const RowNotFoundException());

    expect(repository.complete('task-1'), throwsA(isA<NotFound>()));
  });

  test('getProjects throws AccessDenied when the client is forbidden', () {
    when(
      () => client.getActiveProjects(),
    ).thenThrow(const ForbiddenException());

    expect(repository.getProjects(), throwsA(isA<AccessDenied>()));
  });
}
