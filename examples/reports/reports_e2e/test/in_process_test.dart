import 'dart:async';

import 'package:appwrite_typed/testing.dart';
import 'package:dart_appwrite/dart_appwrite.dart' as sdk;
import 'package:dart_appwrite/models.dart' as models;
import 'package:flutter_test/flutter_test.dart';
import 'package:reports_client/reports_client.dart';
import 'package:reports_e2e/reports_e2e.dart';
import 'package:reports_function/reports_function.dart' as function;
import 'package:reports_function/routes.dart';

import 'scenarios.dart';

const _env = function.ReportsEnv(reportsRegion: 'eu');

/// The clients of the function: its tables in memory, a project that has
/// no users, and no execution of functions or videos, which its routes do
/// not use.
function.ReportsClients _clients(function.RouteRequest request) =>
    function.ReportsClients(
      tablesDB: _memory,
      users: _NoUsers(),
      functions: _NoFunctions(),
      videos: sdk.Videos(sdk.Client()),
      databaseId: 'in-process',
    );

final _memory = MemoryTablesDB();

/// The users of a project that has none.
final class _NoUsers implements sdk.Users {
  @override
  Future<models.User> get({required String userId}) async =>
      throw sdk.AppwriteException('User not found', 404, 'user_not_found');

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// Functions the routes never call.
final class _NoFunctions implements sdk.Functions {
  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// Routes whose `getTags` is not written yet.
final class _Unfinished extends ReportsRoutesImpl {
  _Unfinished() : super(env: _env, clients: _clients);

  @override
  FutureOr<List<String>> getTags(function.RouteRequest request) =>
      throw UnimplementedError('getTags');
}

ReportsFunctionClient _client(FakeFunctions functions) => ReportsFunctionClient(
  functions: functions,
  domain: functions.domain('reports'),
);

void main() {
  group('the generated client against the generated function', () {
    reportsScenarios(
      () => _client(
        reportsInProcess(
          function
              .buildReportsRouter(
                ReportsRoutesImpl(env: _env, clients: _clients),
              )
              .handle,
        ),
      ),
      region: 'eu',
    );
  });

  test('a route the deployed function lacks is an unknown status, '
      'even where the route declares 404', () async {
    // Arrange: a function with no routes at all.
    final client = _client(reportsInProcess(function.FunctionRouter().handle));

    // Act
    final failure = failureOf(await client.getReport(reportId: 'r1').run());

    // Assert
    expect(
      failure,
      isA<GetReportUnknownStatus>().having(
        (failure) => failure.statusCode,
        'statusCode',
        404,
      ),
    );
  });

  test('a route not written yet is an unknown status 500', () async {
    // Arrange
    final client = _client(
      reportsInProcess(function.buildReportsRouter(_Unfinished()).handle),
    );

    // Act
    final failure = failureOf(await client.getTags().run());

    // Assert
    expect(
      failure,
      isA<GetTagsUnknownStatus>().having(
        (failure) => failure.statusCode,
        'statusCode',
        500,
      ),
    );
  });

  test('a function that does not answer did not finish', () async {
    // Arrange
    final client = _client(
      FakeFunctions({'reports': (_) => throw StateError('crashed')}),
    );

    // Act
    final failure = failureOf(await client.getTags().run());

    // Assert
    expect(failure, isA<GetTagsDidNotFinish>());
  });

  test('a body the function does not take is an unknown status 400', () async {
    // Arrange: the client of another build sends a period the function does
    // not know.
    final functions = reportsInProcess(
      function
          .buildReportsRouter(
            ReportsRoutesImpl(env: _env, clients: _clients),
          )
          .handle,
    );

    // Act
    final failure = failureOf(
      await _client(functions)
          .createReport(
            input: const ReportRequest(period: UnknownValue('year')),
            idempotencyKey: 'k1',
          )
          .run(),
    );

    // Assert
    expect(
      failure,
      isA<CreateReportUnknownStatus>().having(
        (failure) => failure.statusCode,
        'statusCode',
        400,
      ),
    );
    expect(functions.calls.single.body, '{"period":"year"}');
  });
}
