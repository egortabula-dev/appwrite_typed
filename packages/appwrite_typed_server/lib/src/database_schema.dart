import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// A table of the database as the server describes it: what
/// [DatabaseSchemaClient.listTables] reads.
final class SchemaTable {
  /// Creates a [SchemaTable].
  const SchemaTable({
    required this.id,
    required this.name,
    required this.enabled,
    required this.rowSecurity,
    required this.columns,
    required this.indexes,
  });

  /// The id of the table.
  final String id;

  /// The name of the table in the console.
  final String name;

  /// Whether the table takes reads and writes.
  final bool enabled;

  /// Whether rows have permissions of their own.
  final bool rowSecurity;

  /// The columns, in the order of the server.
  final List<SchemaColumn> columns;

  /// The indexes.
  final List<SchemaIndex> indexes;

  /// The column [key], or `None` when the table has none such.
  Option<SchemaColumn> column(String key) =>
      Option.fromNullable(columns.where((c) => c.key == key).firstOrNull);

  @override
  String toString() =>
      'SchemaTable($id, columns: ${columns.map((c) => c.key).join(', ')})';
}

/// A column of a [SchemaTable].
final class SchemaColumn {
  /// Creates a [SchemaColumn].
  const SchemaColumn({
    required this.key,
    required this.type,
    required this.format,
    required this.required,
    required this.array,
    required this.status,
    this.relationship = const None(),
  });

  /// The key of the column.
  final String key;

  /// The type as the server names it: `varchar`, `integer`, `boolean`,
  /// `relationship` and so on.
  final String type;

  /// The format of a string column: `email`, `enum`, `url`, `ip`; `None`
  /// for the others.
  final Option<String> format;

  /// Whether a row must have a value.
  final bool required;

  /// Whether the column holds a list.
  final bool array;

  /// Where the server is with the column: `available` once it can be used,
  /// `processing`, `failed` and so on.
  final String status;

  /// What a column of type `relationship` links to; `None` for the others.
  final Option<SchemaRelationship> relationship;

  @override
  String toString() => 'SchemaColumn($key: $type)';
}

/// The link of a relationship column: what [DatabaseSchemaClient.listTables]
/// reads of it, for work such as deleting rows in the order of their links.
final class SchemaRelationship {
  /// Creates a [SchemaRelationship].
  const SchemaRelationship({
    required this.relatedTable,
    required this.relationType,
    required this.twoWay,
    required this.twoWayKey,
    required this.onDelete,
    required this.side,
  });

  /// The id of the table the column links to.
  final String relatedTable;

  /// `oneToOne`, `oneToMany`, `manyToOne` or `manyToMany`.
  final String relationType;

  /// Whether the related table has a column back to this one.
  final bool twoWay;

  /// The key of that column in the related table, when [twoWay].
  final String twoWayKey;

  /// What deleting a row does to the rows it links to: `restrict`,
  /// `cascade` or `setNull`.
  final String onDelete;

  /// `parent` on the table the relationship was created on, `child` on the
  /// related table.
  final String side;

  @override
  String toString() =>
      'SchemaRelationship($relationType to $relatedTable, $side, '
      'onDelete: $onDelete)';
}

/// An index of a [SchemaTable].
final class SchemaIndex {
  /// Creates a [SchemaIndex].
  const SchemaIndex({
    required this.key,
    required this.type,
    required this.columns,
  });

  /// The key of the index.
  final String key;

  /// The type as the server names it: `key`, `unique`, `fulltext`, `spatial`.
  final String type;

  /// The columns of the index, in its order.
  final List<String> columns;

  @override
  String toString() => 'SchemaIndex($key: $type on ${columns.join(', ')})';
}

/// The tables of a database as the server has them, and rows deleted by the
/// id of a table: for work over tables that the spec does not list, such as
/// deleting every row of a tenant in whatever tables have its column.
///
/// Nothing here is typed by the spec: a table is named by its id, rows are
/// chosen by queries of `dart_appwrite` (`Query.equal('tenantId', id)`).
/// For the tables of the spec use their generated clients.
///
/// The key needs `tables.read` for [listTables] and `rows.write` for
/// [deleteRowsWhere].
class DatabaseSchemaClient {
  /// Creates a [DatabaseSchemaClient] over the database [databaseId].
  ///
  /// `observer` hears about every call. `timeout` is how long a call waits
  /// for the server before it fails with its `TimedOut` variant; `None`
  /// waits for ever. [listTables] limits each page by itself.
  const DatabaseSchemaClient({
    required TablesDB tablesDB,
    required String databaseId,
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
  }) : _tablesDB = tablesDB,
       _databaseId = databaseId,
       _observer = observer,
       _timeout = timeout;

  final TablesDB _tablesDB;
  final String _databaseId;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;

  /// How many tables a page of [listTables] asks for.
  static const pageSize = 100;

