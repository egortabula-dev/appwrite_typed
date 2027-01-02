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

/// The execution [id] as the server keeps it. Appwrite 2.8 records it a
/// moment after the function has answered.
Future<FunctionExecution> _recorded(
  FunctionExecutions executions,
  ExecutionId id,
) async {
  for (var i = 0; i < 20; i++) {
    final read = await executions.get(id).run();
    if (read case Right(:final value)) return value;
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  return _value(executions.get(id));
}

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
      final read = await _recorded(executions, called);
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

    test('deletes a scheduled execution before it runs', () async {
      // Act
      final started = await _value(
        executions.start(
          method: ExecutionMethod.gET,
          path: _path,
          at: Some(DateTime.now().add(const Duration(hours: 1))),
        ),
      );
      made.add(started);
      await _recorded(executions, started);
      await _value(executions.delete(started));
      made.remove(started);

      // Assert: the server removes it a moment later.
      var read = await executions.get(started).run();
      for (var i = 0; i < 20 && read.isRight(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        read = await executions.get(started).run();
      }
      expect(read.getLeft().toNullable(), isA<GetExecutionNotFound>());
    });

    test('a queued execution is not deleted until it ends', () async {
      // Act: a warm function ends before a single delete arrives, so many
      // are started at once and each deleted as soon as it is queued; the
      // server is still busy with some.
      ExecutionId? busy;
      DeleteExecutionException? failure;
      for (var round = 0; round < 5 && busy == null; round++) {
        final started = <ExecutionId>[];
        final deleted = <Either<DeleteExecutionException, Unit>>[];
        await Future.wait([
          for (var i = 0; i < 24; i++)
            () async {
              final id = await _value(
                executions.start(method: ExecutionMethod.gET, path: _path),
              );
              made.add(id);
              final result = await executions.delete(id).run();
              started.add(id);
              deleted.add(result);
            }(),
        ]);
        for (final (index, result) in deleted.indexed) {
          if (result case Left(:final value)) {
            busy = started[index];
            failure = value;
          } else {
            made.remove(started[index]);
          }
        }
      }

      // Assert
      expect(failure, isA<DeleteExecutionRejected>());
      for (var i = 0; i < 20; i++) {
        final state = (await _recorded(executions, busy!)).state;
        if (state == ExecutionState.completed) break;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      await _value(executions.delete(busy!));
      made.remove(busy);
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
