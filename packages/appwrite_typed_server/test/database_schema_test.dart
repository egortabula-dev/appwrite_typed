import 'dart:convert';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

/// A table as the server describes it, with the columns [columns].
models.Table _table(String id, {List<Object?> columns = const []}) =>
    models.Table.fromMap({
      r'$id': id,
      'name': 'Table $id',
      'enabled': true,
      'rowSecurity': id.endsWith('s'),
      'columns': columns,
      'indexes': [
        {
          'key': 'by_tenant',
          'type': 'key',
          'columns': ['tenantId'],
        },
      ],
    });

/// The TablesDB of dart_appwrite with [tableCount] tables and the calls
/// written down.
class _FakeTablesDB implements TablesDB {
  _FakeTablesDB({this.tableCount = 2, this.error, this.malformed = false});

  final int tableCount;

  /// What every call throws, when it is given.
  final Object? error;

  /// Whether the second table has a column without a key.
  final bool malformed;

  final calls = <String>[];

  @override
  Future<models.TableList> listTables({
    required String databaseId,
    List<String>? queries,
    String? search,
    bool? total,
  }) async {
    calls.add('list $databaseId ${queries!.join(' ')} total=$total');
    if (error case final error?) throw error;
    final after = queries
        .map((query) => jsonDecode(query) as Map<String, dynamic>)
        .where((query) => query['method'] == 'cursorAfter')
        .map(
          (query) => int.parse(
            ((query['values'] as List).single as String).substring(1),
          ),
        )
        .firstOrNull;
    final from = after == null ? 0 : after + 1;
    final to = (from + DatabaseSchemaClient.pageSize).clamp(0, tableCount);
    return models.TableList(
      total: 0,
      tables: [
        for (var i = from; i < to; i++)
          _table(
            't$i',
            columns: [
              {
                'key': 'tenantId',
                'type': 'varchar',
                'status': 'available',
                'required': true,
                'array': false,
                'format': '',
              },
              if (malformed && i == 1) {'type': 'integer'},
              {
                'key': 'partner',
                'type': 'relationship',
                'status': 'available',
                'required': false,
                'array': false,
                'relatedTable': 'partners',
                'relationType': 'manyToOne',
                'twoWay': true,
                'twoWayKey': 'leads',
                'onDelete': 'setNull',
                'side': 'parent',
              },
              {
                'key': 'email',
                'type': 'varchar',
                'status': 'available',
                'required': false,
                'array': true,
                'format': 'email',
              },
            ],
          ),
      ],
    );
  }

