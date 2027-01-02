import 'dart:async';

import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

class _Recorder extends ClientObserver {
  final events = <String>[];

  @override
  void onCall(ClientCall call) => events.add('call ${call.name}');

  @override
  void onSuccess(ClientCall call, Duration took) =>
      events.add('success ${call.name}');

  @override
  void onFailure(ClientCall call, Object failure, Duration took) =>
      events.add('failure ${call.name} $failure');

  @override
  void onPartial(ClientCall call, List<MappingFailure> failures) => events.add(
    'partial ${call.name} ${failures.map((failure) => failure.itemId)}',
  );

  @override
  void onListen(ClientCall call) => events.add('listen ${call.name}');

  @override
  void onStreamFailure(ClientCall call, Object failure) =>
      events.add('stream failure ${call.name} $failure');

  @override
  void onClose(ClientCall call, Duration lasted) =>
      events.add('close ${call.name}');
}

MappingFailure _notDecoded(String id) =>
    MappingFailure(itemId: id, error: 'bad', stackTrace: StackTrace.empty);

class _Throwing extends ClientObserver {
  @override
  void onCall(ClientCall call) => throw StateError('observer');

  @override
  void onSuccess(ClientCall call, Duration took) => throw StateError('o');

  @override
  void onFailure(ClientCall call, Object failure, Duration took) =>
      throw StateError('o');

  @override
  void onPartial(ClientCall call, List<MappingFailure> failures) =>
      throw StateError('o');

  @override
  void onListen(ClientCall call) => throw StateError('o');

  @override
  void onStreamFailure(ClientCall call, Object failure) =>
      throw StateError('o');

  @override
  void onClose(ClientCall call, Duration lasted) => throw StateError('o');
}

const _call = ClientCall(
  client: 'PostsClient',
  method: 'getPost',
  targetKind: CallTargetKind.table,
  target: 'posts',
  itemId: Some('p1'),
);