  /// Reads every table of the database with its columns and indexes,
  /// page by page.
  TaskEither<ListSchemaTablesException, List<SchemaTable>> listTables() =>
      TaskEither<ListSchemaTablesException, List<SchemaTable>>(() async {
        final tables = <SchemaTable>[];
        String? after;
        while (true) {
          final page = await TaskEither.tryCatch(
            () => _tablesDB.listTables(
              databaseId: _databaseId,
              queries: [
                Query.limit(pageSize),
                if (after != null) Query.cursorAfter(after),
              ],
              total: false,
            ),
            listSchemaTablesExceptionOf,
          ).timedOut(_timeout, ListSchemaTablesTimedOut.new).run();
          final List<models.Table> read;
          switch (page) {
            case Left(:final value):
              return Left(value);
            case Right(:final value):
              read = value.tables;
          }
          for (final table in read) {
            switch (_tableOf(table)) {
              case Left(:final value):
                return Left(ListSchemaTablesMalformed(value));
              case Right(:final value):
                tables.add(value);
            }
          }
          if (read.length < pageSize) return Right(tables);
          after = read.last.$id;
        }
      }).observed(
        _observer,
        ClientCall(
          client: 'DatabaseSchemaClient',
          method: 'listTables',
          targetKind: CallTargetKind.table,
          target: _databaseId,
        ),
      );

  /// Deletes every row of the table [tableId] that matches every query in
  /// [queries], in one request, and returns how many were deleted.
  ///
  /// Queries are those of `dart_appwrite`: `Query.equal('tenantId', id)`,
  /// and `Query.limit(500)` to delete in portions. Without queries every
  /// row of the table is deleted. The server answers once it has deleted
  /// the rows, so a large table may need a longer `timeout`;
  /// [DeleteRowsWhereTimedOut] does not mean nothing was deleted. A table
  /// with relationship columns refuses it: [DeleteRowsWhereRejected].
  TaskEither<DeleteRowsWhereException, int> deleteRowsWhere({
    required String tableId,
    required List<String> queries,
  }) =>
      TaskEither.tryCatch(
            () => _tablesDB.deleteRows(
              databaseId: _databaseId,
              tableId: tableId,
              queries: queries,
            ),
            deleteRowsWhereExceptionOf,
          )
          .map((list) => list.total)
          .timedOut(_timeout, DeleteRowsWhereTimedOut.new)
          .observed(
            _observer,
            ClientCall(
              client: 'DatabaseSchemaClient',
              method: 'deleteRowsWhere',
              targetKind: CallTargetKind.table,
              target: tableId,
            ),
          );

  static Either<MappingFailure, SchemaTable> _tableOf(
    models.Table table,
  ) => Either.tryCatch(
    () => SchemaTable(
      id: table.$id,
      name: table.name,
      enabled: table.enabled,
      rowSecurity: table.rowSecurity,
      columns: [for (final column in table.columns) _columnOf(column)],
      indexes: [
        for (final index in table.indexes)
          SchemaIndex(key: index.key, type: index.type, columns: index.columns),
      ],
    ),
    (error, stackTrace) =>
        MappingFailure(itemId: table.$id, error: error, stackTrace: stackTrace),
  );

  static SchemaColumn _columnOf(Object? column) {
    final map = switch (column) {
      final Map<String, dynamic> map => map,
      final Map<dynamic, dynamic> map => map.cast<String, dynamic>(),
      // The SDK may give a model of a column: its map is the same.
      _ => ((column as dynamic).toMap() as Map).cast<String, dynamic>(),
    };
    return SchemaColumn(
      key: map['key'] as String,
      type: map['type'] as String,
      format: Option.fromNullable(
        map['format'] as String?,
      ).filter((format) => format.isNotEmpty),
      required: map['required'] as bool? ?? false,
      array: map['array'] as bool? ?? false,
      status: map['status'] as String? ?? '',
      relationship: map['type'] == 'relationship'
          ? Some(
              SchemaRelationship(
                relatedTable: map['relatedTable'] as String,
                relationType: map['relationType'] as String,
                twoWay: map['twoWay'] as bool? ?? false,
                twoWayKey: map['twoWayKey'] as String? ?? '',
                onDelete: map['onDelete'] as String? ?? 'restrict',
                side: map['side'] as String? ?? '',
              ),
            )
          : const None(),
    );
  }
}

/// The ways reading the tables of a database can fail.
sealed class ListSchemaTablesException implements Exception {
  const ListSchemaTablesException();
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListSchemaTablesNoConnection extends ListSchemaTablesException
    implements NoConnectionFailure {
  /// Creates a [ListSchemaTablesNoConnection].
  const ListSchemaTablesNoConnection();

  @override
  String toString() => 'ListSchemaTablesNoConnection()';
}

/// No answer came within the time limit of the client.
final class ListSchemaTablesTimedOut extends ListSchemaTablesException
    implements TimedOutFailure {
  /// Creates a [ListSchemaTablesTimedOut].
  const ListSchemaTablesTimedOut();

  @override
  String toString() => 'ListSchemaTablesTimedOut()';
}

/// There is no such database.
final class ListSchemaTablesNotFound extends ListSchemaTablesException {
  /// Creates a [ListSchemaTablesNotFound].
  const ListSchemaTablesNotFound();

