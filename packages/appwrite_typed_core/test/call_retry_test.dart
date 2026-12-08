import 'dart:async';

import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

class _Offline implements NoConnectionFailure {}

class _Late implements TimedOutFailure {}

class _Limited implements RateLimitedFailure {}

class _Forbidden implements ForbiddenFailure {}

class _ServerError implements ServerErrorFailure {
  _ServerError(this.statusCode);

  @override
  final int statusCode;
}

class _Retries extends ClientObserver {
  final seen = <(int, Object)>[];

  @override
  void onRetry(ClientCall call, int attempt, Object failure) =>
      seen.add((attempt, failure));
}

class _Broken extends ClientObserver {
  @override
  void onRetry(ClientCall call, int attempt, Object failure) =>
      throw StateError('broken');
}

const _call = ClientCall(
  client: 'PostsClient',
  method: 'getPost',
  targetKind: CallTargetKind.table,
  target: 'posts',
);

const Option<RetryPolicy> _quick = Some(
  RetryPolicy(firstPause: Duration(milliseconds: 2)),
);

void main() {
  late int runs;
  setUp(() => runs = 0);

  /// Fails with [failures], one after another, and then gives 1.
  TaskEither<Object, int> failing(List<Object> failures) => TaskEither(
    () async =>
        runs++ < failures.length ? Left(failures[runs - 1]) : const Right(1),
  );

  for (final failure in [
    _Offline(),
    _ServerError(502),
    _ServerError(503),
    _ServerError(504),
  ]) {
    test('${failure.runtimeType} is followed by another try', () async {
      final observer = _Retries();

      final result = await failing([
        failure,
        failure,
      ]).retried(_quick, Some(observer), _call).run();

      expect(result, const Right<Object, int>(1));
      expect(runs, 3);
      expect(observer.seen, [(2, failure), (3, failure)]);
    });
  }

  for (final failure in [
    _Late(),
    _Limited(),
    _Forbidden(),
    _ServerError(500),
    'something else',
  ]) {
    test('$failure is returned at once', () async {
      final result = await failing([
        failure,
      ]).retried(_quick, const Option.none(), _call).run();

      expect(result.getLeft().toNullable(), same(failure));
      expect(runs, 1);
    });
  }

  test('after the last try the last failure is returned', () async {
    final failures = [_Offline(), _Offline(), _ServerError(503), _Offline()];

    final result = await failing(
      failures,
    ).retried(_quick, const Option.none(), _call).run();

    expect(result.getLeft().toNullable(), same(failures[2]));
    expect(runs, 3);
  });

  test('without a policy it is the task itself', () {
    final task = failing([]);

    expect(
      identical(
        task.retried(const Option.none(), const Option.none(), _call),
        task,
      ),
      isTrue,
    );
  });

  test('a pause that does not fit in the limit is not begun', () async {
    final offline = _Offline();
    final watch = Stopwatch()..start();

    final result = await failing([offline])
        .retried(
          const Some(RetryPolicy(firstPause: Duration(seconds: 5))),
          const Option.none(),
          _call,
          within: const Some(Duration(seconds: 1)),
        )
        .run();

    expect(result.getLeft().toNullable(), same(offline));
    expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
  });

  test('a try that fails after the limit is not followed by another', () async {
    final result =
        await TaskEither<Object, int>(() async {
              runs++;
              await Future<void>.delayed(const Duration(milliseconds: 40));
              return Left(_Offline());
            })
            .retried(
              _quick,
              const Option.none(),
              _call,
              within: const Some(Duration(milliseconds: 20)),
            )
            .timedOut(const Some(Duration(milliseconds: 20)), _Late.new)
            .run();
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(result.getLeft().toNullable(), isA<_Late>());
    expect(runs, 1);
  });

  test('an observer that throws does not break the call', () async {
    final result = await failing([
      _Offline(),
    ]).retried(_quick, Some(_Broken()), _call).run();

    expect(result, const Right<Object, int>(1));
  });

  test('LineObserver writes a line for every further try', () {
    final lines = <String>[];

    LineObserver(lines.add).onRetry(_call, 2, 'offline');

    expect(lines, ['↻ PostsClient.getPost(table posts) try 2: offline']);
  });

  test('the pauses double up to the longest, give or take a half', () {
    const policy = RetryPolicy(attempts: 100);
    Duration pause(int attempt, [double random = 0.5]) =>
        policy.pauseAfter(attempt, random: random);

    expect(pause(1), const Duration(milliseconds: 500));
    expect(pause(2), const Duration(seconds: 1));
    expect(pause(3), const Duration(seconds: 2));
    expect(pause(99), RetryPolicy.longestPause);
    expect(pause(1, 0), const Duration(milliseconds: 250));
    expect(pause(1, 1), const Duration(milliseconds: 750));
  });
}