  @override
  Future<models.RowList> deleteRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
  }) async {
    calls.add('delete $databaseId $tableId ${queries!.join(' ')}');
    if (error case final error?) throw error;
    return models.RowList(total: 3, rows: const []);
  }

  @override
  Future<models.RowList> listRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) async {
    calls.add('rows $databaseId $tableId');
    if (error case final error?) throw error;
    return models.RowList(total: 0, rows: const []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A row of the table [tableId] as the server sends it.
models.Row _row(String tableId, String id, [Map<String, dynamic>? data]) =>
    models.Row(
      $id: id,
      $sequence: '1',
      $tableId: tableId,
      $databaseId: 'main',
      $createdAt: '',
      $updatedAt: '',
      $permissions: const [],
      data: {r'$id': id, ...?data},
    );

/// The TablesDB of dart_appwrite with the table `leads`, which has a
/// relationship column and so refuses a bulk delete as Appwrite 2.8 does,
/// and the table `notes`, which refuses a query. [rows] are the ids of the
/// rows of `leads`; deleting [gone] finds no row.
class _RelatedTablesDB implements TablesDB {
  _RelatedTablesDB(this.rows, {this.gone = const {}});

  final List<String> rows;
  final Set<String> gone;
  final calls = <String>[];

  @override
  Future<models.RowList> deleteRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
  }) async {
    calls.add('bulk $tableId');
    throw AppwriteException(
      tableId == 'leads'
          ? 'Bulk delete is not supported for tablesDB with relationship '
                'attributes'
          : 'Invalid query',
      400,
      tableId == 'leads' ? 'general_bad_request' : 'general_query_invalid',
    );
  }

  @override
  Future<models.Table> getTable({
    required String databaseId,
    required String tableId,
  }) async {
    calls.add('get $tableId');
    return _table(
      tableId,
      columns: [
        if (tableId == 'leads')
          {
            'key': 'partner',
            'type': 'relationship',
            'status': 'available',
            'required': false,
            'array': false,
            'relatedTable': 'partners',
            'relationType': 'manyToOne',
            'twoWay': false,
            'onDelete': 'setNull',
            'side': 'parent',
          },
      ],
    );
  }

  @override
  Future<models.RowList> listRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) async {
    final methods = [
      for (final query in queries!)
        (jsonDecode(query) as Map<String, dynamic>)['method'],
    ];
    calls.add('list $tableId ${methods.join(' ')}');
    final limit = queries
        .map((query) => jsonDecode(query) as Map<String, dynamic>)
        .where((query) => query['method'] == 'limit')
        .map((query) => (query['values'] as List).single as int)
        .first;
    return models.RowList(
      total: 0,
      rows: [for (final id in rows.take(limit)) _row(tableId, id)],
    );
  }

  @override
  Future<dynamic> deleteRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    String? transactionId,
  }) async {
    calls.add('delete $rowId');
    rows.remove(rowId);
    if (gone.contains(rowId)) {
      throw AppwriteException('Row not found', 404, 'row_not_found');
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

DatabaseSchemaClient _client(TablesDB tablesDB) =>
    DatabaseSchemaClient(tablesDB: tablesDB, databaseId: 'main');

void main() {
  group('listTables', () {
    test('reads the tables with their columns and indexes', () async {
      final tablesDB = _FakeTablesDB();
      final tables = (await _client(
        tablesDB,
      ).listTables().run()).getOrElse((error) => fail('$error'));

      expect(tables.map((table) => table.id), ['t0', 't1']);
      expect(tablesDB.calls, ['list main ${Query.limit(100)} total=false']);
      final table = tables.first;
      expect(table.name, 'Table t0');
      expect(table.enabled, isTrue);
      expect(table.indexes.single.columns, ['tenantId']);
      final tenant = table.column('tenantId').toNullable()!;
      expect(tenant.type, 'varchar');
      expect(tenant.required, isTrue);
      expect(tenant.format, const None());
      expect(tenant.status, 'available');
      final email = table.column('email').toNullable()!;
      expect(email.format, const Some('email'));
      expect(email.array, isTrue);
      expect(tenant.relationship, const None());
      final partner = table.column('partner').toNullable()!;
      final link = partner.relationship.toNullable()!;
      expect(link.relatedTable, 'partners');
      expect(link.relationType, 'manyToOne');
      expect(link.twoWay, isTrue);
      expect(link.twoWayKey, 'leads');
      expect(link.onDelete, 'setNull');
      expect(link.side, 'parent');
      expect(table.column('missing'), const None());
    });

    test('follows the pages past the first hundred tables', () async {
      final tablesDB = _FakeTablesDB(tableCount: 230);
      final tables = (await _client(
        tablesDB,
      ).listTables().run()).getOrElse((error) => fail('$error'));

      expect(tables, hasLength(230));
      expect(tables.last.id, 't229');
      expect(tablesDB.calls, [
        'list main ${Query.limit(100)} total=false',
        'list main ${Query.limit(100)} ${Query.cursorAfter('t99')} '
            'total=false',
        'list main ${Query.limit(100)} ${Query.cursorAfter('t199')} '
            'total=false',
      ]);
    });

    test('asks once more when a page is exactly full', () async {
      final tablesDB = _FakeTablesDB(tableCount: 100);
      final tables = (await _client(
        tablesDB,
      ).listTables().run()).getOrElse((error) => fail('$error'));

      expect(tables, hasLength(100));
      expect(tablesDB.calls, hasLength(2));
    });

    test('a column it cannot read fails as Malformed', () async {
      final result = await _client(
        _FakeTablesDB(malformed: true),
      ).listTables().run();

      expect(
        result,
        isA<Left<ListSchemaTablesException, List<SchemaTable>>>().having(
          (left) => left.value,
          'value',
          isA<ListSchemaTablesMalformed>().having(
            (error) => error.failure.itemId,
            'itemId',
            't1',
          ),
        ),
      );
    });

    for (final (error, expected) in <(AppwriteException, Matcher)>[
      (
        AppwriteException('no database', 404, 'database_not_found'),
        isA<ListSchemaTablesNotFound>(),
      ),
      (
        AppwriteException('no scope', 401, 'general_unauthorized_scope'),
        isA<ListSchemaTablesForbidden>(),
      ),
      (
        AppwriteException('slow down', 429, 'general_rate_limit_exceeded'),
        isA<ListSchemaTablesRateLimited>(),
      ),
      (
        AppwriteException('boom', 500, 'general_unknown', '{}'),
        isA<ListSchemaTablesServerError>(),
      ),
    ]) {
      test('${error.type} fails as $expected', () async {
        final result = await _client(
          _FakeTablesDB(error: error),
        ).listTables().run();

        expect(result.getLeft().toNullable(), expected);
      });
    }
  });

  group('deleteRowsWhere', () {
    test('passes the table and queries and returns the total', () async {
      final tablesDB = _FakeTablesDB();
      final result = await _client(tablesDB)
          .deleteRowsWhere(
            tableId: 'orders',
            queries: [Query.equal('tenantId', 'acme')],
          )
          .run();

      expect(result, const Right<DeleteRowsWhereException, int>(3));
      expect(tablesDB.calls, [
        'delete main orders ${Query.equal('tenantId', 'acme')}',
      ]);
    });

    for (final (error, expected) in <(AppwriteException, Matcher)>[
      (
        AppwriteException('no table', 404, 'table_not_found'),
        isA<DeleteRowsWhereNotFound>(),
      ),
      (
        AppwriteException('no database', 404, 'database_not_found'),
        isA<DeleteRowsWhereNotFound>(),
      ),
      (
        AppwriteException('bad query', 400, 'general_query_invalid'),
        isA<DeleteRowsWhereRejected>().having(
          (error) => error.message,
          'message',
          const Some('bad query'),
        ),
      ),
      (
        AppwriteException('no scope', 401, 'general_unauthorized_scope'),
        isA<DeleteRowsWhereForbidden>(),
      ),
      (
        AppwriteException('slow down', 429, 'general_rate_limit_exceeded'),
        isA<DeleteRowsWhereRateLimited>(),
      ),
      (
        AppwriteException('boom', 503, 'general_unknown', '{}'),
        isA<DeleteRowsWhereServerError>(),
      ),
    ]) {
      test('${error.type} fails as $expected', () async {
        final result = await _client(
          _FakeTablesDB(error: error),
        ).deleteRowsWhere(tableId: 'orders', queries: const []).run();

        expect(result.getLeft().toNullable(), expected);
      });
    }

    test('an error it does not know fails as Unexpected', () async {
      final result = await _client(
        _FakeTablesDB(error: StateError('odd')),
      ).deleteRowsWhere(tableId: 'orders', queries: const []).run();

      expect(result.getLeft().toNullable(), isA<DeleteRowsWhereUnexpected>());
    });
  });

  group('deleteRowsWhere on a table with relationships', () {
    test('deletes the rows one by one, page after page, when the server '
        'refuses to delete them at once', () async {
      // Arrange
      final ids = [
        for (var i = 0; i < DatabaseSchemaClient.pageSize + 2; i++) 'r$i',
      ];
      final tablesDB = _RelatedTablesDB([...ids]);

      // Act
      final result = await _client(tablesDB)
          .deleteRowsWhere(
            tableId: 'leads',
            queries: [Query.equal('tenantId', 'acme')],
          )
          .run();

      // Assert
      expect(
        result,
        Right<DeleteRowsWhereException, int>(DatabaseSchemaClient.pageSize + 2),
      );
      expect(tablesDB.rows, isEmpty);
      expect(tablesDB.calls.take(3), [
        'bulk leads',
        'get leads',
        'list leads equal select limit',
      ]);
      expect(
        tablesDB.calls.where((call) => call.startsWith('list')),
        hasLength(2),
      );
    });

    test('with a limit deletes one page, as the server would have', () async {
      // Arrange
      final tablesDB = _RelatedTablesDB(['a', 'b', 'c']);

      // Act
      final result = await _client(
        tablesDB,
      ).deleteRowsWhere(tableId: 'leads', queries: [Query.limit(2)]).run();

      // Assert
      expect(result, const Right<DeleteRowsWhereException, int>(2));
      expect(tablesDB.rows, ['c']);
      expect(tablesDB.calls, [
        'bulk leads',
        'get leads',
        'list leads limit select',
        'delete a',
        'delete b',
      ]);
    });

    test(
      'does not count a row that is gone by the time it is deleted',
      () async {
        // Arrange
        final tablesDB = _RelatedTablesDB(['a', 'b'], gone: {'a'});

        // Act
        final result = await _client(
          tablesDB,
        ).deleteRowsWhere(tableId: 'leads', queries: const []).run();

        // Assert
        expect(result, const Right<DeleteRowsWhereException, int>(1));
      },
    );

    test('a table without relationships keeps the refusal', () async {
      // Arrange
      final tablesDB = _RelatedTablesDB(['a']);

      // Act
      final result = await _client(
        tablesDB,
      ).deleteRowsWhere(tableId: 'notes', queries: const []).run();

      // Assert
      expect(
        result.getLeft().toNullable(),
        isA<DeleteRowsWhereRejected>().having(
          (error) => error.message,
          'message',
          const Some('Invalid query'),
        ),
      );
      expect(tablesDB.calls, ['bulk notes', 'get notes']);
    });
  });

  group('listRowsWhere', () {
    test('reads the rows of the table as maps with their ids', () async {
      // Arrange
      final tablesDB = _RelatedTablesDB(['a', 'b']);

      // Act
      final result = await _client(tablesDB)
          .listRowsWhere(
            tableId: 'leads',
            queries: [
              Query.select([r'$id']),
              Query.limit(1),
            ],
          )
          .run();

      // Assert
      expect(result.getRight().toNullable(), [
        {r'$id': 'a'},
      ]);
      expect(tablesDB.calls, ['list leads select limit']);
    });

    for (final (error, expected) in <(Object, Matcher)>[
      (
        AppwriteException('no table', 404, 'table_not_found'),
        isA<ListRowsWhereNotFound>(),
      ),
      (
        AppwriteException('bad query', 400, 'general_query_invalid'),
        isA<ListRowsWhereRejected>(),
      ),
      (
        AppwriteException('no scope', 401, 'general_unauthorized_scope'),
        isA<ListRowsWhereForbidden>(),
      ),
      (StateError('odd'), isA<ListRowsWhereUnexpected>()),
    ]) {
      test('$error fails as $expected', () async {
        final result = await _client(
          _FakeTablesDB(error: error),
        ).listRowsWhere(tableId: 'orders', queries: const []).run();

        expect(result.getLeft().toNullable(), expected);
      });
    }
  });
}