  @override
  String toString() => 'ListSchemaTablesNotFound()';
}

/// The server answered with a table that could not be read.
final class ListSchemaTablesMalformed extends ListSchemaTablesException
    implements MalformedFailure {
  /// Creates a [ListSchemaTablesMalformed].
  const ListSchemaTablesMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'ListSchemaTablesMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this: it needs `tables.read`.
final class ListSchemaTablesForbidden extends ListSchemaTablesException
    implements ForbiddenFailure {
  /// Creates a [ListSchemaTablesForbidden].
  const ListSchemaTablesForbidden();

  @override
  String toString() => 'ListSchemaTablesForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class ListSchemaTablesRateLimited extends ListSchemaTablesException
    implements RateLimitedFailure {
  /// Creates a [ListSchemaTablesRateLimited].
  const ListSchemaTablesRateLimited();

  @override
  String toString() => 'ListSchemaTablesRateLimited()';
}

/// The server failed with a status of 500 or more.
final class ListSchemaTablesServerError extends ListSchemaTablesException
    implements ServerErrorFailure {
  /// Creates a [ListSchemaTablesServerError].
  const ListSchemaTablesServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ListSchemaTablesServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class ListSchemaTablesUnexpected extends ListSchemaTablesException
    implements UnexpectedFailure {
  /// Creates a [ListSchemaTablesUnexpected].
  const ListSchemaTablesUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListSchemaTablesUnexpected($error)';
}

/// What an error thrown by reading the tables of a database means.
ListSchemaTablesException listSchemaTablesExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListSchemaTablesNoConnection(),
  AppwriteException(type: 'database_not_found') =>
    const ListSchemaTablesNotFound(),
  AppwriteException(code: 401 || 403) => const ListSchemaTablesForbidden(),
  AppwriteException(code: 429) => const ListSchemaTablesRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    ListSchemaTablesServerError(code),
  _ => ListSchemaTablesUnexpected(error, stackTrace),
};

/// The ways deleting the rows of a table by queries can fail.
sealed class DeleteRowsWhereException implements Exception {
  const DeleteRowsWhereException();
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteRowsWhereNoConnection extends DeleteRowsWhereException
    implements NoConnectionFailure {
  /// Creates a [DeleteRowsWhereNoConnection].
  const DeleteRowsWhereNoConnection();

  @override
  String toString() => 'DeleteRowsWhereNoConnection()';
}

/// No answer came within the time limit of the client. The request has most
/// likely reached the server, and rows may have been deleted.
final class DeleteRowsWhereTimedOut extends DeleteRowsWhereException
    implements TimedOutFailure {
  /// Creates a [DeleteRowsWhereTimedOut].
  const DeleteRowsWhereTimedOut();

  @override
  String toString() => 'DeleteRowsWhereTimedOut()';
}

/// There is no such table, or no such database.
final class DeleteRowsWhereNotFound extends DeleteRowsWhereException {
  /// Creates a [DeleteRowsWhereNotFound].
  const DeleteRowsWhereNotFound();

  @override
  String toString() => 'DeleteRowsWhereNotFound()';
}

/// The server refused the request as wrong: a query it does not take, or a
/// column the table does not have.
final class DeleteRowsWhereRejected extends DeleteRowsWhereException {
  /// Creates a [DeleteRowsWhereRejected].
  const DeleteRowsWhereRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'DeleteRowsWhereRejected($message)';
}

/// The API key has no scope for this: it needs `rows.write`.
final class DeleteRowsWhereForbidden extends DeleteRowsWhereException
    implements ForbiddenFailure {
  /// Creates a [DeleteRowsWhereForbidden].
  const DeleteRowsWhereForbidden();

  @override
  String toString() => 'DeleteRowsWhereForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class DeleteRowsWhereRateLimited extends DeleteRowsWhereException
    implements RateLimitedFailure {
  /// Creates a [DeleteRowsWhereRateLimited].
  const DeleteRowsWhereRateLimited();

  @override
  String toString() => 'DeleteRowsWhereRateLimited()';
}

/// The server failed with a status of 500 or more.
final class DeleteRowsWhereServerError extends DeleteRowsWhereException
    implements ServerErrorFailure {
  /// Creates a [DeleteRowsWhereServerError].
  const DeleteRowsWhereServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteRowsWhereServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class DeleteRowsWhereUnexpected extends DeleteRowsWhereException
    implements UnexpectedFailure {
  /// Creates a [DeleteRowsWhereUnexpected].
  const DeleteRowsWhereUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteRowsWhereUnexpected($error)';
}

/// What an error thrown by deleting rows by queries means.
DeleteRowsWhereException deleteRowsWhereExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteRowsWhereNoConnection(),
  AppwriteException(type: 'table_not_found' || 'database_not_found') =>
    const DeleteRowsWhereNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteRowsWhereForbidden(),
  AppwriteException(code: 429) => const DeleteRowsWhereRateLimited(),
  AppwriteException(code: 400, :final message) => DeleteRowsWhereRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => DeleteRowsWhereServerError(
    code,
  ),
  _ => DeleteRowsWhereUnexpected(error, stackTrace),
};
