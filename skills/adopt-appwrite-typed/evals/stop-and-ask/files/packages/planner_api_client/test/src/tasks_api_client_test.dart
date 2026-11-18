import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:planner_api_client/planner_api_client.dart';

class _MockTablesDB extends Mock implements TablesDB {}

models.Row _taskRow({Object? project}) => models.Row(
  $id: 'task-1',
  $sequence: '1',
  $tableId: 'tasks',
  $databaseId: 'planner',
  $createdAt: '2026-01-10T10:00:00.000+00:00',
  $updatedAt: '2026-01-10T10:00:00.000+00:00',
  $permissions: const [],
  data: {
    'title': 'Call the supplier',
    'isDone': false,
    'priority': 'high',
    'assigneeId': 'user-1',
    'dueAt': '2026-02-01T09:00:00.000+00:00',
    'project': project,
  },
);

void main() {
  late TablesDB tablesDB;
  late TasksApiClient client;

  setUp(() {
    tablesDB = _MockTablesDB();
    client = TasksApiClient(tablesDB: tablesDB, databaseId: 'planner');
  });

  test('getOpenTasksOfAssignee decodes tasks with their project', () async {
    when(
      () => tablesDB.listRows(
        databaseId: 'planner',
        tableId: 'tasks',
        queries: any(named: 'queries'),
      ),
    ).thenAnswer(
      (_) async => models.RowList(
        total: 1,
        rows: [
          _taskRow(
            project: <String, dynamic>{
              r'$id': 'project-1',
              'name': 'Launch',
              'color': '#ff8800',
            },
          ),
        ],
      ),
    );

    final tasks = await client.getOpenTasksOfAssignee('user-1');

    expect(tasks.single.priority, 'high');
    expect(tasks.single.dueAt, DateTime.utc(2026, 2, 1, 9));
    expect(tasks.single.project?.name, 'Launch');
  });

  test('createTask gives the row to its owner only', () async {
    when(
      () => tablesDB.createRow(
        databaseId: 'planner',
        tableId: 'tasks',
        rowId: any(named: 'rowId'),
        data: any(named: 'data'),
        permissions: any(named: 'permissions'),
      ),
    ).thenAnswer((_) async => _taskRow());

    await client.createTask(
      title: 'Call the supplier',
      projectId: 'project-1',
      assigneeId: 'user-1',
      ownerId: 'user-1',
    );

    final permissions =
        verify(
              () => tablesDB.createRow(
                databaseId: 'planner',
                tableId: 'tasks',
                rowId: any(named: 'rowId'),
                data: any(named: 'data'),
                permissions: captureAny(named: 'permissions'),
              ),
            ).captured.single
            as List<String>;
    expect(permissions, [
      Permission.read(Role.user('user-1')),
      Permission.update(Role.user('user-1')),
      Permission.delete(Role.user('user-1')),
    ]);
  });

  test('updateTask throws RowNotFoundException on 404', () {
    when(
      () => tablesDB.updateRow(
        databaseId: any(named: 'databaseId'),
        tableId: any(named: 'tableId'),
        rowId: any(named: 'rowId'),
        data: any(named: 'data'),
      ),
    ).thenThrow(AppwriteException('Not found', 404, 'row_not_found'));

    expect(
      client.updateTask('task-1', isDone: true),
      throwsA(isA<RowNotFoundException>()),
    );
  });
}
