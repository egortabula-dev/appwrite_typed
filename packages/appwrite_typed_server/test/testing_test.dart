// The services in memory do what the server does, as far as they say they
// do. What they answer was compared with Appwrite 2.8.2.
import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_core/internal.dart';
import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:appwrite_typed_server/src/testing/row_operators.dart';
import 'package:appwrite_typed_server/src/testing/row_queries.dart';
import 'package:appwrite_typed_server/testing.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

Matcher _fails(int code, String type) => throwsA(
  isA<AppwriteException>()
      .having((error) => error.code, 'code', code)
      .having((error) => error.type, 'type', type),
);

final _people = [
  {
    r'$id': 'r0',
    'n': 'Anna',
    'a': ['x', 'Y'],
    'i': 1,
  },
  {r'$id': 'r1', 'n': 'anna', 'a': <String>[], 'i': 2},
  {r'$id': 'r2', 'n': null, 'a': null, 'i': null},
  {
    r'$id': 'r3',
    'n': 'bob',
    'a': ['y'],
    'i': 0,
  },
];

void main() {
  late FakeTablesDB tables;
  var clock = DateTime.utc(2027);

  setUp(() {
    clock = DateTime.utc(2027);
    tables = FakeTablesDB(now: () => clock)..seed('people', _people);
  });

  Future<List<String>> list(List<String> queries) async => [
    for (final row in (await tables.listRows(
      databaseId: 'test',
      tableId: 'people',
      queries: queries,
    )).rows)
      row.$id,
  ];

  Future<models.Row> update(
    String id,
    Map<String, Object?> data, {
    String? transactionId,
  }) => tables.updateRow(
    databaseId: 'test',
    tableId: 'people',
    rowId: id,
    data: data,
    transactionId: transactionId,
  );

  Future<models.Row> create(
    String id,
    Map<String, Object?> data, {
    String? transactionId,
  }) => tables.createRow(
    databaseId: 'test',
    tableId: 'people',
    rowId: id,
    data: data,
    transactionId: transactionId,
  );

  group('a list answers as the server did', () {
    for (final (query, expected) in [
      (Query.equal('n', 'anna'), ['r1']),
      (Query.contains('n', 'AN'), ['r0', 'r1']),
      (Query.startsWith('n', 'an'), ['r0', 'r1']),
      (Query.endsWith('n', 'A'), ['r0', 'r1']),
      (Query.notEqual('n', 'anna'), ['r0', 'r3']),
      (Query.notContains('n', 'nn'), ['r3']),
      (Query.notStartsWith('n', 'an'), ['r3']),
      (Query.notBetween('i', 0, 1), ['r1']),
      (Query.contains('a', 'y'), ['r3']),
      (Query.containsAny('a', ['x', 'y']), ['r0', 'r3']),
      (Query.containsAll('a', ['x', 'Y']), ['r0']),
      (Query.notContains('a', 'x'), ['r1', 'r3']),
      (Query.isNull('n'), ['r2']),
      (Query.orderAsc('n'), ['r1', 'r0', 'r3', 'r2']),
      (Query.orderDesc('n'), ['r2', 'r3', 'r0', 'r1']),
      (Query.orderAsc('i'), ['r3', 'r0', 'r1', 'r2']),
      (Query.cursorAfter('r1'), ['r2', 'r3']),
      (Query.cursorBefore('r2'), ['r0', 'r1']),
      (Query.offset(2), ['r2', 'r3']),
      (Query.limit(1), ['r0']),
      (
        Query.or([Query.equal('i', 0), Query.greaterThanEqual('i', 2)]),
        ['r1', 'r3'],
      ),
    ]) {
      test(query, () async => expect(await list([query]), expected));
    }

    test('a page before a cursor, sorted', () async {
      expect(
        await list([
          Query.orderAsc('i'),
          Query.cursorBefore('r1'),
          Query.limit(1),
        ]),
        ['r0'],
      );
    });

    test('what it refuses', () async {
      await expectLater(
        list([Query.equal('a', 'x')]),
        _fails(400, 'general_query_invalid'),
      );
      await expectLater(
        list([Query.limit(0)]),
        _fails(400, 'general_query_invalid'),
      );
      await expectLater(
        list([Query.cursorAfter('zz')]),
        _fails(400, 'general_cursor_not_found'),
      );
    });

    test('25 rows and the whole count, unless it is not asked for', () async {
      tables.seed('many', [for (var i = 0; i < 30; i++) <String, Object?>{}]);

      final page = await tables.listRows(databaseId: 'test', tableId: 'many');
      final uncounted = await tables.listRows(
        databaseId: 'test',
        tableId: 'many',
        total: false,
      );

      expect(page.rows, hasLength(25));
      expect(page.total, 30);
      expect(uncounted.total, 0);
    });

    test('dates are compared as moments, whatever their text', () async {
      tables.seed('days', [
        {r'$id': 'd1', 'at': '2026-12-08T10:00:00.000+00:00'},
      ]);

      final page = await tables.listRows(
        databaseId: 'test',
        tableId: 'days',
        queries: [Query.equal('at', '2026-12-08T12:00:00.000+02:00')],
      );

      expect(page.total, 1);
    });

    test('select leaves the chosen columns and the fields of the system', () {
      final row = RowQueries([
        Query.select(['n', 'user.name']),
      ]).chosen({r'$id': 'r', 'n': 1, 'i': 2, 'user': <String, Object?>{}});

      expect(row, {r'$id': 'r', 'n': 1, 'user': <String, Object?>{}});
    });
  });

  test('each query of the core is answered or refused on purpose', () {
    const refused = {
      'regex', 'search', 'notSearch', 'vectorDot', 'vectorCosine', //
      'vectorEuclidean', 'relationship', 'on', 'orderRandom', 'intersects',
      'notIntersects', 'crosses', 'notCrosses', 'overlaps', 'notOverlaps',
      'touches', 'notTouches', 'covers', 'notCovers', 'spatialEquals',
      'notSpatialEquals',
    };
    final source = File(
      '../appwrite_typed_core/lib/src/wire.dart',
    ).readAsStringSync();
    Set<String> methods(String call) => {
      for (final match in RegExp("$call\\(\\s*'(\\w+)'").allMatches(source))
        match[1]!,
    };

    expect(methods('_wire'), {
      ...RowQueries.filters,
      ...RowQueries.others,
      ...refused,
    });
    expect({...methods('_op'), ...methods('_bounded')}, operatorMethods);
  });

  test('a refused query fails the test instead of matching', () async {
    await expectLater(
      list([WireQuery.search('n', 'anna')]),
      throwsUnsupportedError,
    );
    await expectLater(
      list([Query.equal('user.name', 'Ann')]),
      throwsUnsupportedError,
    );
  });

  group('a write', () {
    test('creates, changes and deletes a row', () async {
      final created = await create('r9', {'n': 'New'});
      clock = clock.add(const Duration(hours: 1));
      final updated = await update('r9', {'i': 5});
      await tables.deleteRow(
        databaseId: 'test',
        tableId: 'people',
        rowId: 'r9',
      );

      expect(created.$createdAt, '2027-01-01T00:00:00.000+00:00');
      expect(updated.data, containsPair('n', 'New'));
      expect(updated.$updatedAt, '2027-01-01T01:00:00.000+00:00');
      expect(tables.row('people', 'r9'), isNull);
    });

    test('fails on a missing row and on a taken id', () async {
      await expectLater(update('zz', {'n': 'x'}), _fails(404, 'row_not_found'));
      await expectLater(
        create('r0', {'n': 'x'}),
        _fails(409, 'row_already_exists'),
      );
    });

    test('a counter stops at its limit and starts from zero', () async {
      Future<models.Row> add(String id, double by, [double? max]) =>
          tables.incrementRowColumn(
            databaseId: 'test',
            tableId: 'people',
            rowId: id,
            column: 'i',
            value: by,
            max: max,
          );

      expect((await add('r2', 2)).data['i'], same(2));
      await expectLater(add('r0', 5, 3), _fails(400, 'column_limit_exceeded'));
      expect(tables.row('people', 'r0')!['i'], 1);
    });

    test('many rows are written all or none', () async {
      await expectLater(
        tables.createRows(
          databaseId: 'test',
          tableId: 'people',
          rows: [
            {r'$id': 'b1', 'n': 'q'},
            {r'$id': 'r0', 'n': 'q'},
          ],
        ),
        _fails(409, 'row_already_exists'),
      );
      expect(tables.row('people', 'b1'), isNull);

      final changed = await tables.updateRows(
        databaseId: 'test',
        tableId: 'people',
        data: {'i': 7},
        queries: [Query.startsWith('n', 'an')],
      );
      expect(changed.total, 2);
      final deleted = await tables.deleteRows(
        databaseId: 'test',
        tableId: 'people',
        queries: [Query.equal('i', 7)],
      );
      expect(deleted.total, 2);
      expect(tables.rows('people').map((row) => row[r'$id']), ['r2', 'r3']);
    });

    test('operators are counted from the row', () async {
      tables.seed('people', [
        {
          r'$id': 'o',
          'whole': 100,
          'tags': ['b', 'a', 'b'],
          'text': 'ab',
          'flag': null,
          'day': '2026-01-31T00:00:00.000+00:00',
        },
      ]);

      final row = await update('o', {
        'whole': Operator.divide(3),
        'tags': Operator.arrayUnique(),
        'text': Operator.stringConcat('c'),
        'flag': Operator.toggle(),
        'day': Operator.dateAddDays(1),
        'seen': Operator.dateSetNow(),
        'empty': Operator.decrement(2, 0),
      });

      expect(row.data, {
        ...row.data,
        'whole': 33,
        'tags': ['a', 'b'],
        'text': 'abc',
        'flag': true,
        'day': '2026-02-01T00:00:00.000+00:00',
        'seen': '2027-01-01T00:00:00.000+00:00',
        // Past its bound an operator is skipped.
        'empty': 0,
      });
    });
  });

  group('a transaction', () {
    late TransactionsClient client;
    setUp(() => client = TransactionsClient(tablesDB: tables));

    RowOperation creation(String id) => RowOperation.create(
      databaseId: 'test',
      tableId: 'people',
      rowId: id,
      data: {'n': 'tx'},
      permissions: const [],
    );

    RowOperation count(String id, {Option<num> max = const None()}) =>
        RowOperation.increment(
          databaseId: 'test',
          tableId: 'people',
          rowId: id,
          column: 'i',
          by: 5,
          max: max,
        );

    test('applies every write', () async {
      final result = await client.commit([creation('t1'), count('t1')]).run();

      expect(result.isRight(), isTrue, reason: '$result');
      expect(tables.row('people', 't1')!['i'], 5);
    });

    test('applies none when one is refused', () async {
      final limit = await client.commit([
        creation('t1'),
        count('r0', max: const Some(3)),
      ]).run();
      final taken = await client.commit([count('r0'), creation('r3')]).run();
      final missing = await client.commit([creation('t1'), count('zz')]).run();

      expect(limit.getLeft().toNullable(), isA<TransactionRejected>());
      expect(taken.getLeft().toNullable(), isA<TransactionConflict>());
      expect(missing.getLeft().toNullable(), isA<TransactionRejected>());
      expect(tables.row('people', 't1'), isNull);
      expect(tables.row('people', 'r0')!['i'], 1);
    });

    test('a staged row is not seen before the commit, and a change from '
        'outside conflicts', () async {
      final result = await client
          .run<TransactionException, Unit>(
            onException: (exception) => exception,
            body: (tx) => TaskEither(() async {
              final staged = await create('t1', {
                'n': 'x',
              }, transactionId: tx.value);
              expect(staged.$createdAt, isEmpty);
              expect(tables.row('people', 't1'), isNull);
              await update('r0', {'n': 'mine'}, transactionId: tx.value);
              await update('r0', {'n': 'theirs'});
              return const Right(unit);
            }),
          )
          .run();

      expect(result.getLeft().toNullable(), isA<TransactionConflict>());
      expect(tables.row('people', 'r0')!['n'], 'theirs');
      expect(tables.row('people', 't1'), isNull);
    });

    test('expires', () async {
      final transaction = await tables.createTransaction(ttl: 60);
      clock = clock.add(const Duration(minutes: 2));

      await expectLater(
        tables.updateTransaction(transactionId: transaction.$id, commit: true),
        _fails(410, 'transaction_expired'),
      );
    });
  });

  group('a fake', () {
    test('keeps its calls and fails when it is told to', () async {
      tables
        ..failWith(noConnectionError(), method: 'getRow')
        ..failWith(appwriteError(503, 'general_server_error'), times: 2);
      Future<models.Row> get() =>
          tables.getRow(databaseId: 'test', tableId: 'people', rowId: 'r0');

      await expectLater(
        get(),
        throwsA(predicate((error) => isNoConnection(error!))),
      );
      await expectLater(get(), _fails(503, 'general_server_error'));
      await expectLater(list([]), _fails(503, 'general_server_error'));
      expect((await get()).$id, 'r0');
      expect(tables.calls.map((call) => call.method), [
        'getRow',
        'getRow',
        'listRows',
        'getRow',
      ]);
      expect(tables.calls.first.arguments, {
        'databaseId': 'test',
        'tableId': 'people',
        'rowId': 'r0',
      });
    });

    test('says what it does not imitate until the test answers it', () async {
      Future<models.RowList> query() =>
          tables.createQuery(databaseId: 'test', tableId: 'people');

      expect(query, throwsUnsupportedError);
      tables.stub(
        'createQuery',
        (call) async => models.RowList(total: 7, rows: []),
      );
      expect((await query()).total, 7);
      expect(tables.calls.last.arguments['tableId'], 'people');
    });
  });

  test('the storage keeps files', () async {
    final storage = FakeStorage(now: () => clock)
      ..seed('docs', 'f1', utf8.encode('one'), name: 'one.txt');
    final file = InputFile.fromBytes(
      bytes: utf8.encode('second'),
      filename: 'two.txt',
      contentType: 'text/plain',
    );

    final made = await storage.createFile(
      bucketId: 'docs',
      fileId: 'f2',
      file: file,
    );

    expect(made.sizeOriginal, 6);
    expect(made.mimeType, 'text/plain');
    final inFolder = await storage.createFile(
      bucketId: 'other',
      fileId: 'f1',
      file: file,
      folder: 'covers',
    );
    expect(inFolder.folder, 'covers/');
    await expectLater(
      storage.createFile(bucketId: 'docs', fileId: 'f2', file: file),
      _fails(409, 'storage_file_already_exists'),
    );
    final found = await storage.listFiles(
      bucketId: 'docs',
      search: 'TWO',
      queries: [Query.greaterThan('sizeOriginal', 3)],
    );
    expect(found.files.single.$id, 'f2');
    final renamed = await storage.updateFile(
      bucketId: 'docs',
      fileId: 'f1',
      name: 'first.txt',
    );
    expect(renamed.name, 'first.txt');
    expect(
      utf8.decode(
        await storage.getFileDownload(bucketId: 'docs', fileId: 'f1'),
      ),
      'one',
    );
    await storage.deleteFile(bucketId: 'docs', fileId: 'f1');
    await expectLater(
      storage.getFile(bucketId: 'docs', fileId: 'f1'),
      _fails(404, 'storage_file_not_found'),
    );
    expect(storage.files('docs').map((file) => file.$id), ['f2']);
    expect(
      () => storage.getFilePreview(bucketId: 'docs', fileId: 'f2'),
      throwsUnsupportedError,
    );
  });
}
