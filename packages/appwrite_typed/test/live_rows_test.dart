import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' show Row, RowList;
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import 'helpers/realtime_server.dart';

class _MockRealtime extends Mock implements Realtime {}

class _MockObserver extends Mock implements ClientObserver {}

typedef _Note = ({String id, int views});

const _views = NumColumn<_Note, int>('views');
const _title = StringColumn<_Note>('title');
const _call = ClientCall(
  client: 'NotesClient',
  method: 'liveNotes',
  targetKind: CallTargetKind.table,
  target: 'notes',
);

_Note _noteFromMap(Map<String, dynamic> map) =>
    (id: map[r'$id'] as String, views: map['views'] as int);

/// A failure of a read, of the kind [kind].
class _Failure implements Exception, ClientFailure {
  const _Failure(this.kind);

  @override
  final FailureKind kind;

  @override
  bool get mayHaveBeenApplied => false;
}

/// A table that only the test writes, and how the list read it.
class _Table {
  final rows = <String, Map<String, dynamic>>{};
  final reads = <List<Map<String, dynamic>>>[];

  /// What the next reads fail with.
  final failures = <_Failure>[];

  /// How long a read takes.
  Duration delay = Duration.zero;
  var _writes = 0;

  /// Writes a row, and gives the content of its event.
  Map<String, dynamic> write(String id, Object? views) {
    _writes++;
    final now = DateTime.utc(2026).add(Duration(seconds: _writes));
    return rows[id] = {
      r'$sequence': '${rows.length + 1}',
      r'$createdAt': now.toIso8601String(),
      ...?rows[id],
      r'$id': id,
      r'$updatedAt': now.toIso8601String(),
      'views': views,
    };
  }

  TaskEither<Exception, RowList> read(List<String> queries) => TaskEither(
    () async {
      final asked = [
        for (final query in queries) jsonDecode(query) as Map<String, dynamic>,
      ];
      reads.add(asked);
      final limit = (asked.last['values'] as List<dynamic>).single as int;
      final found = [
        for (final row in rows.values.take(limit)) Row.fromMap({...row}),
      ];
      await Future<void>.delayed(delay);
      return failures.isEmpty
          ? Right(RowList(total: 0, rows: found))
          : Left(failures.removeAt(0));
    },
  );
}

