import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:appwrite_typed/testing.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

void main() {
  late FakeFunctions functions;
  late FunctionExecutions executions;

  setUp(() {
    functions = FakeFunctions({
      'reports': (call) => switch (call.path) {
        '/busy' => const FakeFunctionAnswer(503, body: '{"type":"busy"}'),
        '/crash' => throw StateError('boom'),
        _ => FakeFunctionAnswer(
          201,
          body: call.body ?? '',
          headers: const {'x-trace': 't1'},
        ),
      },
    });
    executions = FunctionExecutions(functions, functionId: 'reports');
  });

  test('runs the function and hands its answer to the client', () async {
    // Act
    final result = await executions
        .call(
          method: ExecutionMethod.pOST,
          path: '/reports',
          body: const Some('{"a":1}'),
          headers: const {'Idempotency-Key': 'k1'},
        )
        .run();

    // Assert
    final response = result.getOrElse((failure) => fail('$failure'));
    expect(response.statusCode, 201);
    expect(response.body, '{"a":1}');
    expect(response.finished, isTrue);
    final call = functions.calls.single;
    expect(call.method, ExecutionMethod.pOST);
    expect(call.path, '/reports');
    expect(call.headers, {
      'Idempotency-Key': 'k1',
      'content-type': 'application/json',
    });
    expect(call.isAsync, isFalse);
  });

  test('keeps a 5xx with a body as the answer of the function', () async {
    // Act
    final result = await executions
        .call(method: ExecutionMethod.gET, path: '/busy')
        .run();

    // Assert
    final response = result.getOrElse((failure) => fail('$failure'));
    expect(response.statusCode, 503);
    expect(response.finished, isTrue);
  });

  test('gives a function that throws as one that did not finish', () async {
    // Act
    final result = await executions
        .call(method: ExecutionMethod.gET, path: '/crash')
        .run();

    // Assert
    final response = result.getOrElse((failure) => fail('$failure'));
    expect(response.statusCode, 500);
    expect(response.body, isEmpty);
    expect(response.finished, isFalse);
  });

  test('refuses a function it does not have, as the server does', () async {
    // Act
    final result = await FunctionExecutions(
      functions,
      functionId: 'other',
    ).call(method: ExecutionMethod.gET, path: '/').run();

    // Assert
    expect(result.getLeft().toNullable(), isA<ExecutionUnavailable>());
  });

  test('refuses a header of Appwrite, as the server does', () async {
    // Act
    final result = await executions
        .call(
          method: ExecutionMethod.gET,
          path: '/',
          headers: const {'X-Appwrite-User-Id': 'u1'},
        )
        .run();

    // Assert
    expect(result.getLeft().toNullable(), isA<ExecutionRejected>());
    expect(functions.calls, isEmpty);
  });

  test('starts a run without waiting, and keeps its result', () async {
    // Act
    final id =
        (await executions
                .start(method: ExecutionMethod.pOST, path: '/views')
                .run())
            .getOrElse((failure) => fail('$failure'));
    final execution = (await executions.get(id).run()).getOrElse(
      (failure) => fail('$failure'),
    );

    // Assert
    expect(functions.calls.single.isAsync, isTrue);
    expect(execution.state, ExecutionState.completed);
    expect(execution.statusCode, const Some(201));
  });

  test('keeps a scheduled run without running it', () async {
    // Act
    final id =
        (await executions
                .start(
                  method: ExecutionMethod.pOST,
                  path: '/views',
                  at: Some(DateTime.utc(2030)),
                )
                .run())
            .getOrElse((failure) => fail('$failure'));
    final execution = (await executions.get(id).run()).getOrElse(
      (failure) => fail('$failure'),
    );

    // Assert
    expect(execution.state, ExecutionState.scheduled);
    expect(functions.calls, isEmpty);
  });

  test('lists the executions of the function', () async {
    // Arrange
    await executions.call(method: ExecutionMethod.gET, path: '/').run();
    await executions.call(method: ExecutionMethod.gET, path: '/busy').run();

    // Act
    final page = (await executions.list().run()).getOrElse(
      (failure) => fail('$failure'),
    );

    // Assert
    expect(page.items, hasLength(2));
  });
}
