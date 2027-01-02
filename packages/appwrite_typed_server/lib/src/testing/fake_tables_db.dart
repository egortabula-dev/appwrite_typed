import 'package:appwrite_typed_server/src/testing/fake_service.dart';
import 'package:appwrite_typed_server/src/testing/row_operators.dart';
import 'package:appwrite_typed_server/src/testing/row_queries.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart';

/// The rows of every table, by `database/table` and id.
typedef _Tables = Map<String, Map<String, Json>>;

/// A database in memory: generated clients with `target: server`, and
/// `TransactionsClient`, work on it as on the real one.
///
/// ```dart
/// final tables = FakeTablesDB()
///   ..seed('products', [
///     {r'$id': 'p1', 'title': 'Tea', 'price': 10},
///   ]);
/// final products = ProductsClient(
///   tablesDB: tables,
///   databaseId: tables.databaseId,
/// );
/// ```
///
/// It reads and writes rows, one and many; filters, sorts and pages them;
/// applies operators and counters; runs transactions, all or nothing; and
/// answers a missing row, a taken id or a passed limit with the errors of
/// the server.
///
/// It knows no schema, so it does not check what the server would: the types
/// and the sizes of values, required columns, unique indexes, permissions.
/// It fills no default of a column and loads no related rows: a relationship
/// gives back what was written into it, so a row read with the columns of
/// its related row is seeded with them nested. What it cannot answer as the
/// server does fails with an [UnsupportedError]: a full-text search, a
/// query by geometry, vector or a related column, an aggregate. Answer
/// those with [stub].
final class FakeTablesDB with FakeService implements TablesDB {
  /// An empty database. [now] is the clock the dates of rows are taken
  /// from.
  FakeTablesDB({this.databaseId = 'test', DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// The database [seed], [rows], [row] and [clear] work on, to give to the
  /// clients. A call for another database sees that one's own rows.
  final String databaseId;

  final DateTime Function() _now;
  _Tables _tables = {};
  final Map<String, _OpenTransaction> _transactions = {};
  int _sequence = 0;
  int _made = 0;

  /// Puts [rows] into the table, as if they were there before the test. A
  /// row without `$id` gets one; `$createdAt`, `$updatedAt` and
  /// `$permissions` are taken from the row when it has them.
  void seed(String tableId, List<Map<String, Object?>> rows) {
    for (final row in rows) {
      final id = row[r'$id'] as String? ?? _newId('row');
      _table(_tables, databaseId, tableId)[id] = _row(
        databaseId,
        tableId,
        id,
        row,
      );
    }
  }

  /// The rows of the table, in the order they were created, as the server
  /// holds them.
  List<Map<String, dynamic>> rows(String tableId) =>
      _table(_tables, databaseId, tableId).values.toList();

  /// The row [rowId] of the table, or null.
  Map<String, dynamic>? row(String tableId, String rowId) =>
      _table(_tables, databaseId, tableId)[rowId];

  /// Removes every row, transaction and kept call.
  void clear() {
    _tables = {};
    _transactions.clear();
    calls.clear();
  }

  // --- rows -----------------------------------------------------------

  @override
  Future<Row> getRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    List<String>? queries,
    String? transactionId,
  }) async {
    received('getRow', {
      'databaseId': databaseId,
      'tableId': tableId,
      'rowId': rowId,
      'queries': queries,
      'transactionId': transactionId,
    });
    _outside(transactionId);
    final row = _existing(_tables, databaseId, tableId, rowId);
    return Row.fromMap(RowQueries(queries).chosen(row));
  }