void main() {
  late _MockRealtime realtime;
  late StreamController<RealtimeMessage> source;
  late _Table table;
  late int closed;

  setUpAll(() {
    registerFallbackValue(_call);
    registerFallbackValue(Duration.zero);
    registerFallbackValue(Object());
  });

  setUp(() {
    realtime = _MockRealtime();
    source = StreamController<RealtimeMessage>.broadcast();
    table = _Table();
    closed = 0;
    when(
      () => realtime.subscribe(any(), queries: any(named: 'queries')),
    ).thenAnswer(
      (_) => RealtimeSubscription(
        close: () async => closed++,
        unsubscribe: () async {},
        update: ({channels, queries}) async {},
        channels: ['notes'],
        queries: const [],
        controller: source,
      ),
    );
  });

  LiveRows<_Note> live({
    List<ColumnFilter<_Note>> where = const [],
    List<Sort<_Note>> orderBy = const [],
    List<String> select = const ['*'],
    int limit = 2,
    Option<Duration> refreshEvery = const Option.none(),
    Realtime? through,
  }) => liveRows<_Note, _Note>(
    realtime: through ?? realtime,
    channel: 'notes',
    select: select,
    read: table.read,
    fromMap: _noteFromMap,
    decodesEvents: true,
    where: where,
    orderBy: orderBy,
    limit: limit,
    refreshEvery: refreshEvery,
  );

  void send(String kind, Map<String, dynamic> payload) => source.add(
    RealtimeMessage(
      events: ['tablesdb.main.tables.notes.rows.n.$kind'],
      payload: payload,
      channels: ['notes'],
      timestamp: '2026-01-01T00:00:00.000Z',
    ),
  );

  /// Runs [body] with a list that is listened to and read.
  void listening(
    LiveRows<_Note> list,
    void Function(FakeAsync async, List<LiveRowsState<_Note>> states) body, {
    bool isRead = true,
  }) => fakeAsync((async) {
    final states = <LiveRowsState<_Note>>[];
    final subscription = list.states.listen(states.add);
    if (isRead) async.elapse(const Duration(milliseconds: 1));
    body(async, states);
    unawaited(subscription.cancel());
    // The answer to a read may still be on its way.
    async.elapse(table.delay);
    expect(async.pendingTimers, isEmpty, reason: 'nothing runs on');
    expect(closed, 1);
  });

  List<String> ids(LiveRowsState<_Note> state) => [
    for (final note in state.rows) note.id,
  ];

  group('reading', () {
    test('is loading first, then shows the rows', () {
      table
        ..write('a', 1)
        ..write('b', 2)
        ..write('c', 3);
      listening(live(), (async, states) {
        expect(states, hasLength(2));
        expect(states.first, const LiveRowsState<_Note>.loading());
        expect(states.first.isLoaded, isFalse);
        expect(ids(states.last), ['a', 'b']);
        expect(states.last.isLoaded, isTrue);
        expect(states.last.hasMore, isTrue);
        expect(states.last.problem, const Option<Never>.none());
      });
    });

    test('asks for one row more, breaks ties by the number of the row in the '
        'direction of the order, and leaves the subscription whole', () {
      listening(
        live(where: [_views.greaterThan(0)], orderBy: [_views.desc]),
        (async, states) {
          expect(
            [
              for (final query in table.reads.single)
                (query['method'], query['attribute'], query['values']),
            ].toString(),
            '[(select, null, [*]), (greaterThan, views, [0]), '
            r'(orderDesc, views, null), (orderDesc, $sequence, null), '
            '(limit, null, [3])]',
          );
          verify(() => realtime.subscribe(['notes'], queries: [])).called(1);
        },
      );
    });

    test('reads the columns of the order, which a model may leave out', () {
      listening(live(select: ['title'], orderBy: [_views.asc]), (_, _) {
        expect(table.reads.single.first['values'], ['title', 'views']);
      });
    });

    test('refuses what has no meaning in a live list', () {
      // Arrange
      const join = Join<_Note, _Note>(
        table: 'users',
        alias: 'author',
        on: [('author', r'$id')],
      );

      // Assert
      expect(() => live(orderBy: [Sort.random()]), throwsArgumentError);
      expect(
        () => live(orderBy: [join.sort(_views.asc)]),
        throwsArgumentError,
      );
      expect(() => live(limit: 0), throwsArgumentError);
      expect(() => live(limit: liveRowsMaxLimit + 1), throwsArgumentError);
    });

    test('a failure that may pass is tried again, more and more rarely', () {
      table
        ..write('a', 1)
        ..failures.addAll(
          List.filled(3, const _Failure(FailureKind.noConnection)),
        );
      listening(live(), (async, states) {
        expect(states.last.isLoaded, isFalse);
        expect(
          states.last.problem.toNullable(),
          isA<WatchReadFailed>().having(
            (problem) => problem.cause,
            'cause',
            isA<_Failure>(),
          ),
        );
        async.elapse(const Duration(seconds: 2));
        expect(table.reads, hasLength(2));
        async.elapse(const Duration(seconds: 3));
        expect(table.reads, hasLength(2));
        async.elapse(const Duration(seconds: 1));
        expect(table.reads, hasLength(3));
        async.elapse(const Duration(seconds: 8));
        expect(ids(states.last), ['a']);
        expect(states.last.problem, const Option<Never>.none());
      });
    });

    test('another failure waits for an event', () {
      table.failures.add(const _Failure(FailureKind.forbidden));
      listening(live(), (async, states) {
        async.elapse(const Duration(minutes: 5));
        expect(table.reads, hasLength(1));

        send('create', table.write('a', 1));
        async.elapse(const Duration(seconds: 1));
        expect(ids(states.last), ['a']);
      });
    });

    test('keeps the rows when a later read fails', () {
      table.write('a', 1);
      final list = live();
      listening(list, (async, states) {
        table.failures.add(const _Failure(FailureKind.forbidden));
        Either<WatchReadFailed, Unit>? outcome;
        unawaited(list.refresh().then((value) => outcome = value));
        async.elapse(const Duration(seconds: 1));

        expect(outcome?.isLeft(), isTrue);
        expect(ids(states.last), ['a']);
        expect(states.last.problem.toNullable(), isA<WatchReadFailed>());
      });
    });
  });

  group('events', () {
    test('change the rows without a read', () {
      table.write('a', 1);
      listening(live(orderBy: [_views.desc]), (async, states) {
        send('create', table.write('b', 5));
        async.flushMicrotasks();
        expect(ids(states.last), ['b', 'a']);

        send('update', table.write('a', 9));
        async.flushMicrotasks();
        expect(ids(states.last), ['a', 'b']);

        send('delete', table.rows.remove('a')!);
        async.flushMicrotasks();
        expect(ids(states.last), ['b']);

        async.elapse(const Duration(minutes: 1));
        expect(table.reads, hasLength(1));
      });
    });

    test('that change nothing shown give no state', () {
      final row = table.write('a', 1);
      listening(live(), (async, states) {
        send('update', {...row});
        send('update', {...row, r'$updatedAt': '2026-05-01T00:00:00.000Z'});
        async.elapse(const Duration(seconds: 5));
        expect(states, hasLength(2));
      });
    });

    test('during a read are applied over what it gives', () {
      table
        ..write('a', 1)
        ..delay = const Duration(seconds: 1);
      listening(live(), (async, states) {
        // The read has taken its rows, and the answer is on its way.
        send('create', table.write('b', 2));
        send('update', table.write('a', 7));
        async.elapse(const Duration(seconds: 1));

        expect(states.last.rows, [(id: 'a', views: 7), (id: 'b', views: 2)]);
        async.elapse(const Duration(seconds: 5));
        expect(table.reads, hasLength(1));
      });
    });

    test('the client cannot apply make one read for a burst, and a read '
        'every two seconds while they go on', () {
      table.write('a', 1);
      listening(live(where: [_title.startsWith('a')]), (async, states) {
        async.elapse(const Duration(seconds: 2));
        for (var i = 0; i < 5; i++) {
          send('update', table.write('a', i));
          async.elapse(const Duration(milliseconds: 100));
        }
        expect(table.reads, hasLength(1));
        async.elapse(const Duration(milliseconds: 200));
        expect(table.reads, hasLength(2));
        expect(states.last.rows.single.views, 4);

        for (var i = 0; i < 100; i++) {
          send('update', table.write('a', i));
          async.elapse(const Duration(milliseconds: 100));
        }
        expect(table.reads.length, inInclusiveRange(6, 7));
      });
    });

    test('that do not decode leave the row in the failures, and the observer '
        'hears of it once', () {
      final observer = _MockObserver();
      table.write('a', 1);
      listening(live().observed(Some(observer), _call), (async, states) {
        send('update', table.write('a', 'many'));
        async.flushMicrotasks();
        send('update', table.write('a', 'more'));
        async.flushMicrotasks();

        expect(states.last.rows, isEmpty);
        expect(states.last.failures.single.itemId, 'a');
        verify(
          () => observer.onStreamFailure(
            _call,
            any(that: isA<WatchMalformed>()),
          ),
        ).called(1);
      });
      verify(() => observer.onListen(_call)).called(1);
      verify(() => observer.onClose(_call, any())).called(1);
    });

    test('of an unknown kind make the list read again', () {
      listening(live(), (async, states) {
        send('melted', table.write('a', 1));
        async.elapse(const Duration(seconds: 1));
        expect(ids(states.last), ['a']);
      });
    });
  });

  group('the list', () {
    test('shows more, once for calls made together', () {
      for (var i = 0; i < 9; i++) {
        table.write('$i', i);
      }
      final list = live();
      listening(list, (async, states) {
        unawaited(list.showMore());
        unawaited(list.showMore());
        async.elapse(const Duration(seconds: 1));
        expect(ids(states.last), ['0', '1', '2', '3']);
        expect(states.last.hasMore, isTrue);

        unawaited(list.showMore(10));
        async.elapse(const Duration(seconds: 1));
        expect(states.last.rows, hasLength(9));
        expect(states.last.hasMore, isFalse);
        expect(table.reads, hasLength(3));
      });
    });

    test('asked for more again after a failure, asks for the same rows', () {
      for (var i = 0; i < 9; i++) {
        table.write('$i', i);
      }
      final list = live();
      listening(list, (async, states) {
        for (var i = 0; i < 2; i++) {
          table.failures.add(const _Failure(FailureKind.forbidden));
          unawaited(list.showMore());
          async.elapse(const Duration(seconds: 1));
          expect(ids(states.last), ['0', '1']);
        }

        unawaited(list.showMore());
        async.elapse(const Duration(seconds: 1));
        expect(ids(states.last), ['0', '1', '2', '3']);

        unawaited(list.showMore());
        async.elapse(const Duration(seconds: 1));
        expect(states.last.rows, hasLength(6));
      });
    });

    test('gives its states as one object, also to an observer', () {
      final list = live();
      final observed = list.observed(Some(_MockObserver()), _call);

      expect(identical(list.states, list.states), isTrue);
      expect(identical(observed.states, observed.states), isTrue);
    });

    test('asked to read during a read, reads once more after it', () {
      table.delay = const Duration(seconds: 1);
      final list = live();
      listening(list, (async, states) {
        var ended = 0;
        for (var i = 0; i < 3; i++) {
          unawaited(list.refresh().whenComplete(() => ended++));
        }
        table.write('a', 1);
        async.elapse(const Duration(seconds: 1));
        expect(ended, 0);
        expect(ids(states.last), isEmpty);
        async.elapse(const Duration(seconds: 1));
        expect(ended, 3);
        expect(ids(states.last), ['a']);
        expect(table.reads, hasLength(2));
      });
    });

    test('reads by itself as often as it is told', () {
      listening(
        live(refreshEvery: const Some(Duration(minutes: 1))),
        (async, states) {
          async.elapse(const Duration(minutes: 3));
          expect(table.reads, hasLength(4));
        },
      );
    });

    test('gives a second listener the state at once, and shares the '
        'subscription', () {
      table.write('a', 1);
      final list = live();
      listening(list, (async, states) {
        final second = <LiveRowsState<_Note>>[];
        final subscription = list.states.listen(second.add);
        async.flushMicrotasks();

        expect(second.map(ids), [
          ['a'],
        ]);
        expect(table.reads, hasLength(1));
        unawaited(subscription.cancel());
        async.flushMicrotasks();
        expect(closed, 0);
      });
    });

    test('left during a read drops the answer, and starts anew for the next '
        'listener', () {
      table
        ..write('a', 1)
        ..delay = const Duration(seconds: 1);
      final list = live();
      listening(list, (async, states) {});
      closed = 0;
      listening(list, (async, states) {
        expect(states, [const LiveRowsState<_Note>.loading()]);
        async.elapse(const Duration(seconds: 1));
        expect(ids(states.last), ['a']);
      });
    });

    test('nobody listens to has nothing to read for', () async {
      final list = live();
      expect(await list.refresh(), const Right<WatchReadFailed, Unit>(unit));
      expect(table.reads, isEmpty);
    });

    test('goes on reading when the subscription is refused', () {
      table.write('a', 1);
      when(
        () => realtime.subscribe(any(), queries: any(named: 'queries')),
      ).thenThrow(AppwriteException('no such channel', 400));
      fakeAsync((async) {
        final list = live();
        final states = <LiveRowsState<_Note>>[];
        final subscription = list.states.listen(states.add);
        async.elapse(const Duration(seconds: 1));
        expect(ids(states.last), ['a']);
        expect(states.last.problem.toNullable(), isA<WatchRejected>());

        table.write('b', 1);
        unawaited(list.refresh());
        async.elapse(const Duration(seconds: 1));
        expect(ids(states.last), ['a', 'b']);
        unawaited(subscription.cancel());
        async.flushMicrotasks();
      });
    });
  });

  test('tells of a lost connection, keeps the rows, and reads what was missed '
      'when it is back', () async {
    // Arrange
    useRealConnections();
    final server = await RealtimeServer.start();
    final connected = Realtime(server.client);
    table.write('a', 1);
    final states = <LiveRowsState<_Note>>[];
    final subscription = live(through: connected).states.listen(states.add);
    await until(() => states.isNotEmpty && states.last.isLoaded);

    // Act
    await server.drop();
    await until(() => states.last.isOffline);
    final offline = states.last;
    table.write('b', 1);
    await until(() => !states.last.isOffline);

    // Assert
    expect(ids(offline), ['a']);
    expect(ids(states.last), ['a', 'b']);
    expect(states.last.problem, const Option<Never>.none());
    await subscription.cancel();
    await connected.disconnect();
    await server.stop();
  });

  test('a list of given states answers as it is told', () async {
    // Arrange
    const state = LiveRowsState<_Note>(rows: [(id: 'a', views: 1)]);
    const failed = Left<WatchReadFailed, Unit>(
      WatchReadFailed(FormatException()),
    );
    final list = LiveRows<_Note>.fromStates(
      Stream.value(state),
      onRefresh: () async => failed,
    );

    // Assert
    expect(await list.states.toList(), [state]);
    expect(await list.refresh(), failed);
    expect(await list.showMore(), const Right<WatchReadFailed, Unit>(unit));
  });
}
