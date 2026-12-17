// Reads the tables of the test database, and reads and deletes rows by a
// query through DatabaseSchemaClient, as a function that cleans up a tenant
// would.
//
// Skipped unless APPWRITE_API_KEY is set. The test makes a table of its own,
// `frl775_<random>` with five rows, and two more linked by a relationship,
// one partner with three leads, and deletes all three tables at the end.
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';
import 'dart:math';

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

const _database = 'production';
final String _table = 'frl775_${Random().nextInt(1 << 32).toRadixString(36)}';

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

void main() {
  late TablesDB tables;
  late DatabaseSchemaClient schema;
  var tableMade = false;
  var partnersMade = false;
  var leadsMade = false;
  final partners = '${_table}_p';
  final leads = '${_table}_l';

  setUpAll(() async {
    if (_key == null) return;
    tables = TablesDB(
      AppwriteServer.connect(
        endpoint: _endpoint,
        project: _project,
        apiKey: _key!,
      ).client,
    );
    schema = DatabaseSchemaClient(tablesDB: tables, databaseId: _database);
    await tables.createTable(
      databaseId: _database,
      tableId: _table,
      name: 'FRL-775 live test',
    );
    tableMade = true;
    await tables.createVarcharColumn(
      databaseId: _database,
      tableId: _table,
      key: 'tenantId',
      size: 36,
      xrequired: true,
    );
    await tables.createEmailColumn(
      databaseId: _database,
      tableId: _table,
      key: 'emails',
      xrequired: false,
      array: true,
    );
    await tables.createTable(
      databaseId: _database,
      tableId: partners,
      name: 'FRL-784 live test',
    );
    partnersMade = true;
    await tables.createTable(
      databaseId: _database,
      tableId: leads,
      name: 'FRL-784 live test',
    );
    leadsMade = true;
    await tables.createRelationshipColumn(
      databaseId: _database,
      tableId: leads,
      relatedTableId: partners,
      type: RelationshipType.manyToOne,
      key: 'partner',
      twoWay: true,
      twoWayKey: 'leads',
      onDelete: RelationMutate.setNull,
    );
    await _waitForColumns(tables, _table, count: 2);
    await _waitForColumns(tables, leads, count: 1);
    await tables.createRow(
      databaseId: _database,
      tableId: partners,
      rowId: 'p1',
      data: const {'leads': <String>[]},
    );
    for (final lead in ['l1', 'l2', 'l3']) {
      await tables.createRow(
        databaseId: _database,
        tableId: leads,
        rowId: lead,
        data: const {'partner': 'p1'},
      );
    }
    for (final tenant in ['a', 'a', 'a', 'b', 'b']) {
      await tables.createRow(
        databaseId: _database,
        tableId: _table,
        rowId: ID.unique(),
        data: {'tenantId': tenant},
      );
    }
  });

  tearDownAll(() async {
    if (tableMade) {
      await tables.deleteTable(databaseId: _database, tableId: _table);
    }
    if (leadsMade) {
      await tables.deleteTable(databaseId: _database, tableId: leads);
    }
    if (partnersMade) {
      await tables.deleteTable(databaseId: _database, tableId: partners);
    }
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    test('lists the table with its columns', () async {
      final all = await _value(schema.listTables());
      final table = all.firstWhere((table) => table.id == _table);

      expect(table.name, 'FRL-775 live test');
      final tenant = table.column('tenantId').toNullable()!;
      expect(tenant.type, 'varchar');
      expect(tenant.required, isTrue);
      expect(tenant.array, isFalse);
      expect(tenant.status, 'available');
      final emails = table.column('emails').toNullable()!;
      expect(emails.format, const Some('email'));
      expect(emails.array, isTrue);
      expect(tenant.relationship, const None());
      final link = all
          .firstWhere((table) => table.id == leads)
          .column('partner')
          .toNullable()!
          .relationship
          .toNullable()!;
      expect(link.relatedTable, partners);
      expect(link.relationType, 'manyToOne');
      expect(link.twoWay, isTrue);
      expect(link.twoWayKey, 'leads');
      expect(link.onDelete, 'setNull');
      expect(link.side, 'parent');
      final back = all
          .firstWhere((table) => table.id == partners)
          .column('leads')
          .toNullable()!
          .relationship
          .toNullable()!;
      expect(back.relatedTable, leads);
      expect(back.side, 'child');
    });

    test('deletes the rows of one tenant and keeps the rest', () async {
      final deleted = await _value(
        schema.deleteRowsWhere(
          tableId: _table,
          queries: [Query.equal('tenantId', 'a')],
        ),
      );
      final left = await tables.listRows(
        databaseId: _database,
        tableId: _table,
      );

      expect(deleted, 3);
      expect(left.total, 2);
    });

    test('reads the rows of a tenant with the columns it selects', () async {
      final rows = await _value(
        schema.listRowsWhere(
          tableId: _table,
          queries: [
            Query.equal('tenantId', 'b'),
            Query.select([r'$id', 'tenantId']),
          ],
        ),
      );

      expect(rows, hasLength(2));
      expect(rows.map((row) => row['tenantId']), ['b', 'b']);
      expect(rows.every((row) => row[r'$id'] is String), isTrue);
    });

    test('deletes the rows of a table with a relationship column one by one, '
        'which the server refuses to delete at once', () async {
      // Appwrite 2.8.0 still refuses a bulk delete on both sides of a
      // relationship: 400 general_bad_request.
      final deleted = await _value(
        schema.deleteRowsWhere(tableId: leads, queries: [Query.limit(2)]),
      );
      final rest = await _value(
        schema.deleteRowsWhere(tableId: leads, queries: const []),
      );
      final partnersDeleted = await _value(
        schema.deleteRowsWhere(tableId: partners, queries: const []),
      );
      final left = await tables.listRows(databaseId: _database, tableId: leads);

      expect(deleted, 2);
      expect(rest, 1);
      expect(partnersDeleted, 1);
      expect(left.total, 0);
    });

    test('a table that is not there is not found', () async {
      final result = await schema
          .deleteRowsWhere(tableId: '${_table}_missing', queries: const [])
          .run();

      expect(result.getLeft().toNullable(), isA<DeleteRowsWhereNotFound>());
    });
  });
}

/// Waits until the columns of the test table can be written.
Future<void> _waitForColumns(
  TablesDB tables,
  String table, {
  required int count,
}) async {
  for (var i = 0; i < 60; i++) {
    final list = await tables.listColumns(
      databaseId: _database,
      tableId: table,
    );
    final statuses = [
      for (final column in list.columns)
        (column as Map<String, dynamic>)['status'],
    ];
    if (statuses.length == count &&
        statuses.every((status) => status == 'available')) {
      return;
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  throw StateError('The columns of $table did not become available.');
}
