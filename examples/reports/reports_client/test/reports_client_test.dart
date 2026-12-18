import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reports_client/reports_client.dart';

class _MockFunctions extends Mock implements Functions {}

class _Recorder extends ClientObserver {
  final calls = <String>[];

  @override
  void onFailure(ClientCall call, Object failure, Duration took) =>
      calls.add('$call $failure');
}

Execution _execution({
  String status = 'completed',
  int code = 200,
  String body = '',
}) => Execution.fromMap({
  r'$id': 'e1',
  r'$createdAt': '2026-12-02T10:00:00.000+00:00',
  r'$updatedAt': '2026-12-02T10:00:00.000+00:00',
  r'$permissions': <String>[],
  'resourceId': 'reports',
  'resourceType': 'functions',
  'deploymentId': 'd1',
  'trigger': 'http',
  'status': status,
  'requestMethod': 'POST',
  'requestPath': '/',
  'requestHeaders': <Object>[],
  'responseStatusCode': code,
  'responseBody': body,
  'responseHeaders': <Object>[],
  'logs': '',
  'errors': '',
  'duration': 0.1,
});

const _report =
    '{"id":"r1","total":12.5,"lines":[{"title":"Rent","amount":10},'
    '{"title":"Fee","amount":"2.5"}]}';

/// The domain of the function, which these tests do not call.
final _domain = FunctionDomain(Uri.parse('https://reports.test'));

