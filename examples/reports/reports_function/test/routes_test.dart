import 'dart:convert';

import 'package:appwrite_functions_router/testing.dart';
import 'package:dart_appwrite/dart_appwrite.dart' show AppwriteException;
import 'package:dart_appwrite/dart_appwrite.dart' as sdk;
import 'package:dart_appwrite/enums.dart'
    show ExecutionMethod, ProjectKeyScopes;
import 'package:dart_appwrite/models.dart' as models;
import 'package:reports_function/reports_function.dart';
import 'package:reports_function/routes.dart';
import 'package:test/test.dart';

/// Keeps the rows of `report_views` in memory, and the databases it was
/// asked for.
final class _FakeTablesDB implements sdk.TablesDB {
  final rows = <Map<String, dynamic>>[];
  final databases = <String>{};

  /// What a call throws instead of answering.
  Object? failure;

  @override
  Future<models.Row> createRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<dynamic, dynamic> data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    if (failure case final error?) throw error;
    databases.add(databaseId);
    final row = <String, dynamic>{
      r'$id': 'v${rows.length}',
      r'$sequence': '${rows.length}',
      r'$tableId': tableId,
      r'$databaseId': databaseId,
      r'$createdAt': '2026-12-08T10:00:00.000+00:00',
      r'$updatedAt': '2026-12-08T10:00:00.000+00:00',
      r'$permissions': permissions ?? <String>[],
      ...data.cast<String, dynamic>(),
    };
    rows.add(row);
    return models.Row.fromMap(row);
  }

  @override
  Future<models.RowList> listRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) async {
    if (failure case final error?) throw error;
    databases.add(databaseId);
    // Only the filter the routes send: `report_id` equal to one value.
    final equal = [
      for (final query in queries ?? const <String>[])
        jsonDecode(query) as Map<String, dynamic>,
    ].where((query) => query['method'] == 'equal');
    final found = [
      for (final row in rows)
        if (equal.every(
          (query) => (query['values'] as List<dynamic>).contains(
            row[query['attribute']],
          ),
        ))
          row,
    ];
    return models.RowList(
      total: found.length,
      rows: [for (final row in found.take(1)) models.Row.fromMap(row)],
    );
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// Keeps the labels of the users in memory.
final class _FakeUsers implements sdk.Users {
  final labels = <String, List<String>>{'u1': []};

  models.User _user(String userId) {
    final labels = this.labels[userId];
    if (labels == null) {
      throw AppwriteException('No user', 404, 'user_not_found');
    }
    return models.User.fromMap({
      r'$id': userId,
      r'$createdAt': '2026-12-08T10:00:00.000+00:00',
      r'$updatedAt': '2026-12-08T10:00:00.000+00:00',
      'registration': '2026-12-08T10:00:00.000+00:00',
      'labels': labels,
    });
  }

  @override
  Future<models.User> get({required String userId}) async => _user(userId);

  @override
  Future<models.User> updateLabels({
    required String userId,
    required List<String> labels,
  }) async {
    _user(userId);
    this.labels[userId] = labels;
    return _user(userId);
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// Records the executions the function starts, and answers each as queued.
final class _FakeFunctions implements sdk.Functions {
  final started = <Map<Symbol, Object?>>[];

  @override
  Future<models.Execution> createExecution({
    required String functionId,
    String? body,
    bool? xasync,
    String? path,
    ExecutionMethod? method,
    Map<dynamic, dynamic>? headers,
    String? scheduledAt,
  }) async {
    started.add({
      #functionId: functionId,
      #body: body,
      #xasync: xasync,
      #path: path,
      #method: method,
    });
    return models.Execution.fromMap({
      r'$id': 'execution-1',
      r'$createdAt': '2026-12-17T00:00:00.000+00:00',
      r'$updatedAt': '2026-12-17T00:00:00.000+00:00',
      'resourceId': functionId,
      'resourceType': 'functions',
      'deploymentId': 'deployment-1',
      'trigger': 'http',
      'status': 'waiting',
      'requestMethod': method?.value ?? 'POST',
      'requestPath': path ?? '/',
      'requestHeaders': <Object?>[],
      'responseStatusCode': 0,
      'responseBody': '',
      'responseHeaders': <Object?>[],
      'logs': '',
      'errors': '',
      'duration': 0,
    });
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

FunctionTester _tester({
  ReportsEnv? env,
  _FakeTablesDB? tablesDB,
  _FakeUsers? users,
}) => FunctionTester(
  buildReportsRouter(
    ReportsRoutesImpl(
      env: env ?? const ReportsEnv(reportsRegion: 'eu'),
      clients: (_) => ReportsClients(
        tablesDB: tablesDB ?? _FakeTablesDB(),
        users: users ?? _FakeUsers(),
        functions: _FakeFunctions(),
        videos: sdk.Videos(sdk.Client()),
        databaseId: 'test',
      ),
    ),
  ).handle,
);

void main() {
  group('createReport', () {
    test('answers the report', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        json: {'period': 'week'},
        headers: {'Idempotency-Key': 'k1'},
      );

      // Assert
      expect(response.status, 200);
      expect(response.json, {
        'id': 'report-week',
        'total': 42.5,
        'lines': [
          {'title': 'eu', 'amount': 42.5},
        ],
      });
    });

    test('refuses with a declared status and its body', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        json: {'period': 'week'},
        headers: {'Idempotency-Key': 'over-quota'},
      );

      // Assert
      expect(response.status, 429);
      expect(response.json, {'limit': 10, 'used': 10});
    });

    test('refuses with a declared 5xx, with a body', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        json: {'period': 'week'},
        headers: {'Idempotency-Key': 'busy'},
      );

      // Assert
      expect(response.status, 503);
      expect(response.json, {
        'type': 'busy',
        'message': 'Try again in a minute.',
      });
    });

    for (final (what, body) in [
      ('a value the enum does not list', {'period': 'year'}),
      ('no required key', {'email': 'a@b.c'}),
      (
        'a key of the wrong type',
        {
          'period': ['week'],
        },
      ),
    ]) {
      test('answers 400 for $what', () async {
        // Act
        final response = await _tester().post(
          '/reports',
          json: body,
          headers: {'Idempotency-Key': 'k1'},
        );

        // Assert
        expect(response.status, 400);
        expect(response.json, containsPair('type', 'bad_request'));
      });
    }

    test('answers 400 for a body that is not JSON', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        text: '{',
        headers: {'Idempotency-Key': 'k1'},
      );

      // Assert
      expect(response.status, 400);
    });

    test('answers 400 without the required header', () async {
      // Act
      final response = await _tester().post(
        '/reports',
        json: {'period': 'week'},
      );

      // Assert
      expect(response.status, 400);
      expect(
        response.json,
        containsPair('message', 'The header `Idempotency-Key` is required.'),
      );
    });
  });

  group('listReports', () {
    test('reads the query, with its defaults', () async {
      final response = await _tester().get('/reports?period=a+b&page-size=1');

      expect(response.status, 200);
      expect(
        (response.json! as List<Object?>).single,
        allOf(containsPair('id', 'a b 1'), containsPair('total', 1)),
      );
    });

    for (final (query, message) in [
      ('', '`period` is required in the query.'),
      ('?period=a&page-size=ten', '`page-size` of the query is not an int.'),
      ('?period=a&drafts=maybe', '`drafts` of the query is not true or false.'),
    ]) {
      test('answers 400 for `$query`', () async {
        final response = await _tester().get('/reports$query');

        expect(response.status, 400);
        expect(response.json, containsPair('message', message));
      });
    }
  });

  group('getReport', () {
    test('reads the parameter of the path and an optional header', () async {
      // Act
      final response = await _tester().get(
        '/reports/a%2Fb',
        headers: {'Accept-Language': 'ru'},
      );

      // Assert
      expect(response.status, 200);
      expect(response.json, {
        'id': 'a/b',
        'total': 0.0,
        'lines': [
          {'title': 'ru', 'amount': 0.0},
        ],
      });
    });

    test('refuses with 404 of its own, not of the router', () async {
      // Act
      final response = await _tester().get('/reports/missing');

      // Assert
      expect(response.status, 404);
      expect(response.json, containsPair('type', 'not_found'));
    });
  });

  test('deleteReport answers 204', () async {
    // Act
    final response = await _tester().delete('/reports/r1');

    // Assert
    expect(response.status, 204);
    expect(response.bytes, isEmpty);
  });

  test('getTags answers a list, as long as the environment allows', () async {
    // Act
    final response = await _tester(
      env: const ReportsEnv(reportsRegion: 'eu', reportsMaxLines: 2),
    ).get('/tags');

    // Assert
    expect(response.json, ['daily', 'weekly']);
  });

  group('setReportTags', () {
    test('tells an empty list from one that was not sent', () async {
      // Act
      final response = await _tester().put(
        '/reports/r1/tags',
        json: {'tags': <String>[]},
      );

      // Assert
      expect(response.status, 200);
      expect(response.json, {'tags': <String>[]});
    });

    for (final (what, body) in [
      ('no list', <String, Object?>{}),
      ('null for the list', {'tags': null}),
    ]) {
      test('answers 400 for $what', () async {
        // Act
        final response = await _tester().put('/reports/r1/tags', json: body);

        // Assert
        expect(response.status, 400);
        expect(
          response.json,
          allOf(
            containsPair('type', 'bad_request'),
            containsPair('message', contains('tags')),
          ),
        );
      });
    }
  });

  group('grantReader', () {
    test('gives the user the label, and keeps the others', () async {
      // Arrange
      final users = _FakeUsers()..labels['u1'] = ['vip'];

      // Act
      final response = await _tester(users: users).put('/readers/u1');

      // Assert
      expect(response.status, 204);
      expect(users.labels['u1'], ['reader', 'vip']);
    });

    test('refuses a user who is not there with 404', () async {
      // Act
      final response = await _tester().put('/readers/nobody');

      // Assert
      expect(response.status, 404);
      expect(response.json, containsPair('type', 'unknown_user'));
    });
  });

  group('the views', () {
    test('are written as rows, and counted by report', () async {
      // Arrange
      final tablesDB = _FakeTablesDB();
      final tester = _tester(tablesDB: tablesDB);

      // Act
      final first = await tester.post('/views', json: {'reportId': 'r1'});
      await tester.post('/views', json: {'reportId': 'r1'});
      await tester.post('/views', json: {'reportId': 'r2'});
      final count = await tester.get('/reports/r1/views');

      // Assert
      expect(first.status, 204);
      expect(first.logs, contains('Viewed r1'));
      expect(count.status, 200);
      expect(count.json, {'count': 2});
      expect(tablesDB.rows.map((row) => row['report_id']), ['r1', 'r1', 'r2']);
      expect(tablesDB.databases, {'test'});
    });

    test('fail the route with 500 when the table fails', () async {
      // Arrange
      final tablesDB = _FakeTablesDB()
        ..failure = AppwriteException(
          'No scope',
          401,
          'general_unauthorized_scope',
        );

      // Act
      final response = await _tester(
        tablesDB: tablesDB,
      ).get('/reports/r1/views');

      // Assert
      expect(response.status, 500);
      expect(response.errors.join('\n'), contains('GetReportViewsForbidden'));
    });

    test('are refused with 500 outside a function of Appwrite: no endpoint, '
        'and no key', () async {
      // Arrange: the clients are made with the key of the execution.
      final tester = FunctionTester(
        buildReportsRouter(
          ReportsRoutesImpl(env: const ReportsEnv(reportsRegion: 'eu')),
        ).handle,
      );

      // Act
      final response = await tester.get('/reports/r1/views');

      // Assert
      expect(response.status, 500);
      expect(response.errors.join('\n'), contains('MissingEndpoint'));
    });

    test('are counted in the database the function names, or in that of '
        'the spec', () async {
      // Arrange: the clients of each execution are made with its key, and
      // the routes are given fakes in their place.
      final databases = <String>[];
      FunctionTester tester(Map<String, String> environment) => FunctionTester(
        buildReportsRouter(
          ReportsRoutesImpl(
            env: const ReportsEnv(reportsRegion: 'eu'),
            clients: (request) {
              databases.add(ReportsClients.forExecution(request).databaseId);
              return ReportsClients(
                tablesDB: _FakeTablesDB(),
                users: _FakeUsers(),
                functions: _FakeFunctions(),
                videos: sdk.Videos(sdk.Client()),
                databaseId: 'test',
              );
            },
          ),
        ).handle,
        environment: environment,
      );
      const function = {
        'APPWRITE_FUNCTION_API_ENDPOINT': 'http://localhost/v1',
        'APPWRITE_FUNCTION_PROJECT_ID': 'p',
      };

      // Act
      for (final environment in [
        {...function, 'APPWRITE_TYPED_DATABASE_ID': 'other'},
        function,
      ]) {
        await tester(
          environment,
        ).get('/reports/r1/views', headers: {'x-appwrite-key': 'k'});
      }

      // Assert
      expect(databases, ['other', reportsDatabaseId]);
    });
  });

  test('the key of the function needs to read and write users, rows and '
      'videos, to read the tables and to run executions, and no more', () {
    expect(reportsScopes, [
      ProjectKeyScopes.usersRead,
      ProjectKeyScopes.usersWrite,
      ProjectKeyScopes.tablesRead,
      ProjectKeyScopes.rowsRead,
      ProjectKeyScopes.rowsWrite,
      ProjectKeyScopes.executionsRead,
      ProjectKeyScopes.executionsWrite,
      ProjectKeyScopes.videosRead,
      ProjectKeyScopes.videosWrite,
    ]);
  });

  test('the function starts a route of its own through its typed client, '
      'without waiting for it', () async {
    // Arrange
    final functions = _FakeFunctions();
    final clients = ReportsClients(
      tablesDB: _FakeTablesDB(),
      users: _FakeUsers(),
      functions: functions,
      videos: sdk.Videos(sdk.Client()),
      databaseId: 'test',
    );

    // Act
    final result = await clients.self
        .countView(input: const ViewEvent(reportId: 'r1'))
        .run();

    // Assert
    expect(
      result,
      const Right<CountViewException, ExecutionId>(ExecutionId('execution-1')),
    );
    expect(functions.started, [
      {
        #functionId: 'reports',
        #body: '{"reportId":"r1"}',
        #xasync: true,
        #path: '/views',
        #method: ExecutionMethod.pOST,
      },
    ]);
  });

  test('logs a line per request', () async {
    // Act
    final response = await _tester().get('/tags');

    // Assert
    expect(response.logs.last, startsWith('GET /tags → 200'));
  });

  test('a new row of report_views is handed over as its model', () async {
    final response = await _tester().event(
      'tablesdb.reports.tables.report_views.rows.v1.create',
      payload: {
        r'$id': 'v1',
        r'$sequence': '1',
        r'$tableId': 'report_views',
        r'$databaseId': 'reports',
        r'$createdAt': '2026-12-18T10:00:00.000+00:00',
        r'$updatedAt': '2026-12-18T10:00:00.000+00:00',
        r'$permissions': <String>[],
        'report_id': 'r1',
      },
    );
    expect(response.status, 204);
    expect(response.logs, contains('New view of r1'));
  });

  test('configure adds the schedule', () async {
    // Act
    final response = await _tester().schedule();

    // Assert
    expect(response.status, 204);
    expect(response.logs, contains('Reports of eu are up to date.'));
  });

  group('ReportsEnv', () {
    test('reads the variables, with defaults', () {
      // Act
      final env = ReportsEnv.read(
        const AppwriteEnvironment(environment: {'REPORTS_REGION': 'eu'}),
      );

      // Assert
      expect(env.reportsRegion, 'eu');
      expect(env.reportsMaxLines, 100);
    });

    test('names a variable that does not read, not its value', () {
      // Act and assert
      expect(
        () => ReportsEnv.read(
          const AppwriteEnvironment(
            environment: {'REPORTS_REGION': 'eu', 'REPORTS_MAX_LINES': 'many'},
          ),
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The variable REPORTS_MAX_LINES is not an int.',
          ),
        ),
      );
    });

    test('are read from the environment of the execution', () async {
      // Arrange
      final tester = FunctionTester(
        buildReportsRouter(ReportsRoutesImpl()).handle,
        environment: {'REPORTS_REGION': 'us', 'REPORTS_MAX_LINES': '1'},
      );

      // Act
      final tags = await tester.get('/tags');
      final schedule = await tester.schedule();

      // Assert
      expect(tags.json, ['daily']);
      expect(schedule.logs, contains('Reports of us are up to date.'));
    });

    test('without a required variable, every route answers 500', () async {
      // Arrange
      final tester = FunctionTester(
        buildReportsRouter(ReportsRoutesImpl()).handle,
        environment: const {},
      );

      // Act
      final response = await tester.get('/tags');

      // Assert
      expect(response.status, 500);
      expect(response.json, containsPair('type', 'internal_error'));
      expect(response.errors.join('\n'), contains('REPORTS_REGION'));
    });
  });
}
