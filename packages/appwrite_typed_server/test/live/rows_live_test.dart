// Reads and writes rows on the test server through the core over
// dart_appwrite, as a function would.
//
// Skipped unless APPWRITE_API_KEY is set. The test makes a table of its own,
// `frl590_<random>`, and a user with a session for the token of a caller;
// it deletes both at the end.
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';
import 'dart:math';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

const _database = 'production';
final String _suffix = Random().nextInt(1 << 32).toRadixString(36);
final String _table = 'frl590_$_suffix';
final String _userId = 'frl590_$_suffix';

/// A row of the test table.
final class _Note {
  const _Note(this.id, this.title, this.views);

  final String id;
  final String title;
  final int views;

  @override
  bool operator ==(Object other) =>
      other is _Note &&
      other.id == id &&
      other.title == title &&
      other.views == views;

  @override
  int get hashCode => Object.hash(id, title, views);

  @override
  String toString() => '_Note($id, $title, $views)';
}

const _title = StringColumn<_Note>('title');
const _views = NumColumn<_Note, int>('views');
const _viewsOperators = NumOperators<_Note, int>('views');

Either<MappingFailure, _Note> _decode(Map<String, dynamic> map) =>
    switch (map) {
      {
        r'$id': final String id,
        'title': final String title,
        'views': final int views,
      } =>
        Right(_Note(id, title, views)),
      _ => Left(
        MappingFailure(
          itemId: '${map[r'$id']}',
          error: FormatException('Not a note', map),
          stackTrace: StackTrace.current,
        ),
      ),
    };