void main() {
  late _MockFunctions functions;
  late ReportsFunctionClient reports;

  setUpAll(() => registerFallbackValue(ExecutionMethod.pOST));

  setUp(() {
    functions = _MockFunctions();
    reports = ReportsFunctionClient(functions: functions, domain: _domain);
  });

  void answer(Execution Function() execution) => when(
    () => functions.createExecution(
      functionId: any(named: 'functionId'),
      body: any(named: 'body'),
      xasync: any(named: 'xasync'),
      path: any(named: 'path'),
      method: any(named: 'method'),
      headers: any(named: 'headers'),
      scheduledAt: any(named: 'scheduledAt'),
    ),
  ).thenAnswer((_) async => execution());

  TaskEither<CreateReportException, Report> create() => reports.createReport(
    input: const ReportRequest(
      period: KnownValue(ReportRequestPeriod.week),
      email: Some('ann@example.com'),
    ),
    idempotencyKey: 'k1',
  );

  group('a synchronous route', () {
    test('sends its input as JSON and reads its output', () async {
      answer(() => _execution(body: _report));

      final result = await create().run();

      result.match((failure) => fail('$failure'), (report) {
        expect(report.id, 'r1');
        expect(report.total, 12.5);
        expect(report.lines.map((line) => line.amount), [10, 2.5]);
      });
      final sent =
          verify(
                () => functions.createExecution(
                  functionId: 'reports',
                  body: captureAny(named: 'body'),
                  xasync: false,
                  path: '/reports',
                  method: ExecutionMethod.pOST,
                  headers: {
                    'Idempotency-Key': 'k1',
                    'content-type': 'application/json',
                  },
                ),
              ).captured.single
              as String;
      expect(jsonDecode(sent), {'period': 'week', 'email': 'ann@example.com'});
    });

    test('a refusal the spec names, with its body', () async {
      answer(() => _execution(code: 429, body: '{"limit":5,"used":5}'));

      final result = await create().run();

      expect(
        result.getLeft().toNullable(),
        isA<CreateReportQuotaExceeded>()
            .having((failure) => failure.body.limit, 'limit', 5)
            .having((failure) => failure.body.used, 'used', 5),
      );
    });

    test('a refusal the spec names, without a body', () async {
      answer(() => _execution(code: 422, body: 'whatever'));

      final result = await create().run();

      expect(result.getLeft().toNullable(), isA<CreateReportInvalidPeriod>());
    });

    test('a status the spec does not name keeps the status and the body, '
        'and does not show the body', () async {
      answer(() => _execution(code: 418, body: 'teapot'));

      final failure = (await create().run()).getLeft().toNullable();

      expect(
        failure,
        isA<CreateReportUnknownStatus>()
            .having((failure) => failure.statusCode, 'statusCode', 418)
            .having((failure) => failure.body, 'body', 'teapot'),
      );
      expect('$failure', isNot(contains('teapot')));
    });

    test('an answer that does not read as the spec says is malformed, '
        'named by the execution', () async {
      answer(() => _execution(body: '{"id":"r1"}'));

      final failure = (await create().run()).getLeft().toNullable();

      expect(
        failure,
        isA<CreateReportMalformed>().having(
          (failure) => failure.failure.itemId,
          'itemId',
          'e1',
        ),
      );
      expect(failure, isA<MalformedFailure>());
    });

    test('a refusal of 500 and above the spec names, though the server '
        'marks the execution failed', () async {
      answer(() => _execution(status: 'failed', code: 503, body: '{}'));

      final result = await create().run();

      expect(result.getLeft().toNullable(), isA<CreateReportBusy>());
    });

    test('an answer of 500 and above the spec does not name is an unknown '
        'status, not an execution that did not finish', () async {
      const body = '{"type":"internal_error","message":"Internal error"}';
      answer(() => _execution(status: 'failed', code: 500, body: body));

      final result = await create().run();

      expect(
        result.getLeft().toNullable(),
        isA<CreateReportUnknownStatus>()
            .having((failure) => failure.statusCode, 'statusCode', 500)
            .having((failure) => failure.body, 'body', body),
      );
    });

    test('a function that did not finish names the execution', () async {
      answer(() => _execution(status: 'failed', code: 500));

      final result = await create().run();

      expect(
        result.getLeft().toNullable(),
        isA<CreateReportDidNotFinish>().having(
          (failure) => failure.executionId,
          'executionId',
          const ExecutionId('e1'),
        ),
      );
    });

    test('a function the server does not have is unavailable, and the '
        'observer hears of it', () async {
      final recorder = _Recorder();
      reports = ReportsFunctionClient(
        functions: functions,
        domain: _domain,
        observer: Some(recorder),
      );
      when(
        () => functions.createExecution(
          functionId: any(named: 'functionId'),
          body: any(named: 'body'),
          xasync: any(named: 'xasync'),
          path: any(named: 'path'),
          method: any(named: 'method'),
          headers: any(named: 'headers'),
        ),
      ).thenThrow(AppwriteException('no', 404, 'function_not_found'));

      final result = await create().run();

      expect(result.getLeft().toNullable(), isA<CreateReportUnavailable>());
      const heard =
          'ReportsFunctionClient.createReport(function reports) '
          'CreateReportUnavailable()';
      expect(recorder.calls, [heard]);
    });
  });

  group('the path of a route', () {
    test('takes its parameter, encoded', () async {
      answer(() => _execution(code: 204));

      final result = await reports.deleteReport(reportId: 'a/b c').run();

      expect(result, const Right<DeleteReportException, Unit>(unit));
      verify(
        () => functions.createExecution(
          functionId: 'reports',
          xasync: false,
          path: '/reports/a%2Fb%20c',
          method: ExecutionMethod.dELETE,
        ),
      ).called(1);
    });

    test('an optional header is sent only when it is given', () async {
      answer(() => _execution(body: _report));

      await reports.getReport(reportId: 'r1').run();
      await reports.getReport(reportId: 'r1', language: const Some('ru')).run();

      verify(
        () => functions.createExecution(
          functionId: 'reports',
          xasync: false,
          path: '/reports/r1',
          method: ExecutionMethod.gET,
        ),
      ).called(1);
      verify(
        () => functions.createExecution(
          functionId: 'reports',
          xasync: false,
          path: '/reports/r1',
          method: ExecutionMethod.gET,
          headers: {'Accept-Language': 'ru'},
        ),
      ).called(1);
    });

    test('a refusal of one route is its own', () async {
      answer(() => _execution(code: 404));

      final result = await reports.getReport(reportId: 'r1').run();

      expect(result.getLeft().toNullable(), isA<GetReportNotFound>());
    });

    test('the 404 of the router for a route the function does not have is '
        'no refusal of the route', () async {
      const body = '{"type":"route_not_found","message":"No route"}';
      answer(() => _execution(code: 404, body: body));

      final result = await reports.getReport(reportId: 'r1').run();

      expect(
        result.getLeft().toNullable(),
        isA<GetReportUnknownStatus>()
            .having((failure) => failure.statusCode, 'statusCode', 404)
            .having((failure) => failure.body, 'body', body),
      );
    });
  });

  test('a list of plain values reads them softly', () async {
    answer(() => _execution(body: '["a", 2]'));

    final result = await reports.getTags().run();

    expect(result.match((failure) => failure, (tags) => tags), ['a', '2']);
  });

  group('an async route', () {
    test('starts the function and gives the id of the execution; a time '
        'goes to the server', () async {
      answer(() => _execution(status: 'scheduled', code: 0));

      final result = await reports
          .countView(
            input: const ViewEvent(reportId: 'r1'),
            at: Some(DateTime.utc(2026, 12, 3, 9)),
          )
          .run();

      expect(
        result,
        const Right<CountViewException, ExecutionId>(ExecutionId('e1')),
      );
      verify(
        () => functions.createExecution(
          functionId: 'reports',
          body: '{"reportId":"r1"}',
          xasync: true,
          path: '/views',
          method: ExecutionMethod.pOST,
          headers: {'content-type': 'application/json'},
          scheduledAt: '2026-12-03T09:00:00.000Z',
        ),
      ).called(1);
    });

    test('the executions of the user are read by page, with filters', () async {
      when(
        () => functions.listExecutions(
          functionId: any(named: 'functionId'),
          queries: any(named: 'queries'),
          total: any(named: 'total'),
        ),
      ).thenAnswer(
        (_) async => ExecutionList(total: 1, executions: [_execution()]),
      );

      final result = await reports
          .getExecutions(
            where: [ExecutionFields.state.equal(ExecutionState.failed)],
            orderBy: [ExecutionFields.createdAt.desc],
          )
          .run();

      result.match(
        (failure) => fail('$failure'),
        (page) => expect(page.items.single.id, const ExecutionId('e1')),
      );
      verify(
        () => functions.listExecutions(
          functionId: 'reports',
          queries: [
            Query.equal('status', 'failed'),
            Query.orderDesc(r'$createdAt'),
            Query.limit(25),
          ],
          total: true,
        ),
      ).called(1);
    });

    test('its execution is read by id', () async {
      when(
        () => functions.getExecution(functionId: 'reports', executionId: 'e1'),
      ).thenAnswer((_) async => _execution(code: 202));

      final result = await reports
          .getExecution(executionId: const ExecutionId('e1'))
          .run();

      result.match((failure) => fail('$failure'), (execution) {
        expect(execution.state, ExecutionState.completed);
        expect(execution.statusCode, const Some(202));
      });
    });
  });
}
