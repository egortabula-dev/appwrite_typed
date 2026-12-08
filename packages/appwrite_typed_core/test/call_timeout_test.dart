import 'dart:async';

import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

void main() {
  test('a task that answers in time is not touched', () async {
    final result = await TaskEither<String, int>.right(
      1,
    ).timedOut(const Some(Duration(seconds: 1)), () => 'timed out').run();

    expect(result, const Right<String, int>(1));
  });

  test(
    'a task that does not answer in time fails with what it is given',
    () async {
      final never = Completer<Either<String, int>>();

      final result = await TaskEither<String, int>(() => never.future)
          .timedOut(const Some(Duration(milliseconds: 20)), () => 'timed out')
          .run();

      expect(result, const Left<String, int>('timed out'));
    },
  );

  test('a failure that comes in time stays what it was', () async {
    final result = await TaskEither<String, int>.left(
      'not found',
    ).timedOut(const Some(Duration(seconds: 1)), () => 'timed out').run();

    expect(result, const Left<String, int>('not found'));
  });

  test('without a limit it is the task itself', () {
    final task = TaskEither<String, int>.right(1);

    expect(
      identical(task.timedOut(const Option.none(), () => 'timed out'), task),
      isTrue,
    );
  });

  test('the limit is counted again every time the task is run', () async {
    var runs = 0;
    final task = TaskEither<String, int>(() async {
      runs++;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return const Right(1);
    }).timedOut(const Some(Duration(seconds: 1)), () => 'timed out');

    await task.run();
    await task.run();

    expect(runs, 2);
  });

  test('an observer hears a timeout as a failure', () async {
    final lines = <String>[];
    final never = Completer<Either<String, int>>();

    await TaskEither<String, int>(() => never.future)
        .timedOut(const Some(Duration(milliseconds: 20)), () => 'TimedOut()')
        .observed(
          Some(LineObserver(lines.add)),
          const ClientCall(
            client: 'PostsClient',
            method: 'getPosts',
            targetKind: CallTargetKind.table,
            target: 'posts',
          ),
        )
        .run();

    expect(
      lines.last,
      matches(r'^✗ PostsClient\.getPosts.* ms: TimedOut\(\)$'),
    );
  });

  test('the default limit is thirty seconds', () {
    expect(defaultCallTimeout, const Duration(seconds: 30));
  });
}
