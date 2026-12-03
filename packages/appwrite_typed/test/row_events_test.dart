import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockRealtime extends Mock implements Realtime {}

extension type const _NoteId(String value) implements Object {}

typedef _Note = ({String id, String title});

_Note _noteFromMap(Map<String, dynamic> map) =>
    (id: map[r'$id'] as String, title: map['title'] as String);

RealtimeMessage _message(String kind, Map<String, dynamic> payload) =>
    RealtimeMessage(
      events: [
        'tablesdb.main.tables.notes.rows.n1.$kind',
        'tablesdb.*.tables.*.rows.*.$kind',
        'tablesdb.main.tables.notes.rows.n1',
      ],
      payload: payload,
      channels: ['tablesdb.main.tables.notes.rows'],
      timestamp: '2026-01-01T00:00:00.000Z',
    );

void main() {
  late _MockRealtime realtime;
  late StreamController<RealtimeMessage> source;
  late int closed;

  Stream<RowEventResult<_NoteId, _Note>> watch() => watchRows(
    realtime: realtime,
    channels: ['tablesdb.main.tables.notes.rows'],
    toId: _NoteId.new,
    fromMap: _noteFromMap,
    queries: ['q'],
  );

  setUp(() {
    realtime = _MockRealtime();
    source = StreamController<RealtimeMessage>.broadcast();
    closed = 0;
    when(
      () => realtime.subscribe(any(), queries: any(named: 'queries')),
    ).thenAnswer(
      (invocation) => RealtimeSubscription(
        close: () async => closed++,
        unsubscribe: () async {},
        update: ({channels, queries}) async {},
        channels: ['tablesdb.main.tables.notes.rows'],
        queries: const [],
        controller: source,
      ),
    );
  });

  Future<List<RowEventResult<_NoteId, _Note>>> collect(
    void Function() emit,
  ) async {
    final got = <RowEventResult<_NoteId, _Note>>[];
    final listening = watch().listen(got.add);
    await pumpEventQueue();
    emit();
    await pumpEventQueue();
    await listening.cancel();
    return got;
  }

  group('EventFilter', () {
    const views = NumColumn<_Note, int>('views');
    const title = StringColumn<_Note>('title');

    test('is what comparisons and null checks produce', () {
      // Act
      final filters = <Filter<_Note>>[
        views.equal(1),
        views.notEqual(1),
        views.isIn([1, 2]),
        views.greaterThan(1),
        views.greaterThanEqual(1),
        views.lessThan(1),
        views.lessThanEqual(1),
        title.isNull(),
        title.isNotNull(),
      ];

      // Assert
      expect(filters, everyElement(isA<EventFilter<_Note>>()));
    });

    test('is not what text filters and between produce', () {
      // Act
      final filters = <Filter<_Note>>[
        title.startsWith('a'),
        title.contains('a'),
        title.search('a'),
        views.between(1, 2),
      ];

      // Assert
      expect(filters, everyElement(isNot(isA<EventFilter<_Note>>())));
    });

    test('is a ColumnFilter, and a filter by a related row is not', () {
      // Arrange
      const author = RelationColumn<_Note, _Note>('author');

      // Act
      final Filter<_Note> own = views.equal(1);
      final Filter<_Note> text = title.startsWith('a');
      final related = author.where(views.equal(1));
      final Filter<_Note> group = Filter.or([views.equal(1), title.isNull()]);

      // Assert
      expect(own, isA<ColumnFilter<_Note>>());
      expect(text, isA<ColumnFilter<_Note>>());
      expect(group, isA<ColumnFilter<_Note>>());
      expect(related, isNot(isA<ColumnFilter<_Note>>()));
      expect(author.isNull(), isA<ColumnFilter<_Note>>());
    });

    test('combines with or and and into the same queries as Filter', () {
      // Arrange
      final parts = [views.greaterThan(1), title.isNull()];

      // Act
      final or = EventFilter.or(parts).toQuery().toNullable();
      final and = EventFilter.and(parts).toQuery().toNullable();

      // Assert
      expect(or, Filter.or(parts).toQuery().toNullable());
      expect(and, Filter.and(parts).toQuery().toNullable());
    });
  });

  group('watchRows', () {
    test('does not subscribe until the stream is listened to', () {
      // Act
      watch();

      // Assert
      verifyNever(
        () => realtime.subscribe(any(), queries: any(named: 'queries')),
      );
    });

    test('passes the channels and the queries to the SDK', () async {
      // Act
      await collect(() {});

      // Assert
      verify(
        () => realtime.subscribe(
          ['tablesdb.main.tables.notes.rows'],
          queries: ['q'],
        ),
      ).called(1);
    });

    test('turns a creation and a change into the decoded row', () async {
      // Act
      final got = await collect(() {
        source
          ..add(_message('create', {r'$id': 'n1', 'title': 'A'}))
          ..add(_message('update', {r'$id': 'n1', 'title': 'B'}));
      });

      // Assert
      expect(got, hasLength(2));
      expect(
        got[0].toNullable(),
        isA<RowCreated<_NoteId, _Note>>().having(
          (e) => e.row,
          'row',
          (id: 'n1', title: 'A'),
        ),
      );
      expect(
        got[1].toNullable(),
        isA<RowUpdated<_NoteId, _Note>>().having(
          (e) => e.row.title,
          'title',
          'B',
        ),
      );
    });

    test('turns an upsert into the decoded row', () async {
      // Act
      final got = await collect(
        () => source.add(_message('upsert', {r'$id': 'n1', 'title': 'U'})),
      );

      // Assert
      expect(
        got.single.toNullable(),
        isA<RowUpserted<_NoteId, _Note>>().having(
          (e) => e.row.title,
          'title',
          'U',
        ),
      );
    });

    test('turns a deletion into the id, without decoding the row', () async {
      // Act
      final got = await collect(
        () => source.add(_message('delete', {r'$id': 'n1'})),
      );

      // Assert
      expect(
        got.single.toNullable(),
        isA<RowDeleted<_NoteId, _Note>>().having(
          (e) => e.id,
          'id',
          const _NoteId('n1'),
        ),
      );
    });

    group('with rows the client does not show', () {
      Future<List<String>> events(List<RealtimeMessage> messages) async {
        final got = <String>[];
        final listening = watchRows<_NoteId, _Note>(
          realtime: realtime,
          channels: ['tablesdb.main.tables.notes.rows'],
          toId: _NoteId.new,
          fromMap: _noteFromMap,
          matches: (row) => row['status'] == 'published',
        ).listen((event) => got.add('${event.getOrElse((e) => throw e)}'));
        await pumpEventQueue();
        messages.forEach(source.add);
        await pumpEventQueue();
        await listening.cancel();
        return got;
      }

      // A row that is not shown is never decoded: this one would not be.
      const hidden = {r'$id': 'n1', 'title': 42, 'status': 'draft'};
      const shown = {r'$id': 'n1', 'title': 'A', 'status': 'published'};

      test('gives nothing for the creation of one', () async {
        expect(await events([_message('create', hidden)]), isEmpty);
      });

      test('gives a deletion when one is changed or upserted', () async {
        expect(
          await events([
            _message('update', hidden),
            _message('upsert', hidden),
            _message('delete', hidden),
          ]),
          ['RowDeleted(n1)', 'RowDeleted(n1)', 'RowDeleted(n1)'],
        );
      });

      test('gives the events of the others as they are', () async {
        expect(
          await events([
            for (final kind in ['create', 'update', 'upsert', 'delete'])
              _message(kind, shown),
          ]),
          [
            'RowCreated((id: n1, title: A))',
            'RowUpdated((id: n1, title: A))',
            'RowUpserted((id: n1, title: A))',
            'RowDeleted(n1)',
          ],
        );
      });
    });

    test('reports a row that does not decode and keeps going', () async {
      // Act
      final got = await collect(() {
        source
          ..add(_message('create', {r'$id': 'n1', 'title': 42}))
          ..add(_message('create', {r'$id': 'n2', 'title': 'B'}));
      });

      // Assert
      expect(
        got[0].swap().toNullable(),
        isA<WatchMalformed>().having(
          (e) => e.failure.itemId,
          'itemId',
          'n1',
        ),
      );
      expect(got[1].isRight(), isTrue);
    });

    test('reports an event of a kind it does not know', () async {
      // Act
      final got = await collect(
        () => source.add(_message('archive', {r'$id': 'n1'})),
      );

      // Assert
      expect(got.single.swap().toNullable(), isA<WatchUnknownEvent>());
    });

    test('turns an error of the connection into a value', () async {
      // Act
      final got = await collect(() {
        source
          ..addError(AppwriteException('Policy violation', 1008))
          ..addError(StateError('socket'));
      });

      // Assert
      expect(
        got[0].swap().toNullable(),
        isA<WatchRejected>().having(
          (e) => e.message,
          'message',
          const Option.of('Policy violation'),
        ),
      );
      expect(got[1].swap().toNullable(), isA<WatchUnexpected>());
    });

    test('reports a subscription that could not start and ends', () async {
      // Arrange
      when(
        () => realtime.subscribe(any(), queries: any(named: 'queries')),
      ).thenThrow(AppwriteException('Please set endPointRealtime'));

      // Act
      final got = await watch().toList();

      // Assert
      expect(got.single.swap().toNullable(), isA<WatchRejected>());
    });

    test('closes the subscription when the listener cancels', () async {
      // Act
      await collect(() {});

      // Assert
      expect(closed, 1);
    });
  });
}
