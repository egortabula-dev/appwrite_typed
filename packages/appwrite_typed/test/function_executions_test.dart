import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockFunctions extends Mock implements Functions {}

class _MockRealtime extends Mock implements Realtime {}

models.Execution _execution({
  String status = 'completed',
  int code = 200,
  String body = '',
  String? scheduledAt,
  String method = 'POST',
  Map<String, String> headers = const {},
}) => models.Execution.fromMap({
  r'$id': 'e1',
  r'$createdAt': '2026-01-02T03:04:05.000+00:00',
  r'$updatedAt': '2026-01-02T03:04:05.000+00:00',
  r'$permissions': <String>[],
  'resourceId': 'reports',
  'resourceType': 'functions',
  'deploymentId': 'd1',
  'trigger': 'http',
  'status': status,
  'requestMethod': method,
  'requestPath': '/',
  'requestHeaders': <Object>[],
  'responseStatusCode': code,
  'responseBody': body,
  'responseHeaders': [
    for (final MapEntry(:key, :value) in headers.entries)
      {'name': key, 'value': value},
  ],
  'logs': '',
  'errors': '',
  'duration': 0.25,
  'scheduledAt': ?scheduledAt,
});

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

void main() {
  late _MockFunctions functions;
  late FunctionExecutions executions;

  setUpAll(() => registerFallbackValue(ExecutionMethod.pOST));

  setUp(() {
    functions = _MockFunctions();
    executions = FunctionExecutions(functions, functionId: 'reports');
  });

  void answer(Future<models.Execution> Function() result) => when(
    () => functions.createExecution(
      functionId: any(named: 'functionId'),
      body: any(named: 'body'),
      xasync: any(named: 'xasync'),
      path: any(named: 'path'),
      method: any(named: 'method'),
      headers: any(named: 'headers'),
      scheduledAt: any(named: 'scheduledAt'),
    ),
  ).thenAnswer((_) => result());

  group('call', () {
    test('runs the function synchronously and gives its answer, whatever '
        'its status', () async {
      answer(() async => _execution(code: 429, body: '{"used":3}'));

      final result = await executions
          .call(
            method: ExecutionMethod.pUT,
            path: '/reports/1',
            body: const Some('{"a":1}'),
          )
          .run();

      result.match((failure) => fail('$failure'), (response) {
        expect(response.executionId, const ExecutionId('e1'));
        expect(response.statusCode, 429);
        expect(response.body, '{"used":3}');
        expect(response.finished, isTrue);
      });
      verify(
        () => functions.createExecution(
          functionId: 'reports',
          body: '{"a":1}',
          xasync: false,
          path: '/reports/1',
          method: ExecutionMethod.pUT,
          headers: {'content-type': 'application/json'},
        ),
      ).called(1);
    });

    test('keeps the headers of the answer by their names in lower case, and '
        'reads where a redirect sends the caller', () async {
      answer(
        () async => _execution(
          code: 302,
          headers: {'Location': 'https://example.com/a?b=1', 'X-Id': '7'},
        ),
      );

      final response = _right(
        await executions.call(method: ExecutionMethod.gET, path: '/').run(),
      );

      expect(response.headers, {
        'location': 'https://example.com/a?b=1',
        'x-id': '7',
      });
      expect(response.location, Uri.parse('https://example.com/a?b=1'));
    });

    test('has no location without the header', () async {
      answer(() async => _execution(code: 302));

      final response = _right(
        await executions.call(method: ExecutionMethod.gET, path: '/').run(),
      );

      expect(response.location, isNull);
    });

    test('sends a body as JSON unless the headers say what it is', () async {
      answer(() async => _execution());

      await executions
          .call(
            method: ExecutionMethod.pOST,
            path: '/leads',
            body: const Some('name=Ann'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          )
          .run();

      verify(
        () => functions.createExecution(
          functionId: 'reports',
          body: 'name=Ann',
          xasync: false,
          path: '/leads',
          method: ExecutionMethod.pOST,
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        ),
      ).called(1);
    });

    test('sends no body and no headers without a body', () async {
      answer(() async => _execution());

      await executions.call(method: ExecutionMethod.gET, path: '/').run();

      verify(
        () => functions.createExecution(
          functionId: 'reports',
          xasync: false,
          path: '/',
          method: ExecutionMethod.gET,
        ),
      ).called(1);
    });

    test('says when the function did not finish: the server gives a failed '
        'execution its own 500 with no body', () async {
      for (final code in [500, 0]) {
        answer(() async => _execution(status: 'failed', code: code));

        final result = await executions
            .call(method: ExecutionMethod.pOST, path: '/')
            .run();

        expect(
          result.map((response) => response.finished),
          const Right<ExecutionFailure, bool>(false),
          reason: '$code',
        );
      }
    });

    test('an answer of 500 and above marks the execution failed, but the '
        'function did answer', () async {
      for (final (code, body) in [
        (500, '{"type":"internal_error"}'),
        (503, ''),
        (502, '{"retry":1}'),
      ]) {
        answer(
          () async => _execution(status: 'failed', code: code, body: body),
        );

        final result = await executions
            .call(method: ExecutionMethod.pOST, path: '/')
            .run();

        result.match((failure) => fail('$failure'), (response) {
          expect(response.finished, isTrue, reason: '$code');
          expect(response.statusCode, code);
          expect(response.body, body);
        });
      }
    });
  });

  group('start', () {
    test('queues the run and gives the id of the execution; a time goes as '
        'UTC', () async {
      answer(() async => _execution(status: 'scheduled', code: 0));

      final result = await executions
          .start(
            method: ExecutionMethod.pOST,
            path: '/views',
            at: Some(DateTime.utc(2026, 12, 3, 10)),
          )
          .run();

      expect(
        result,
        const Right<ExecutionFailure, ExecutionId>(ExecutionId('e1')),
      );
      verify(
        () => functions.createExecution(
          functionId: 'reports',
          xasync: true,
          path: '/views',
          method: ExecutionMethod.pOST,
          scheduledAt: '2026-12-03T10:00:00.000Z',
        ),
      ).called(1);
    });
  });

  test(
    'call sends the headers it is given next to the type of the body',
    () async {
      answer(() async => _execution());

      await executions
          .call(
            method: ExecutionMethod.pOST,
            path: '/',
            body: const Some('{}'),
            headers: const {'Idempotency-Key': 'k1'},
          )
          .run();

      verify(
        () => functions.createExecution(
          functionId: 'reports',
          body: '{}',
          xasync: false,
          path: '/',
          method: ExecutionMethod.pOST,
          headers: {
            'Idempotency-Key': 'k1',
            'content-type': 'application/json',
          },
        ),
      ).called(1);
    },
  );

  test('reads the method of an execution, and none for one it does not '
      'know', () {
    expect(
      FunctionExecution.of(_execution(method: 'get')).method,
      const Some(ExecutionMethod.gET),
    );
    for (final method in ['', 'PROPFIND']) {
      expect(
        FunctionExecution.of(_execution(method: method)).method,
        isA<None>(),
      );
    }
  });

  group('list', () {
    test(
      'asks for a page with its filters and reads it, with cursors',
      () async {
        when(
          () => functions.listExecutions(
            functionId: any(named: 'functionId'),
            queries: any(named: 'queries'),
            total: any(named: 'total'),
          ),
        ).thenAnswer(
          (_) async => models.ExecutionList(
            total: 7,
            executions: [_execution(), _execution()],
          ),
        );

        final result = await executions
            .list(
              where: [ExecutionFields.state.equal(ExecutionState.failed)],
              orderBy: [ExecutionFields.createdAt.desc],
              limit: 2,
              cursorAfter: const Some(ExecutionId('e0')),
            )
            .run();

        result.match((failure) => fail('$failure'), (page) {
          expect(page.items, hasLength(2));
          expect(page.items.first.method, const Some(ExecutionMethod.pOST));
          expect(page.total, const Some(7));
          expect(page.nextCursor, const Some(ExecutionId('e1')));
        });
        final queries =
            verify(
                  () => functions.listExecutions(
                    functionId: 'reports',
                    queries: captureAny(named: 'queries'),
                    total: true,
                  ),
                ).captured.single
                as List<String>;
        expect(queries, [
          Query.equal('status', 'failed'),
          Query.orderDesc(r'$createdAt'),
          Query.limit(2),
          Query.cursorAfter('e0'),
        ]);
      },
    );

    test('a refused query is rejected with the text of the server', () async {
      when(
        () => functions.listExecutions(
          functionId: any(named: 'functionId'),
          queries: any(named: 'queries'),
          total: any(named: 'total'),
        ),
      ).thenThrow(
        AppwriteException('Invalid query', 400, 'general_query_invalid'),
      );

      final result = await executions.list().run();

      expect(
        result.getLeft().toNullable(),
        isA<GetExecutionsRejected>().having(
          (failure) => failure.message,
          'message',
          const Some('Invalid query'),
        ),
      );
    });
  });

  group('executionFailureOf', () {
    ExecutionFailure classify(Object error) =>
        executionFailureOf(error, StackTrace.empty);

    test('a function that is not there to run is unavailable', () {
      for (final type in [
        'function_not_found',
        'deployment_not_found',
        'build_not_ready',
        'build_in_progress',
        'build_not_found',
        'function_runtime_unsupported',
      ]) {
        expect(
          classify(AppwriteException('no', 404, type)),
          isA<ExecutionUnavailable>(),
          reason: type,
        );
      }
    });

    test('a function the server did not wait for has timed out', () {
      expect(
        classify(
          AppwriteException('slow', 408, 'function_synchronous_timeout'),
        ),
        isA<ExecutionTimedOut>(),
      );
    });

    test('the rest by status', () {
      expect(
        classify(AppwriteException('no', 401, 'user_unauthorized')),
        isA<ExecutionForbidden>(),
      );
      expect(
        classify(AppwriteException('slow', 429, 'general_rate_limit_exceeded')),
        isA<ExecutionRateLimited>(),
      );
      expect(
        classify(AppwriteException('bad', 400, 'general_argument_invalid')),
        isA<ExecutionRejected>().having(
          (failure) => failure.message,
          'message',
          const Some('bad'),
        ),
      );
      expect(
        classify(AppwriteException('down', 503, 'general_unknown', '{}')),
        isA<ExecutionServerError>().having(
          (failure) => failure.statusCode,
          'statusCode',
          503,
        ),
      );
      expect(
        classify(AppwriteException('ClientException: Failed host lookup')),
        isA<ExecutionNoConnection>(),
      );
      expect(classify(StateError('x')), isA<ExecutionUnexpected>());
    });
  });

  group('get', () {
    test('reads the state of the execution and its status code', () async {
      when(
        () => functions.getExecution(functionId: 'reports', executionId: 'e1'),
      ).thenAnswer(
        (_) async => _execution(
          code: 204,
          scheduledAt: '2026-12-03T10:00:00.000+00:00',
        ),
      );

      final result = await executions.get(const ExecutionId('e1')).run();

      result.match((failure) => fail('$failure'), (execution) {
        expect(execution.id, const ExecutionId('e1'));
        expect(execution.state, ExecutionState.completed);
        expect(execution.statusCode, const Some(204));
        expect(execution.scheduledAt, Some(DateTime.utc(2026, 12, 3, 10)));
        expect(execution.took, const Duration(milliseconds: 250));
      });
    });

    test('has no status code before the function answered', () async {
      when(
        () => functions.getExecution(functionId: 'reports', executionId: 'e1'),
      ).thenAnswer((_) async => _execution(status: 'waiting', code: 0));

      final result = await executions.get(const ExecutionId('e1')).run();

      expect(
        result.map((execution) => execution.statusCode),
        const Right<GetExecutionException, Option<int>>(None()),
      );
    });

    test('an execution the server does not show is not found', () async {
      when(
        () => functions.getExecution(functionId: 'reports', executionId: 'e1'),
      ).thenThrow(AppwriteException('no', 404, 'execution_not_found'));

      final result = await executions.get(const ExecutionId('e1')).run();

      expect(result.getLeft().toNullable(), isA<GetExecutionNotFound>());
    });
  });

  group('FunctionResponse.routeNotFound', () {
    FunctionResponse response(int statusCode, String body) => FunctionResponse(
      executionId: const ExecutionId('e1'),
      statusCode: statusCode,
      body: body,
    );

    test('is the 404 of the router for a path it has no route for', () {
      expect(
        response(
          404,
          '{"type":"route_not_found","message":"No route"}',
        ).routeNotFound,
        isTrue,
      );
    });

    test('is not a 404 of a route, nor another status', () {
      for (final other in [
        response(404, '{"type":"not_found"}'),
        response(404, ''),
        response(404, 'route_not_found'),
        response(404, '["route_not_found"]'),
        response(405, '{"type":"route_not_found"}'),
      ]) {
        expect(other.routeNotFound, isFalse, reason: other.body);
      }
    });
  });

  group('FunctionResponse.decode', () {
    const response = FunctionResponse(
      executionId: ExecutionId('e1'),
      statusCode: 200,
      body: '{"total":3}',
    );

    test('reads the body as JSON', () {
      expect(
        response.decode((json) => (json! as Map<String, dynamic>)['total']),
        const Right<MappingFailure, Object?>(3),
      );
    });

    test('names the execution when the body does not read', () {
      final failure = const FunctionResponse(
        executionId: ExecutionId('e1'),
        statusCode: 200,
        body: 'not json',
      ).decode((json) => json).getLeft().toNullable();

      expect(failure?.itemId, 'e1');
    });
  });

  group('watch', () {
    late _MockRealtime realtime;
    late StreamController<RealtimeMessage> source;
    late List<List<Object>> channels;

    RealtimeMessage message(String kind, Map<String, dynamic> payload) =>
        RealtimeMessage(
          events: ['functions.reports.executions.e1.$kind'],
          payload: payload,
          channels: const [],
          timestamp: '',
        );

    setUp(() {
      realtime = _MockRealtime();
      source = StreamController<RealtimeMessage>.broadcast();
      channels = [];
      when(
        () => realtime.subscribe(any(), queries: any(named: 'queries')),
      ).thenAnswer((invocation) {
        channels.add(invocation.positionalArguments.first as List<Object>);
        return RealtimeSubscription(
          close: () async {},
          unsubscribe: () async {},
          update: ({channels, queries}) async {},
          channels: const [],
          queries: const [],
          controller: source,
        );
      });
    });

    Future<List<ExecutionEventResult>> collect(
      Stream<ExecutionEventResult> stream,
      List<RealtimeMessage> sent,
    ) async {
      final got = <ExecutionEventResult>[];
      final listening = stream.listen(got.add);
      await pumpEventQueue();
      sent.forEach(source.add);
      await pumpEventQueue();
      await listening.cancel();
      return got;
    }

    test('follows one execution to its end', () async {
      // Arrange: the update comes without the body, the logs and the time
      // it was scheduled for, as the server sends it.
      final waiting = _execution(status: 'waiting', code: 0).toMap();
      final done = {
        r'$id': 'e1',
        r'$createdAt': '2026-01-02T03:04:05.000+00:00',
        r'$updatedAt': '2026-01-02T03:04:06.000+00:00',
        'resourceId': 'reports',
        'resourceType': 'functions',
        'deploymentId': 'd1',
        'trigger': 'http',
        'status': 'completed',
        'responseStatusCode': 400,
        'responseHeaders': <Object>[],
        'requestPath': '/',
        'requestMethod': 'POST',
        'requestHeaders': <Object>[],
        'duration': 1.5,
      };

      // Act
      final got = await collect(
        executions.watch(
          realtime: realtime,
          executionId: const Some(ExecutionId('e1')),
        ),
        [message('create', waiting), message('update', done)],
      );

      // Assert
      expect(channels.single, ['executions.e1']);
      expect(
        _right(got[0]),
        isA<ExecutionCreated>().having(
          (e) => e.execution.state,
          'state',
          ExecutionState.waiting,
        ),
      );
      expect(
        _right(got[1]),
        isA<ExecutionUpdated>()
            .having((e) => e.execution.state, 'state', ExecutionState.completed)
            .having((e) => e.execution.statusCode, 'code', const Some(400))
            .having(
              (e) => e.execution.took,
              'took',
              const Duration(milliseconds: 1500),
            ),
      );
    });

    test('watches every execution of the function, and deletions', () async {
      // Act
      final got = await collect(executions.watch(realtime: realtime), [
        message('delete', _execution().toMap()),
        message('update', {..._execution().toMap(), 'status': 'paused'}),
      ]);

      // Assert
      expect(channels.single, ['functions.reports']);
      expect(
        _right(got[0]),
        isA<ExecutionDeleted>().having(
          (e) => e.id,
          'id',
          const ExecutionId('e1'),
        ),
      );
      expect(_left(got[1]), isA<WatchMalformed>());
    });
  });
}
