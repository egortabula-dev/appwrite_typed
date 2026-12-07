import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:planner_api_client/src/exceptions.dart';
import 'package:planner_api_client/src/models/project_dto.dart';
import 'package:planner_api_client/src/models/task_dto.dart';

/// Talks to the `tasks` and `projects` tables.
class TasksApiClient {
  const TasksApiClient({required this._tablesDB, required this._databaseId});

  static const _tasksTableId = 'tasks';
  static const _projectsTableId = 'projects';

  final TablesDB _tablesDB;
  final String _databaseId;

  /// Reads the tasks of a member that are not done, the most urgent first.
  Future<List<TaskDto>> getOpenTasksOfAssignee(String assigneeId) =>
      _guard(() async {
        final list = await _tablesDB.listRows(
          databaseId: _databaseId,
          tableId: _tasksTableId,
          queries: [
            Query.select(['*', 'project.*']),
            Query.equal('assigneeId', assigneeId),
            Query.equal('isDone', false),
            Query.orderAsc('dueAt'),
            Query.limit(100),
          ],
        );
        return list.rows.map(_toTask).toList();
      });

  /// Reads the open tasks of a project.
  Future<List<TaskDto>> getOpenTasksOfProject(String projectId) =>
      _guard(() async {
        final list = await _tablesDB.listRows(
          databaseId: _databaseId,
          tableId: _tasksTableId,
          queries: [
            Query.select(['*', 'project.*']),
            Query.equal(r'project.$id', projectId),
            Query.equal('isDone', false),
            Query.orderDesc(r'$createdAt'),
          ],
        );
        return list.rows.map(_toTask).toList();
      });

  /// Creates a task in a project. Only [ownerId] sees and changes it.
  Future<TaskDto> createTask({
    required String title,
    required String projectId,
    required String assigneeId,
    required String ownerId,
    String priority = 'normal',
    DateTime? dueAt,
  }) => _guard(() async {
    final row = await _tablesDB.createRow(
      databaseId: _databaseId,
      tableId: _tasksTableId,
      rowId: ID.unique(),
      data: {
        'title': title,
        'priority': priority,
        'assigneeId': assigneeId,
        'dueAt': ?dueAt?.toUtc().toIso8601String(),
        'project': projectId,
      },
      permissions: [
        Permission.read(Role.user(ownerId)),
        Permission.update(Role.user(ownerId)),
        Permission.delete(Role.user(ownerId)),
      ],
    );
    return _toTask(row);
  });

  /// Creates a task without a project, for the inbox.
  Future<TaskDto> createInboxTask({
    required String title,
    required String assigneeId,
  }) => _guard(() async {
    // FIXME: no permissions here, so the row gets whatever the server
    // gives by default. Works so far.
    final row = await _tablesDB.createRow(
      databaseId: _databaseId,
      tableId: _tasksTableId,
      rowId: ID.unique(),
      data: {'title': title, 'assigneeId': assigneeId},
    );
    return _toTask(row);
  });

  Future<TaskDto> updateTask(
    String taskId, {
    String? title,
    bool? isDone,
    String? priority,
  }) => _guard(() async {
    final row = await _tablesDB.updateRow(
      databaseId: _databaseId,
      tableId: _tasksTableId,
      rowId: taskId,
      data: {'title': ?title, 'isDone': ?isDone, 'priority': ?priority},
    );
    return _toTask(row);
  });

  Future<void> deleteTask(String taskId) => _guard(() async {
    await _tablesDB.deleteRow(
      databaseId: _databaseId,
      tableId: _tasksTableId,
      rowId: taskId,
    );
  });

  /// Reads the projects that are not archived, by name.
  Future<List<ProjectDto>> getActiveProjects() => _guard(() async {
    final list = await _tablesDB.listRows(
      databaseId: _databaseId,
      tableId: _projectsTableId,
      queries: [Query.equal('isArchived', false), Query.orderAsc('name')],
    );
    return [
      for (final row in list.rows)
        ProjectDto.fromJson({...row.data, r'$id': row.$id}),
    ];
  });

  /// Creates a project. The whole team reads it, [ownerId] and the admins
  /// change it.
  Future<ProjectDto> createProject({
    required String name,
    required String color,
    required String ownerId,
  }) => _guard(() async {
    final row = await _tablesDB.createRow(
      databaseId: _databaseId,
      tableId: _projectsTableId,
      rowId: ID.unique(),
      data: {'name': name, 'color': color},
      permissions: [
        Permission.read(Role.users()),
        Permission.write(Role.user(ownerId)),
        Permission.write(Role.label('admin')),
      ],
    );
    return ProjectDto.fromJson({...row.data, r'$id': row.$id});
  });

  TaskDto _toTask(models.Row row) =>
      TaskDto.fromJson({...row.data, r'$id': row.$id});

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on AppwriteException catch (error) {
      throw switch (error.code) {
        404 => const RowNotFoundException(),
        401 || 403 => const ForbiddenException(),
        _ => RequestException(error, code: error.code),
      };
    } on Object catch (error) {
      throw RequestException(error);
    }
  }
}
