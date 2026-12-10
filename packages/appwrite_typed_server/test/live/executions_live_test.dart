// Runs a function of the test server with an API key, reads its
// executions and deletes them, over dart_appwrite.
//
// Skipped unless APPWRITE_API_KEY is set. The test calls the function
// `appwrite-typed-auth` that the live tests of the auth client deploy, at a
// path it refuses with 400, so it signs nobody in. It deletes every
// execution it made.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

const _function = 'appwrite-typed-auth';
const _path = '/frl390-probe';

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).fold((failure) => failure, (value) => fail('$value'));

void main() {
  late Functions functions;
  late FunctionExecutions executions;
  final made = <ExecutionId>[];

  setUpAll(() {
    if (_key == null) return;
    functions = Functions(
      AppwriteServer.connect(
        endpoint: _endpoint,
        project: _project,
        apiKey: _key!,
      ).client,
    );
    executions = FunctionExecutions(functions, functionId: _function);
  });

  tearDownAll(() async {
    for (final id in made) {
      await executions.delete(id).run();
    }
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    late ExecutionId called;

    test(
      'runs the function and gets its answer, whatever its status',
      () async {
        // Act
        final answer = await _value(
          executions.call(method: ExecutionMethod.gET, path: _path),
        );
        called = answer.executionId;
        made.add(called);

        // Assert
        expect(answer.finished, isTrue);
        expect(answer.statusCode, 400);
        expect(answer.body, contains('request_invalid'));
      },
    );

    test('reads the execution and finds it in a page by its path', () async {
      // Act
      final read = await _value(executions.get(called));
      final page = await _value(
        executions.list(where: [ExecutionFields.path.equal(_path)]),
      );

      // Assert
      expect(read.state, ExecutionState.completed);
      expect(read.statusCode, const Some(400));
      expect(read.path, _path);
      expect(page.items.map((execution) => execution.id), contains(called));
    });

    test('deletes the execution; then it is not found', () async {
      // Act
      await _value(executions.delete(called));
      made.remove(called);
      final read = await _failure(executions.get(called));
      final again = await _failure(executions.delete(called));

      // Assert
      expect(read, isA<GetExecutionNotFound>());
      expect(again, isA<DeleteExecutionNotFound>());
    });

    test('deletes a queued execution before it runs', () async {
      // Act
      final started = await _value(
        executions.start(method: ExecutionMethod.gET, path: _path),
      );
      made.add(started);
      await _value(executions.delete(started));
      made.remove(started);
      final read = await _failure(executions.get(started));

      // Assert
      expect(read, isA<GetExecutionNotFound>());
    });

    test('a function that is not there is unavailable', () async {
      // Act
      final failure = await _failure(
        FunctionExecutions(
          functions,
          functionId: 'frl390-missing',
        ).call(method: ExecutionMethod.gET, path: '/'),
      );

      // Assert
      expect(failure, isA<ExecutionUnavailable>());
    });
  });
}
