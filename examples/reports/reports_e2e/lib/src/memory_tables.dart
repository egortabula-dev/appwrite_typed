import 'dart:convert';

import 'package:dart_appwrite/dart_appwrite.dart' as sdk;
import 'package:dart_appwrite/models.dart' as models;

/// The tables of the function in memory: rows are created, and listed by
/// the filters `equal` the routes send.
final class MemoryTablesDB implements sdk.TablesDB {
  /// The rows of every table, in the order they were created.
  final rows = <Map<String, dynamic>>[];

  @override
  Future<models.Row> createRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<dynamic, dynamic> data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    final row = <String, dynamic>{
      r'$id': 'row${rows.length}',
      r'$sequence': '${rows.length}',
      r'$tableId': tableId,
      r'$databaseId': databaseId,
      r'$createdAt': '2026-12-08T10:00:00.000+00:00',
      r'$updatedAt': '2026-12-08T10:00:00.000+00:00',
      r'$permissions': permissions ?? <String>[],
      ...data.cast<String, dynamic>(),
    };
    rows.add(row);
    return models.Row.fromMap(row);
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
    final equal = [
      for (final query in queries ?? const <String>[])
        jsonDecode(query) as Map<String, dynamic>,
    ].where((query) => query['method'] == 'equal');
    final found = [
      for (final row in rows)
        if (row[r'$tableId'] == tableId &&
            equal.every(
              (query) => (query['values'] as List<dynamic>).contains(
                row[query['attribute']],
              ),
            ))
          row,
    ];
    return models.RowList(
      total: found.length,
      rows: [for (final row in found) models.Row.fromMap(row)],
    );
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