  @override
  Future<RowList> listRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) async {
    received('listRows', {
      'databaseId': databaseId,
      'tableId': tableId,
      'queries': queries,
      'transactionId': transactionId,
      'total': total,
      'ttl': ttl,
    });
    _outside(transactionId);
    final asked = RowQueries(queries);
    final found = asked.matching(_table(_tables, databaseId, tableId).values);
    return _list(asked.page(found), total: total ?? true ? found.length : 0);
  }

  @override
  Future<Row> createRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    required Map<dynamic, dynamic> data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    received('createRow', {
      'databaseId': databaseId,
      'tableId': tableId,
      'rowId': rowId,
      'data': data,
      'permissions': permissions,
      'transactionId': transactionId,
    });
    return _write(
      transactionId,
      databaseId,
      tableId,
      rowId,
      isCreation: true,
      (tables) =>
          _create(tables, databaseId, tableId, rowId, data, permissions),
    );
  }

  @override
  Future<Row> upsertRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    Map<dynamic, dynamic>? data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    received('upsertRow', {
      'databaseId': databaseId,
      'tableId': tableId,
      'rowId': rowId,
      'data': data,
      'permissions': permissions,
      'transactionId': transactionId,
    });
    return _write(
      transactionId,
      databaseId,
      tableId,
      rowId,
      isCreation: true,
      (tables) =>
          _upsert(tables, databaseId, tableId, rowId, data, permissions),
    );
  }

  @override
  Future<Row> updateRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    Map<dynamic, dynamic>? data,
    List<String>? permissions,
    String? transactionId,
  }) async {
    received('updateRow', {
      'databaseId': databaseId,
      'tableId': tableId,
      'rowId': rowId,
      'data': data,
      'permissions': permissions,
      'transactionId': transactionId,
    });
    return _write(
      transactionId,
      databaseId,
      tableId,
      rowId,
      (tables) =>
          _update(tables, databaseId, tableId, rowId, data, permissions),
    );
  }

  @override
  Future<dynamic> deleteRow({
    required String databaseId,
    required String tableId,
    required String rowId,
    String? transactionId,
  }) async {
    received('deleteRow', {
      'databaseId': databaseId,
      'tableId': tableId,
      'rowId': rowId,
      'transactionId': transactionId,
    });
    _write(
      transactionId,
      databaseId,
      tableId,
      rowId,
      (tables) => _delete(tables, databaseId, tableId, rowId),
    );
    return '';
  }

  @override
  Future<Row> incrementRowColumn({
    required String databaseId,
    required String tableId,
    required String rowId,
    required String column,
    double? value,
    double? max,
    String? transactionId,
  }) async {
    received('incrementRowColumn', {
      'databaseId': databaseId,
      'tableId': tableId,
      'rowId': rowId,
      'column': column,
      'value': value,
      'max': max,
      'transactionId': transactionId,
    });
    return _write(
      transactionId,
      databaseId,
      tableId,
      rowId,
      (tables) =>
          _count(tables, databaseId, tableId, rowId, column, value ?? 1, max),
    );
  }

  @override
  Future<Row> decrementRowColumn({
    required String databaseId,
    required String tableId,
    required String rowId,
    required String column,
    double? value,
    double? min,
    String? transactionId,
  }) async {
    received('decrementRowColumn', {
      'databaseId': databaseId,
      'tableId': tableId,
      'rowId': rowId,
      'column': column,
      'value': value,
      'min': min,
      'transactionId': transactionId,
    });
    return _write(
      transactionId,
      databaseId,
      tableId,
      rowId,
      (tables) => _count(
        tables,
        databaseId,
        tableId,
        rowId,
        column,
        -(value ?? 1),
        min,
      ),
    );
  }

  // --- many rows at once ------------------------------------------------

  @override
  Future<RowList> createRows({
    required String databaseId,
    required String tableId,
    required List<Map<dynamic, dynamic>> rows,
    String? transactionId,
  }) async {
    received('createRows', {
      'databaseId': databaseId,
      'tableId': tableId,
      'rows': rows,
      'transactionId': transactionId,
    });
    _outside(transactionId);
    return _all([
      for (final row in rows)
        (tables) => _create(
          tables,
          databaseId,
          tableId,
          row[r'$id'] as String? ?? _newId('row'),
          row,
          null,
        ),
    ]);
  }

  @override
  Future<RowList> upsertRows({
    required String databaseId,
    required String tableId,
    required List<Map<dynamic, dynamic>> rows,
    String? transactionId,
  }) async {
    received('upsertRows', {
      'databaseId': databaseId,
      'tableId': tableId,
      'rows': rows,
      'transactionId': transactionId,
    });
    _outside(transactionId);
    return _all([
      for (final row in rows)
        (tables) => _upsert(
          tables,
          databaseId,
          tableId,
          row[r'$id'] as String? ?? _newId('row'),
          row,
          null,
        ),
    ]);
  }

  @override
  Future<RowList> updateRows({
    required String databaseId,
    required String tableId,
    Map<dynamic, dynamic>? data,
    List<String>? queries,
    String? transactionId,
  }) async {
    received('updateRows', {
      'databaseId': databaseId,
      'tableId': tableId,
      'data': data,
      'queries': queries,
      'transactionId': transactionId,
    });
    _outside(transactionId);
    return _all([
      for (final id in _chosen(databaseId, tableId, queries))
        (tables) => _update(tables, databaseId, tableId, id, data, null),
    ]);
  }

  @override
  Future<RowList> deleteRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
  }) async {
    received('deleteRows', {
      'databaseId': databaseId,
      'tableId': tableId,
      'queries': queries,
      'transactionId': transactionId,
    });
    _outside(transactionId);
    return _all([
      for (final id in _chosen(databaseId, tableId, queries))
        (tables) => _delete(tables, databaseId, tableId, id),
    ]);
  }

  List<String> _chosen(
    String databaseId,
    String tableId,
    List<String>? queries,
  ) {
    final asked = RowQueries(queries);
    final found = asked.matching(_table(_tables, databaseId, tableId).values);
    return [
      for (final row in asked.page(found, limit: null)) row[r'$id'] as String,
    ];
  }

  // --- transactions -----------------------------------------------------

  @override
  Future<Transaction> createTransaction({int? ttl}) async {
    received('createTransaction', {'ttl': ttl});
    final now = _now();
    final transaction = _OpenTransaction(
      id: _newId('transaction'),
      createdAt: now,
      expiresAt: now.add(Duration(seconds: ttl ?? 300)),
    );
    _transactions[transaction.id] = transaction;
    return transaction.toModel();
  }

  @override
  Future<Transaction> getTransaction({required String transactionId}) async {
    received('getTransaction', {'transactionId': transactionId});
    return _transaction(transactionId).toModel();
  }

  @override
  Future<dynamic> deleteTransaction({required String transactionId}) async {
    received('deleteTransaction', {'transactionId': transactionId});
    _transactions.remove(_transaction(transactionId).id);
    return '';
  }

  @override
  Future<Transaction> createOperations({
    required String transactionId,
    List<Map<dynamic, dynamic>>? operations,
  }) async {
    received('createOperations', {
      'transactionId': transactionId,
      'operations': operations,
    });
    final transaction = _pending(transactionId);
    final staged = [
      for (final operation in operations ?? const <Map<dynamic, dynamic>>[])
        _operation(operation),
    ];
    // All of them or none, as the server stages a request.
    final creations = {...transaction.created};
    for (final write in staged) {
      _checkStaged(write, creations);
      if (write.isCreation) creations.add(write.place);
    }
    staged.forEach(transaction.stage);
    return transaction.toModel();
  }

  @override
  Future<Transaction> updateTransaction({
    required String transactionId,
    bool? commit,
    bool? rollback,
  }) async {
    received('updateTransaction', {
      'transactionId': transactionId,
      'commit': commit,
      'rollback': rollback,
    });
    final transaction = _pending(transactionId);
    if (rollback ?? false) {
      // So the server calls it, not `rolled_back`.
      transaction.status = 'failed';
      return transaction.toModel();
    }
    if (!_now().isBefore(transaction.expiresAt)) {
      throw appwriteError(410, 'transaction_expired');
    }
    final copy = _copy();
    try {
      for (final write in transaction.writes) {
        if (!identical(write.seen, _cell(_tables, write.place))) {
          throw appwriteError(409, 'transaction_conflict');
        }
      }
      for (final write in transaction.writes) {
        write.apply(copy);
      }
    } on AppwriteException catch (error) {
      transaction.status = 'failed';
      // The server does not say what has conflicted.
      if (error.code == 409 || error.code == 404) {
        throw appwriteError(409, 'transaction_conflict');
      }
      rethrow;
    }
    _tables = copy;
    transaction.status = 'committed';
    return transaction.toModel();
  }

  _OpenTransaction _transaction(String id) =>
      _transactions[id] ??
      (throw appwriteError(
        404,
        'transaction_not_found',
        message: "Transaction with the requested ID '$id' could not be found.",
      ));

  _OpenTransaction _pending(String id) {
    final transaction = _transaction(id);
    if (transaction.status != 'pending') {
      throw appwriteError(400, 'transaction_not_ready');
    }
    return transaction;
  }

  _Write _operation(Map<dynamic, dynamic> operation) {
    final databaseId = operation['databaseId'] as String;
    final tableId = operation['tableId'] as String;
    final rowId = operation['rowId'] as String;
    final data = {...?operation['data'] as Map<dynamic, dynamic>?};
    final permissions = (data.remove(r'$permissions') as List<dynamic>?)
        ?.cast<String>();
    final action = operation['action'] as String;
    final apply = switch (action) {
      'create' => (_Tables tables) => _create(
        tables,
        databaseId,
        tableId,
        rowId,
        data,
        permissions,
      ),
      'upsert' => (_Tables tables) => _upsert(
        tables,
        databaseId,
        tableId,
        rowId,
        data,
        permissions,
      ),
      'update' => (_Tables tables) => _update(
        tables,
        databaseId,
        tableId,
        rowId,
        data,
        permissions,
      ),
      'delete' => (_Tables tables) => _delete(
        tables,
        databaseId,
        tableId,
        rowId,
      ),
      'increment' || 'decrement' => (_Tables tables) => _count(
        tables,
        databaseId,
        tableId,
        rowId,
        data['column'] as String,
        (data['value'] as num? ?? 1) * (action == 'increment' ? 1 : -1),
        data[action == 'increment' ? 'max' : 'min'] as num?,
      ),
      _ => throw UnsupportedError(
        'The fake does not imitate the operation `$action` of a transaction.',
      ),
    };
    final place = (databaseId, tableId, rowId);
    return _Write(
      place,
      apply,
      seen: _cell(_tables, place),
      isCreation: action == 'create' || action == 'upsert',
    );
  }

  void _checkStaged(_Write write, Set<_Place> created) {
    if (write.isCreation || write.seen != null) return;
    if (!created.contains(write.place)) throw _noRow(write.place.$3);
  }

  // --- what a write does to the tables ----------------------------------

  Row _write(
    String? transactionId,
    String databaseId,
    String tableId,
    String rowId,
    Json Function(_Tables tables) apply, {
    bool isCreation = false,
  }) {
    if (transactionId == null) return Row.fromMap(apply(_tables));
    final transaction = _pending(transactionId);
    final place = (databaseId, tableId, rowId);
    final write = _Write(
      place,
      apply,
      seen: _cell(_tables, place),
      isCreation: isCreation,
    );
    _checkStaged(write, transaction.created);
    transaction.stage(write);
    // Before the commit the row has neither dates nor defaults.
    return Row.fromMap({
      r'$id': rowId,
      r'$tableId': tableId,
      r'$databaseId': databaseId,
    });
  }

  /// Does [writes] in one step: a failed one undoes the others.
  RowList _all(List<Json Function(_Tables tables)> writes) {
    final copy = _copy();
    final rows = [for (final write in writes) write(copy)];
    _tables = copy;
    return _list(rows, total: rows.length);
  }

  static RowList _list(List<Json> rows, {required int total}) =>
      RowList(total: total, rows: [for (final row in rows) Row.fromMap(row)]);

  Json _create(
    _Tables tables,
    String databaseId,
    String tableId,
    String rowId,
    Map<dynamic, dynamic> data,
    List<String>? permissions,
  ) {
    final table = _table(tables, databaseId, tableId);
    if (table.containsKey(rowId)) {
      throw appwriteError(
        409,
        'row_already_exists',
        message: "Row with the requested ID '$rowId' already exists.",
      );
    }
    return table[rowId] = _row(databaseId, tableId, rowId, {
      ...data,
      r'$permissions': ?permissions,
    });
  }

  Json _upsert(
    _Tables tables,
    String databaseId,
    String tableId,
    String rowId,
    Map<dynamic, dynamic>? data,
    List<String>? permissions,
  ) => _table(tables, databaseId, tableId).containsKey(rowId)
      ? _update(tables, databaseId, tableId, rowId, data, permissions)
      : _create(
          tables,
          databaseId,
          tableId,
          rowId,
          data ?? const {},
          permissions,
        );

  Json _update(
    _Tables tables,
    String databaseId,
    String tableId,
    String rowId,
    Map<dynamic, dynamic>? data,
    List<String>? permissions,
  ) {
    final row = _existing(tables, databaseId, tableId, rowId);
    final now = _now();
    return _table(tables, databaseId, tableId)[rowId] = Map.unmodifiable({
      ...row,
      for (final MapEntry(:key, :value) in {...?data}.entries)
        if (key != r'$id')
          '$key': key == r'$permissions'
              ? _permissions(value as List<dynamic>)
              : written(row[key], value, now: now),
      r'$permissions': ?(permissions == null
          ? null
          : _permissions(permissions)),
      r'$updatedAt': serverDate(now),
    });
  }

  Json _delete(
    _Tables tables,
    String databaseId,
    String tableId,
    String rowId,
  ) {
    final row = _existing(tables, databaseId, tableId, rowId);
    _table(tables, databaseId, tableId).remove(rowId);
    return row;
  }

  Json _count(
    _Tables tables,
    String databaseId,
    String tableId,
    String rowId,
    String column,
    num by,
    num? limit,
  ) {
    final row = _existing(tables, databaseId, tableId, rowId);
    final cell = row[column];
    if (cell is! num?) {
      throw appwriteError(
        400,
        'attribute_type_invalid',
        message: 'Column "$column" is not a number',
      );
    }
    final result = (cell ?? 0) + by;
    if (limit != null && (by < 0 ? result < limit : result > limit)) {
      throw appwriteError(
        400,
        'column_limit_exceeded',
        message:
            'Column "$column" has reached the '
            '${by < 0 ? 'minimum' : 'maximum'} value of $limit',
      );
    }
    // A counter does not touch the date of the last change.
    return _table(tables, databaseId, tableId)[rowId] = Map.unmodifiable({
      ...row,
      column: cell is! double && result == result.roundToDouble()
          ? result.toInt()
          : result,
    });
  }

  Json _row(
    String databaseId,
    String tableId,
    String rowId,
    Map<dynamic, dynamic> data,
  ) {
    final now = _now();
    return Map.unmodifiable({
      for (final MapEntry(:key, :value) in data.entries)
        '$key': written(null, value, now: now),
      r'$id': rowId,
      r'$sequence': '${++_sequence}',
      r'$tableId': tableId,
      r'$databaseId': databaseId,
      r'$createdAt': data[r'$createdAt'] ?? serverDate(now),
      r'$updatedAt': data[r'$updatedAt'] ?? serverDate(now),
      r'$permissions': _permissions(
        data[r'$permissions'] as List<dynamic>? ?? const [],
      ),
    });
  }

  /// The server keeps each permission once.
  static List<String> _permissions(List<dynamic> permissions) =>
      {...permissions.cast<String>()}.toList();

  Json _existing(
    _Tables tables,
    String databaseId,
    String tableId,
    String rowId,
  ) => _cell(tables, (databaseId, tableId, rowId)) ?? (throw _noRow(rowId));

  static AppwriteException _noRow(String rowId) => appwriteError(
    404,
    'row_not_found',
    message: "Row with the requested ID '$rowId' could not be found.",
  );

  static Map<String, Json> _table(_Tables tables, String database, String id) =>
      tables.putIfAbsent('$database/$id', () => {});

  static Json? _cell(_Tables tables, _Place place) =>
      tables['${place.$1}/${place.$2}']?[place.$3];

  _Tables _copy() => {
    for (final MapEntry(:key, :value) in _tables.entries) key: {...value},
  };

  String _newId(String what) => '$what-${++_made}';

  static void _outside(String? transactionId) {
    if (transactionId == null) return;
    throw UnsupportedError(
      'The fake does not imitate reads and bulk writes inside a transaction; '
      'the typed clients do not make them either.',
    );
  }
}

/// The database, the table and the id of a row.
typedef _Place = (String, String, String);

/// A write put into a transaction.
final class _Write {
  _Write(
    this.place,
    this.apply, {
    required this.seen,
    required this.isCreation,
  });

  final _Place place;
  final Json Function(_Tables tables) apply;

  /// The row as it was when the write was staged: a write from outside
  /// replaces it, and then the commit conflicts.
  final Json? seen;

  /// Whether the write makes the row when it is not there.
  final bool isCreation;
}

final class _OpenTransaction {
  _OpenTransaction({
    required this.id,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  final DateTime createdAt;
  final DateTime expiresAt;
  final writes = <_Write>[];
  final created = <_Place>{};
  String status = 'pending';

  void stage(_Write write) {
    writes.add(write);
    if (write.isCreation) created.add(write.place);
  }

  Transaction toModel() => Transaction.fromMap({
    r'$id': id,
    r'$createdAt': serverDate(createdAt),
    r'$updatedAt': serverDate(createdAt),
    'status': status,
    'operations': writes.length,
    'expiresAt': serverDate(expiresAt),
  });
}