void main() {
  group('ClientCall', () {
    test('names itself and prints what it works on', () {
      expect(_call.name, 'PostsClient.getPost');
      expect('$_call', 'PostsClient.getPost(table posts, p1)');
      const signOut = ClientCall(
        client: 'AuthClient',
        method: 'signOut',
        targetKind: CallTargetKind.account,
        target: 'account',
      );
      expect('$signOut', 'AuthClient.signOut(account account)');
    });
  });

  group('a watched task', () {
    test('tells the observer the start and the success, in order', () async {
      // Arrange
      final recorder = _Recorder();
      final task = TaskEither<String, int>(() async {
        recorder.events.add('running');
        return const Right(1);
      }).observed(Some(recorder), _call);

      // Act
      final result = await task.run();

      // Assert
      expect(result, const Right<String, int>(1));
      expect(recorder.events, [
        'call PostsClient.getPost',
        'running',
        'success PostsClient.getPost',
      ]);
    });

    test('tells the observer the failure the task returned', () async {
      // Arrange
      final recorder = _Recorder();

      // Act
      final result = await TaskEither<String, int>.left(
        'not found',
      ).observed(Some(recorder), _call).run();

      // Assert
      expect(result, const Left<String, int>('not found'));
      expect(recorder.events.last, 'failure PostsClient.getPost not found');
    });

    test('tells nothing until it is run, and every time it is run', () async {
      // Arrange
      final recorder = _Recorder();
      final task = TaskEither<String, int>.right(
        1,
      ).observed(Some(recorder), _call);

      // Assert
      expect(recorder.events, isEmpty);

      // Act
      await task.run();
      await task.run();

      // Assert
      expect(recorder.events.where((e) => e.startsWith('call')), hasLength(2));
    });

    test('is the task itself without an observer', () {
      // Arrange
      final task = TaskEither<String, int>.right(1);

      // Act
      final watched = task.observed(const Option.none(), _call);

      // Assert
      expect(identical(watched, task), isTrue);
    });

    test('is not broken by an observer that throws', () async {
      // Act
      final ok = await TaskEither<String, int>.right(
        1,
      ).observed(Some(_Throwing()), _call).run();
      final failed = await TaskEither<String, int>.left(
        'no',
      ).observed(Some(_Throwing()), _call).run();

      // Assert
      expect(ok, const Right<String, int>(1));
      expect(failed, const Left<String, int>('no'));
    });
  });

  group('a watched stream', () {
    test('tells the observer when listening starts and when it is '
        'cancelled, not the events', () async {
      // Arrange
      final recorder = _Recorder();
      final source = StreamController<int>();
      final watched = source.stream.observed(Some(recorder), _call);

      // Assert
      expect(recorder.events, isEmpty);

      // Act
      final seen = <int>[];
      final listening = watched.listen(seen.add);
      source
        ..add(1)
        ..add(2);
      await Future<void>.delayed(Duration.zero);
      await listening.cancel();

      // Assert
      expect(seen, [1, 2]);
      expect(recorder.events, [
        'listen PostsClient.getPost',
        'close PostsClient.getPost',
      ]);
      expect(source.hasListener, isFalse);
    });

    test('tells the observer once when the stream ends by itself', () async {
      // Arrange
      final recorder = _Recorder();

      // Act
      final seen = await Stream.fromIterable([
        1,
        2,
      ]).observed(Some(recorder), _call).toList();

      // Assert
      expect(seen, [1, 2]);
      expect(recorder.events.where((e) => e.startsWith('close')), hasLength(1));
    });

    test('passes errors on and survives an observer that throws', () async {
      // Arrange
      final watched = Stream<int>.error(
        StateError('source'),
      ).observed(Some(_Throwing()), _call);

      // Act and assert
      await expectLater(watched, emitsError(isA<StateError>()));
    });

    test('is the stream itself without an observer', () {
      // Arrange
      const stream = Stream<int>.empty();

      // Assert
      expect(
        identical(stream.observed(const Option.none(), _call), stream),
        isTrue,
      );
    });
  });

  group('a page of which some rows were not decoded', () {
    TaskEither<String, PartialList<int>> page(List<MappingFailure> failures) =>
        TaskEither.right(
          PartialList(
            items: const [1],
            failures: failures,
            total: const Option.none(),
          ),
        );

    test('is a success that is also reported with the rows', () async {
      // Arrange
      final recorder = _Recorder();

      // Act
      final result = await page([
        _notDecoded('a'),
        _notDecoded('b'),
      ]).observed(Some(recorder), _call).run();

      // Assert
      expect(result.isRight(), isTrue);
      expect(recorder.events, [
        'call PostsClient.getPost',
        'success PostsClient.getPost',
        'partial PostsClient.getPost (a, b)',
      ]);
    });

    test('is not reported when every row was decoded', () async {
      // Arrange
      final recorder = _Recorder();

      // Act
      await page(const []).observed(Some(recorder), _call).run();

      // Assert
      expect(recorder.events, [
        'call PostsClient.getPost',
        'success PostsClient.getPost',
      ]);
    });

    test('is returned as it is when the observer throws', () async {
      // Act
      final result = await page([
        _notDecoded('a'),
      ]).observed(Some(_Throwing()), _call).run();

      // Assert
      expect(result.toNullable()?.failures.single.itemId, 'a');
    });
  });

  group('a failure a stream gives', () {
    test('as a value is reported, and the stream goes on', () async {
      // Arrange
      final recorder = _Recorder();
      final stream = Stream<Either<String, int>>.fromIterable(const [
        Right(1),
        Left('lost'),
        Right(2),
      ]);

      // Act
      final events = await stream.observed(Some(recorder), _call).toList();

      // Assert
      expect(events, const [
        Right<String, int>(1),
        Left<String, int>('lost'),
        Right<String, int>(2),
      ]);
      expect(recorder.events, [
        'listen PostsClient.getPost',
        'stream failure PostsClient.getPost lost',
        'close PostsClient.getPost',
      ]);
    });

    test('as an error is reported and passed on', () async {
      // Arrange
      final recorder = _Recorder();
      final stream = Stream<int>.error(StateError('broken'));

      // Act
      final errors = <Object>[];
      await stream
          .observed(Some(recorder), _call)
          .handleError(errors.add)
          .drain<void>();

      // Assert
      expect(errors.single, isA<StateError>());
      expect(recorder.events[1], contains('stream failure'));
    });

    test('reaches the listener when the observer throws', () async {
      // Act
      final events = await Stream<Either<String, int>>.value(
        const Left('lost'),
      ).observed(Some(_Throwing()), _call).toList();

      // Assert
      expect(events, const [Left<String, int>('lost')]);
    });

    test('is not taken from an event that is not one', () async {
      // Arrange
      final recorder = _Recorder();

      // Act
      await Stream<Object>.fromIterable([
        1,
        'text',
        const Right<String, int>(1),
      ]).observed(Some(recorder), _call).drain<void>();

      // Assert
      expect(recorder.events, [
        'listen PostsClient.getPost',
        'close PostsClient.getPost',
      ]);
    });
  });

  test('a paused listener is not run ahead of by the observer', () async {
    // Arrange
    final recorder = _Recorder();
    final source = StreamController<Either<String, int>>();
    final received = <Either<String, int>>[];
    final listening =
        source.stream.observed(Some(recorder), _call).listen(received.add)
          ..pause();

    // Act
    source.add(const Left('lost'));
    await Future<void>.delayed(Duration.zero);
    final whilePaused = [...recorder.events];
    listening.resume();
    await Future<void>.delayed(Duration.zero);
    await listening.cancel();
    await source.close();

    // Assert
    expect(whilePaused, ['listen PostsClient.getPost']);
    expect(received, const [Left<String, int>('lost')]);
    expect(
      recorder.events,
      contains('stream failure PostsClient.getPost lost'),
    );
  });

  test('a row that was not decoded is written without what it held', () {
    // Arrange: a decoder says what it could not read by quoting it.
    const failure = MappingFailure(
      itemId: 'u1',
      error: FormatException('passport 4510 123456'),
      stackTrace: StackTrace.empty,
    );

    // Assert
    expect('$failure', 'MappingFailure(itemId: u1, error: FormatException)');
    expect('$failure', isNot(contains('4510')));
  });

  test('LineObserver writes one line per event', () async {
    // Arrange
    final lines = <String>[];
    final observer = Some(LineObserver(lines.add));

    // Act
    await TaskEither<String, int>.right(1).observed(observer, _call).run();
    await TaskEither<String, int>.left('no').observed(observer, _call).run();

    // Assert
    expect(lines[0], '→ PostsClient.getPost(table posts, p1)');
    expect(
      lines[1],
      matches(r'^✓ PostsClient\.getPost\(table posts, p1\) \d+ ms$'),
    );
    expect(
      lines[3],
      matches(r'^✗ PostsClient\.getPost\(table posts, p1\) \d+ ms: no$'),
    );
  });

  test('LineObserver writes the lines of failures to writeFailure when it '
      'is given', () async {
    // Arrange
    final lines = <String>[];
    final failures = <String>[];
    final observer = Some(LineObserver(lines.add, writeFailure: failures.add));

    // Act
    await TaskEither<String, int>.right(1).observed(observer, _call).run();
    await TaskEither<String, int>.left('no').observed(observer, _call).run();
    await Stream<Either<String, int>>.value(
      const Left('lost'),
    ).observed(observer, _call).drain<void>();

    // Assert
    expect(lines.where((line) => line.startsWith('✗')), isEmpty);
    expect(failures, [
      matches(r'^✗ PostsClient\.getPost\(table posts, p1\) \d+ ms: no$'),
      '✗ PostsClient.getPost(table posts, p1) event: lost',
    ]);
  });

  group('LineObserver with isExpected', () {
    Future<void> failWith(Option<ClientObserver> observer, String failure) =>
        TaskEither<String, int>.left(failure).observed(observer, _call).run();

    test('writes the line of an expected failure to write, of any other to '
        'writeFailure', () async {
      // Arrange
      final lines = <String>[];
      final failures = <String>[];
      final asked = <String>[];
      final observer = Some(
        LineObserver(
          lines.add,
          writeFailure: failures.add,
          isExpected: (call, failure) {
            asked.add('${call.name} $failure');
            return failure == 'gone';
          },
        ),
      );

      // Act
      await TaskEither<String, int>.right(1).observed(observer, _call).run();
      await failWith(observer, 'gone');
      await failWith(observer, 'no');

      // Assert
      expect(lines.where((line) => line.startsWith('✗')), [
        matches(r'^✗ PostsClient\.getPost\(table posts, p1\) \d+ ms: gone$'),
      ]);
      expect(failures, [
        matches(r'^✗ PostsClient\.getPost\(table posts, p1\) \d+ ms: no$'),
      ]);
      expect(asked, ['PostsClient.getPost gone', 'PostsClient.getPost no']);
    });

    test('tells the failures of a stream apart too', () async {
      // Arrange
      final lines = <String>[];
      final failures = <String>[];

      // Act
      await Stream<Either<String, int>>.fromIterable(const [
            Left('offline'),
            Left('lost'),
          ])
          .observed(
            Some(
              LineObserver(
                lines.add,
                writeFailure: failures.add,
                isExpected: (_, failure) => failure == 'offline',
              ),
            ),
            _call,
          )
          .drain<void>();

      // Assert
      expect(
        lines,
        contains('✗ PostsClient.getPost(table posts, p1) event: offline'),
      );
      expect(failures, ['✗ PostsClient.getPost(table posts, p1) event: lost']);
    });

    test('takes a failure it throws on for an unexpected one', () async {
      // Arrange
      final failures = <String>[];

      // Act
      await failWith(
        Some(
          LineObserver(
            (_) {},
            writeFailure: failures.add,
            isExpected: (_, _) => throw StateError('predicate'),
          ),
        ),
        'no',
      );

      // Assert
      expect(failures, [endsWith(': no')]);
    });

    test('writes every line to write without writeFailure', () async {
      // Arrange
      final lines = <String>[];
      final observer = Some(
        LineObserver(lines.add, isExpected: (_, failure) => failure == 'gone'),
      );

      // Act
      await failWith(observer, 'gone');
      await failWith(observer, 'no');

      // Assert
      expect(lines.where((line) => line.startsWith('✗')), hasLength(2));
    });
  });

  test('LineObserver writes the rows of a page that were not decoded and '
      'the failures of a stream', () async {
    // Arrange
    final lines = <String>[];
    final observer = Some(LineObserver(lines.add));

    // Act
    await TaskEither<String, PartialList<int>>.right(
      PartialList(
        items: const [],
        failures: [_notDecoded('a'), _notDecoded('b')],
        total: const Option.none(),
      ),
    ).observed(observer, _call).run();
    await Stream<Either<String, int>>.value(
      const Left('lost'),
    ).observed(observer, _call).drain<void>();

    // Assert
    expect(
      lines[2],
      '! PostsClient.getPost(table posts, p1) 2 not decoded: a, b',
    );
    expect(lines[4], '✗ PostsClient.getPost(table posts, p1) event: lost');
  });
}