void main() {
  late AppwriteServer server;
  late TablesDB tables;
  var tableMade = false;
  var userMade = false;

  setUpAll(() async {
    if (_key == null) return;
    server = _connect({'x-appwrite-key': _key});
    tables = TablesDB(server.client);
    await tables.createTable(
      databaseId: _database,
      tableId: _table,
      name: 'FRL-590 live test',
      rowSecurity: true,
    );
    tableMade = true;
    await tables.createVarcharColumn(
      databaseId: _database,
      tableId: _table,
      key: 'title',
      size: 64,
      xrequired: true,
    );
    await tables.createIntegerColumn(
      databaseId: _database,
      tableId: _table,
      key: 'views',
      xrequired: true,
    );
    await _waitForColumns(tables);
  });

  tearDownAll(() async {
    try {
      if (tableMade) {
        await tables.deleteTable(databaseId: _database, tableId: _table);
      }
    } finally {
      if (userMade) await Users(server.client).delete(userId: _userId);
    }
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    Future<PartialList<_Note>> list({
      List<Filter<_Note>> where = const [],
      List<Sort<_Note>> orderBy = const [],
      Option<int> limit = const None(),
    }) async {
      final page = await tables.listRows(
        databaseId: _database,
        tableId: _table,
        queries: rowQueries<_Note, String>(
          select: const ['*'],
          where: where,
          orderBy: orderBy,
          limit: limit,
        ),
      );
      return page.rows
          .map((row) => _decode(row.toModelMap()))
          .toPartialList(
            total: Option.of(page.total),
            ids: [for (final row in page.rows) row.$id],
            limit: limit.getOrElse(() => 0),
          );
    }

    TaskOption<_Note> get(String id) => TaskOption(
      () async => (await rowOrNone(
        () => tables.getRow(databaseId: _database, tableId: _table, rowId: id),
      )).flatMap((row) => _decode(row.toModelMap()).toOption()),
    );

    test('creates, reads, lists, updates and deletes rows', () async {
      // Arrange
      for (final (id, title, views) in [
        ('a', 'alpha', 3),
        ('b', 'beta', 10),
        ('c', 'gamma', 7),
      ]) {
        await tables.createRow(
          databaseId: _database,
          tableId: _table,
          rowId: id,
          data: {'title': title, 'views': views},
        );
      }

      // Act & Assert: one row
      expect(await get('b').run(), const Some(_Note('b', 'beta', 10)));

      // Act & Assert: a filter, a sort and a page with a cursor
      final first = await list(
        where: [_views.greaterThan(5)],
        orderBy: [_views.desc],
        limit: const Some(1),
      );
      expect(first.items, [const _Note('b', 'beta', 10)]);
      expect(first.total, const Some(2));
      expect(first.nextRowId, const Some('b'));
      expect(
        (await list(
          where: [
            Filter.or([_title.startsWith('al'), _title.equal('gamma')]),
          ],
        )).items.map((note) => note.id).toSet(),
        {'a', 'c'},
      );

      // Act & Assert: an operator of a column
      final views = switch (ColumnOperator.merged<_Note>(const {}, [
        _viewsOperators.increment(by: 5),
      ], replacesData: false)) {
        Right(:final value) => value,
        Left(:final value) => fail('$value'),
      };
      await tables.updateRow(
        databaseId: _database,
        tableId: _table,
        rowId: 'a',
        data: views,
      );
      expect(await get('a').run(), const Some(_Note('a', 'alpha', 8)));

      // Act & Assert: every row of the table
      await tables.createRow(
        databaseId: _database,
        tableId: _table,
        rowId: 'd',
        data: {'title': 'delta', 'views': 1},
      );
      final all = await list(orderBy: [_title.asc]);
      expect(all.items.map((note) => note.title), [
        'alpha',
        'beta',
        'delta',
        'gamma',
      ]);
      expect(all.isComplete, isTrue);

      // Act & Assert: delete
      await tables.deleteRow(
        databaseId: _database,
        tableId: _table,
        rowId: 'c',
      );
      expect(await get('c').run(), const None());
    });

    test('acts as the user who called with the token of the user', () async {
      // Arrange
      final users = Users(server.client);
      await users.create(userId: _userId, name: 'FRL-590 live test');
      userMade = true;
      final session = await users.createSession(userId: _userId);
      final jwt = await users.createJWT(
        userId: _userId,
        sessionId: session.$id,
      );
      final called = _connect({
        'x-appwrite-key': _key,
        'x-appwrite-user-jwt': jwt.jwt,
      });
      final asUser = switch (called.asUser) {
        Some(:final value) => value,
        None() => fail('No user'),
      };
      await tables.createRow(
        databaseId: _database,
        tableId: _table,
        rowId: 'mine',
        data: {'title': 'mine', 'views': 0},
        permissions: [Permission.read(Role.user(_userId))],
      );
      await tables.createRow(
        databaseId: _database,
        tableId: _table,
        rowId: 'theirs',
        data: {'title': 'theirs', 'views': 0},
      );

      // Act
      final account = await Account(asUser).get();
      final seen = await TablesDB(asUser).listRows(
        databaseId: _database,
        tableId: _table,
        queries: [Query.limit(100)],
      );

      // Assert
      expect(account.$id, _userId);
      expect([for (final row in seen.rows) row.$id], ['mine']);
    });
  });
}

/// What an execution of a function with [headers] connects with.
AppwriteServer _connect(Map<String, Object?> headers) =>
    switch (AppwriteServer.fromHeaders(
      headers,
      environment: {
        'APPWRITE_FUNCTION_API_ENDPOINT': _endpoint,
        'APPWRITE_FUNCTION_PROJECT_ID': _project,
      },
    )) {
      Right(:final value) => value,
      Left(:final value) => throw StateError('$value'),
    };

/// Waits until the columns of the test table can be written.
Future<void> _waitForColumns(TablesDB tables) async {
  for (var i = 0; i < 60; i++) {
    final list = await tables.listColumns(
      databaseId: _database,
      tableId: _table,
    );
    final statuses = [
      for (final column in list.columns)
        (column as Map<String, dynamic>)['status'],
    ];
    if (statuses.length == 2 &&
        statuses.every((status) => status == 'available')) {
      return;
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  throw StateError('The columns of $_table did not become available.');
}
