import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/src/environment.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/schema_uses.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// Where the schema comes from. Implemented over HTTP and faked in tests.
abstract interface class SchemaSource {
  /// The full version of the server, such as `2.7.1`.
  Future<String> version();

  /// The columns of the table with [tableId], as the server describes them,
  /// or null when the server has no such table.
  Future<List<Map<String, dynamic>>?> columns(String tableId);

  /// The table with [tableId], as the server describes it: with its settings
  /// and its indexes. Null when the server has no such table.
  Future<Map<String, dynamic>?> table(String tableId);

  /// Every table of the database, as the server describes them: with the
  /// id, the name and the columns.
  Future<List<Map<String, dynamic>>> tables();

  /// Every storage bucket of the project, as the server describes them.
  Future<List<Map<String, dynamic>>> buckets();

  /// The settings of the storage bucket [bucketId], as the server sends
  /// them, or null when the server has no such bucket.
  Future<Map<String, dynamic>?> bucket(String bucketId);

  /// The collection [collectionId] of the VectorsDB database [databaseId],
  /// as the server describes it, or null when the server has no such
  /// database or collection.
  Future<Map<String, dynamic>?> vectorCollection(
    String databaseId,
    String collectionId,
  );

  /// Whether some row of the table has no value in [column].
  ///
  /// Null when the server could not tell: the table is too large to answer
  /// in time, or the key may not read rows.
  Future<bool?> hasRowsWithout(String tableId, String column);
}

/// An answer of the server that is not the one asked for.
final class ServerRefusal extends GenerationException {
  /// Creates a [ServerRefusal].
  const ServerRefusal(super.message, {required this.type});

  /// What the server calls the reason, such as `table_not_found`; empty
  /// when it did not say.
  final String type;

  /// Whether the key is a right one that lacks the scope of the request.
  bool get isMissingScope => type == 'general_unauthorized_scope';
}

/// The requests to a server that need no database.
final class AppwriteApi {
  /// Creates an [AppwriteApi].
  const AppwriteApi({required this.endpoint, this.project, this.apiKey});

  /// The API endpoint, such as `https://example.com/v1`.
  final String endpoint;

  /// The project id, when it is known.
  final String? project;

  /// The API key, when it is known.
  final String? apiKey;

  /// The answer of the server to a `GET` of [path].
  Future<Map<String, dynamic>> get(
    String path, {
    List<String> queries = const [],
    bool withKey = true,
  }) => _send('GET', path, queries: queries, withKey: withKey);

  /// The answer of the server to a `POST` of [body] to [path].
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      _send('POST', path, body: body);

  /// The answer of the server to a `PUT` of [body] to [path].
  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _send('PUT', path, body: body);

  /// The answer of the server to a `PATCH` of [body] to [path].
  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) =>
      _send('PATCH', path, body: body);

  /// Deletes what is at [path].
  Future<void> delete(String path) => _send('DELETE', path);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    List<String> queries = const [],
    Map<String, dynamic>? body,
    bool withKey = true,
  }) async {
    final base = Uri.parse(
      '${endpoint.replaceAll(RegExp(r'/+$'), '')}$path',
    );
    final uri = base.replace(
      queryParameters: queries.isEmpty ? null : {'queries[]': queries},
    );
    final client = HttpClient();
    try {
      final request = await client.openUrl(method, uri);
      request.headers.set(
        'X-Appwrite-Response-Format',
        '$appwriteServerVersion.0',
      );
      if (project case final project?) {
        request.headers.set('X-Appwrite-Project', project);
      }
      if (apiKey case final apiKey? when withKey) {
        request.headers.set('X-Appwrite-Key', apiKey);
      }
      if (body != null) {
        request
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(body));
      }
      final response = await request.close();
      final text = await utf8.decodeStream(response);
      // Nothing comes back from a delete.
      if (response.statusCode == HttpStatus.noContent) return const {};
      final answer = _tryDecode(text);
      if (response.statusCode < 200 || response.statusCode > 299) {
        throw ServerRefusal(
          'The server answered ${response.statusCode} for $path: '
          '${switch (answer) {
            {'message': final String message} => message,
            _ => text,
          }}',
          type: switch (answer) {
            {'type': final String type} => type,
            _ => '',
          },
        );
      }
      return switch (answer) {
        final Map<String, dynamic> json => json,
        _ => throw _notAppwrite(path),
      };
    } on SocketException catch (error) {
      throw GenerationException('Cannot reach $endpoint: ${error.message}');
    } on HandshakeException catch (error) {
      throw GenerationException('Cannot reach $endpoint: ${error.message}');
    } on HttpException catch (error) {
      throw GenerationException('Cannot reach $endpoint: ${error.message}');
    } finally {
      client.close();
    }
  }

  /// Every item of the list at [path], which the answer holds under [key].
  Future<List<Map<String, dynamic>>> all(String path, String key) async {
    final items = <Map<String, dynamic>>[];
    while (true) {
      final page = await get(
        path,
        queries: [
          jsonEncode({
            'method': 'limit',
            'values': [_pageSize],
          }),
          jsonEncode({
            'method': 'offset',
            'values': [items.length],
          }),
        ],
      );
      final next = (page[key] as List<dynamic>).cast<Map<String, dynamic>>();
      items.addAll(next);
      if (next.length < _pageSize) return items;
    }
  }

  /// The full version of the server, such as `2.7.1`.
  ///
  /// Asked without the key: the endpoint is public, and a key without the
  /// `health.read` scope would be refused.
  Future<String> version() async =>
      switch (await get('/health/version', withKey: false)) {
        {'version': final String version} => version,
        _ => throw _notAppwrite('/health/version'),
      };

  /// The databases of the project. The key needs the `databases.read`
  /// scope.
  Future<List<({String id, String name})>> databases() async => [
    for (final database in await all('/tablesdb', 'databases'))
      (id: database[r'$id'] as String, name: database['name'] as String),
  ];

  GenerationException _notAppwrite(String path) => GenerationException(
    '$endpoint answered $path with something that is not what '
    'Appwrite sends. Is `endpoint` the address of its API?',
  );

  static const _pageSize = 100;

  static Object? _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }
}

/// The release line of a server of [version], as `major.minor`. Fails when
/// it is not the one this generator emits code for.
String lineOf(String version) {
  final line = version.split('.').take(2).join('.');
  if (line == appwriteServerVersion) return line;
  throw GenerationException(
    'The server runs Appwrite $version, but this generator emits code for '
    'Appwrite $appwriteServerVersion.x. Use the generator of the $line '
    'line.',
  );
}

/// Reads the schema from an Appwrite server with an API key.
///
/// The key needs the `tables.read` and `columns.read` scopes.
class HttpSchemaSource implements SchemaSource {
  /// Creates an [HttpSchemaSource].
  HttpSchemaSource({
    required this.endpoint,
    required this.project,
    required this.database,
    required this.apiKey,
  });

  /// The API endpoint, such as `https://example.com/v1`.
  final String endpoint;

  /// The project id.
  final String project;

  /// The database id.
  final String database;

  /// The API key.
  final String apiKey;

  /// How long to wait for the answer about missing values in one column.
  static const dataCheckTimeout = Duration(seconds: 15);

  late final _api = AppwriteApi(
    endpoint: endpoint,
    project: project,
    apiKey: apiKey,
  );

  /// [request], or null when the server answers that it has nothing of the
  /// kind [notFound] names.
  Future<T?> _unlessAbsent<T>(
    Future<T> Function() request,
    String notFound,
  ) async {
    try {
      return await request();
    } on ServerRefusal catch (refusal) {
      if (refusal.type == notFound) return null;
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>?> bucket(String bucketId) => _unlessAbsent(
    () => _api.get('/storage/buckets/$bucketId'),
    'storage_bucket_not_found',
  );

  @override
  Future<Map<String, dynamic>?> vectorCollection(
    String databaseId,
    String collectionId,
  ) async {
    try {
      return await _api.get('/vectorsdb/$databaseId/collections/$collectionId');
    } on ServerRefusal catch (refusal) {
      if (const {
        'database_not_found',
        'collection_not_found',
      }.contains(refusal.type)) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>?> table(String tableId) => _unlessAbsent(
    () => _api.get('/tablesdb/$database/tables/$tableId'),
    'table_not_found',
  );

  /// Asks the server to build [index] of the table [tableId] and call it
  /// [key]. The answer comes before it is built: its `status` tells.
  ///
  /// The key needs the `indexes.write` or the `tables.write` scope.
  Future<void> createIndex(
    String tableId,
    String key,
    IndexSchema index, {
    List<int> lengths = const [],
  }) => _api.post('/tablesdb/$database/tables/$tableId/indexes', {
    'key': key,
    'type': index.type,
    'columns': index.columns,
    if (const {IndexSchema.key, IndexSchema.unique}.contains(index.type))
      'orders': index.orders,
    if (lengths.isNotEmpty) 'lengths': lengths,
  });

  /// Deletes the index [key] of the table [tableId].
  Future<void> deleteIndex(String tableId, String key) =>
      _api.delete('/tablesdb/$database/tables/$tableId/indexes/$key');

  @override
  Future<bool?> hasRowsWithout(String tableId, String column) async {
    try {
      final page = await _api
          .get(
            '/tablesdb/$database/tables/$tableId/rows',
            queries: [
              jsonEncode({'method': 'isNull', 'attribute': column}),
              jsonEncode({
                'method': 'select',
                'values': [r'$id'],
              }),
              jsonEncode({
                'method': 'limit',
                'values': [1],
              }),
            ],
          )
          .timeout(dataCheckTimeout);
      return (page['rows'] as List<dynamic>).isNotEmpty;
    } on GenerationException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  /// Whether the table [tableId] has any rows, or null when the server could
  /// not tell.
  Future<bool?> hasRows(String tableId) async {
    try {
      final page = await _api
          .get(
            '/tablesdb/$database/tables/$tableId/rows',
            queries: [
              jsonEncode({
                'method': 'select',
                'values': [r'$id'],
              }),
              jsonEncode({
                'method': 'limit',
                'values': [1],
              }),
            ],
          )
          .timeout(dataCheckTimeout);
      return (page['rows'] as List<dynamic>).isNotEmpty;
    } on GenerationException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  /// The name of the database, or null when the key has no `databases.read`
  /// scope to read it with.
  Future<String?> databaseName() async {
    try {
      return (await _api.get('/tablesdb/$database'))['name'] as String?;
    } on ServerRefusal catch (refusal) {
      if (refusal.isMissingScope) return null;
      rethrow;
    }
  }

  /// Creates the database and calls it [name].
  Future<void> createDatabase(String name) =>
      _api.post('/tablesdb', {'databaseId': database, 'name': name});

  /// Calls the database [name].
  Future<void> renameDatabase(String name) =>
      _api.put('/tablesdb/$database', {'name': name});

  /// Creates a table without columns from [settings], the way the server
  /// takes them.
  Future<void> createTable(Map<String, dynamic> settings) =>
      _api.post('/tablesdb/$database/tables', settings);

  /// Changes the [settings] of the table [tableId]. The others stay.
  Future<void> updateTable(String tableId, Map<String, dynamic> settings) =>
      _api.put('/tablesdb/$database/tables/$tableId', settings);

  /// Creates a column of [type] in the table [tableId].
  Future<void> createColumn(
    String tableId,
    String type,
    Map<String, dynamic> settings,
  ) => _api.post('${_columnsPath(tableId)}/${_columnRoute(type)}', settings);

  /// Changes the column [key] of [type] of the table [tableId].
  Future<void> updateColumn(
    String tableId,
    String type,
    String key,
    Map<String, dynamic> settings,
  ) => _api.patch(
    '${_columnsPath(tableId)}/${_columnRoute(type)}/$key',
    settings,
  );

  /// Deletes the column [key] of the table [tableId] with what is in it.
  Future<void> deleteColumn(String tableId, String key) =>
      _api.delete('${_columnsPath(tableId)}/$key');

  /// The VectorsDB databases of the project.
  Future<List<Map<String, dynamic>>> vectorDatabases() =>
      _api.all('/vectorsdb', 'databases');

  /// The VectorsDB database [id], or null when it is not there.
  Future<Map<String, dynamic>?> vectorDatabase(String id) =>
      _unlessAbsent(() => _api.get('/vectorsdb/$id'), 'database_not_found');

  /// The collections of the VectorsDB database [id].
  Future<List<Map<String, dynamic>>> vectorCollections(String id) =>
      _api.all('/vectorsdb/$id/collections', 'collections');

  /// Creates a VectorsDB database from [settings].
  Future<void> createVectorDatabase(Map<String, dynamic> settings) =>
      _api.post('/vectorsdb', settings);

  /// Sets every one of the [settings] of the VectorsDB database [id].
  Future<void> updateVectorDatabase(
    String id,
    Map<String, dynamic> settings,
  ) => _api.put('/vectorsdb/$id', settings);

  /// Creates a collection from [settings] in the VectorsDB database
  /// [databaseId].
  Future<void> createVectorCollection(
    String databaseId,
    Map<String, dynamic> settings,
  ) => _api.post('/vectorsdb/$databaseId/collections', settings);

  /// Changes the [settings] of a vector collection. The others stay, and so
  /// does the length of its vectors, whatever is said of it.
  Future<void> updateVectorCollection(
    String databaseId,
    String collectionId,
    Map<String, dynamic> settings,
  ) => _api.put('/vectorsdb/$databaseId/collections/$collectionId', settings);

  /// Deletes a vector collection with its documents.
  Future<void> deleteVectorCollection(
    String databaseId,
    String collectionId,
  ) => _api.delete('/vectorsdb/$databaseId/collections/$collectionId');

  /// Asks the server to build [index] of a vector collection and call it
  /// [key]. The answer comes before it is built.
  Future<void> createVectorIndex(
    String databaseId,
    String collectionId,
    String key,
    IndexSchema index,
  ) => _api.post('/vectorsdb/$databaseId/collections/$collectionId/indexes', {
    'key': key,
    'type': index.type,
    'attributes': index.columns,
    if (index.descending.isNotEmpty)
      'orders': [for (final order in index.orders) order.toUpperCase()],
  });

  /// Deletes the index [key] of a vector collection.
  Future<void> deleteVectorIndex(
    String databaseId,
    String collectionId,
    String key,
  ) => _api.delete(
    '/vectorsdb/$databaseId/collections/$collectionId/indexes/$key',
  );

  /// Creates a bucket from [settings].
  Future<void> createBucket(Map<String, dynamic> settings) =>
      _api.post('/storage/buckets', settings);

  /// Sets every one of the [settings] of the bucket [bucketId]. The server
  /// puts a setting that is left out back to what a new bucket has.
  Future<void> updateBucket(String bucketId, Map<String, dynamic> settings) =>
      _api.put('/storage/buckets/$bucketId', settings);

  String _columnsPath(String tableId) =>
      '/tablesdb/$database/tables/$tableId/columns';

  /// What the address of a column of [type] calls it.
  static String _columnRoute(String type) => switch (type) {
    'double' => 'float',
    'linestring' => 'line',
    _ => type,
  };

  @override
  Future<String> version() => _api.version();

  @override
  Future<List<Map<String, dynamic>>> tables() =>
      _api.all('/tablesdb/$database/tables', 'tables');

  @override
  Future<List<Map<String, dynamic>>> buckets() =>
      _api.all('/storage/buckets', 'buckets');

  @override
  Future<List<Map<String, dynamic>>?> columns(String tableId) => _unlessAbsent(
    () => _api.all('/tablesdb/$database/tables/$tableId/columns', 'columns'),
    'table_not_found',
  );
}

/// Which required columns to look for missing values in.
enum DataCheck {
  /// None: there are no rows to look at.
  none,

  /// Columns that became required since the previous snapshot. Without a
  /// previous snapshot nothing is checked.
  changed,

  /// Every required column. One query per column; on a large table without
  /// an index on the column a query scans the whole table.
  all,
}

/// Fields of a column that change without the schema changing.
const _volatile = {r'$createdAt', r'$updatedAt', 'status', 'error'};

/// A snapshot together with what was left out of it: the tables and the
/// buckets of the spec the server does not have, and what to warn about.
typedef PullResult = ({
  Snapshot snapshot,
  List<String> warnings,
  List<String> missingTables,
  List<String> missingBuckets,
  List<String> missingVectors,
});

/// Reads the schema of the tables of every package of [spec] from [source].
///
/// Appwrite does not fill a required column in the rows that existed before
/// the column was added or became required. Such rows do not decode into the
/// model. This never stops the pull: it is reported in the warnings, for the
/// columns selected by [dataCheck] against the [previous] snapshot.
///
/// A table or a bucket of the spec the server does not have is left out of
/// the snapshot and named in the result: what to make of it is up to the
/// caller.
Future<PullResult> pull(
  ProjectSpec spec,
  SchemaSource source, {
  Snapshot? previous,
  DataCheck dataCheck = DataCheck.changed,
}) async {
  final line = lineOf(await source.version());
  final warnings = <String>[];
  final tables = <TableSchema>[];
  final missingTables = <String>[];
  final withoutRowSecurity = <String>{};
  for (final tableId in spec.tableIds) {
    final table = await source.table(tableId);
    final described = table == null ? null : await source.columns(tableId);
    if (table == null || described == null) {
      missingTables.add(tableId);
      continue;
    }
    final columns = <ColumnSchema>[];
    for (final column in described) {
      final status = column['status'];
      if (status != null && status != 'available') {
        warnings.add(
          'Column `$tableId.${column['key']}` is skipped: its status is '
          '`$status`.',
        );
        continue;
      }
      columns.add(
        ColumnSchema({
          for (final MapEntry(:key, :value) in column.entries)
            if (!_volatile.contains(key)) key: value,
        }),
      );
    }
    if (table['rowSecurity'] == false) withoutRowSecurity.add(tableId);
    tables.add(
      TableSchema(
        id: tableId,
        columns: columns,
        indexes: _builtIndexes(tableId, table, warnings),
      ),
    );
    final known = {
      for (final column
          in previous?.tables
                  .where((t) => t.id == tableId)
                  .firstOrNull
                  ?.columns ??
              const <ColumnSchema>[])
        column.key: column,
    };
    for (final column in columns) {
      if (!column.isRequired || dataCheck == DataCheck.none) continue;
      final becameRequired =
          previous != null && !(known[column.key]?.isRequired ?? false);
      if (dataCheck == DataCheck.changed && !becameRequired) continue;
      final name = '`$tableId.${column.key}`';
      switch (await source.hasRowsWithout(tableId, column.key)) {
        case true:
          warnings.add(
            'Column $name is required, but some rows have no value in it. '
            'Those rows will not decode into the model and will be reported '
            'as failures. Fill the column in, or make it optional on the '
            'server.',
          );
        case null:
          warnings.add(
            'Could not check whether every row has a value in the required '
            'column $name.',
          );
        case false:
      }
    }
  }
  // Row permissions are ignored by a table without row security, so a
  // permission policy in the spec would silently do nothing there.
  final withPolicy = {
    for (final package in spec.packages)
      for (final table in package.tables)
        if (table.permissions != null) table.id: table.permissions!.label,
  };
  for (final MapEntry(key: tableId, value: policy) in withPolicy.entries) {
    if (withoutRowSecurity.contains(tableId)) {
      warnings.add(
        'Table `$tableId` has a permission policy in the spec ($policy), '
        'but row security is disabled on the table. The server ignores the '
        'permissions of its rows: only the permissions of the table apply. '
        'Enable row security on the table, or remove the policy.',
      );
    }
  }
  final buckets = <BucketSchema>[];
  final missingBuckets = <String>[];
  for (final bucketId in spec.bucketIds) {
    final raw = await source.bucket(bucketId);
    if (raw == null) {
      missingBuckets.add(bucketId);
      continue;
    }
    final bucket = BucketSchema({
      for (final key in BucketSchema.keys)
        if (raw.containsKey(key)) key: raw[key],
    });
    buckets.add(bucket);
    if (raw['enabled'] == false) {
      warnings.add(
        'Bucket `$bucketId` is disabled on the server: every request to it '
        'fails until it is enabled.',
      );
    }
    final policy = [
      for (final package in spec.packages)
        for (final declared in package.buckets)
          if (declared.id == bucketId && declared.permissions != null)
            declared.permissions!.label,
    ].firstOrNull;
    if (policy != null && !bucket.hasFileSecurity) {
      warnings.add(
        'Bucket `$bucketId` has a permission policy in the spec ($policy), '
        'but file security is disabled on the bucket. The server ignores '
        'the permissions of its files: only the permissions of the bucket '
        'apply. Enable file security on the bucket, or remove the policy.',
      );
    }
  }
  final vectors = <VectorCollectionSchema>[];
  final missingVectors = <String>[];
  for (final (:database, :id) in spec.vectorCollections) {
    final raw = await source.vectorCollection(database, id);
    if (raw == null) {
      missingVectors.add('$database/$id');
      continue;
    }
    vectors.add(
      VectorCollectionSchema({
        for (final key in VectorCollectionSchema.keys)
          if (raw.containsKey(key)) key: raw[key],
        // An old answer may not say which database it is from.
        'databaseId': database,
        'dimension': vectorDimensionOf(raw),
      }),
    );
    if (raw['enabled'] == false) {
      warnings.add(
        'Vector collection `$database/$id` is disabled on the server: only '
        'a key reaches its documents until it is enabled.',
      );
    }
  }
  return (
    snapshot: Snapshot(
      appwrite: line,
      tables: tables,
      buckets: buckets,
      vectors: vectors,
    ),
    warnings: warnings,
    missingTables: missingTables,
    missingBuckets: missingBuckets,
    missingVectors: missingVectors,
  );
}

/// An index of a table as the server describes it: with its name, and with
/// how far its building went.
typedef ServerIndex = ({
  String key,
  String status,
  String error,
  IndexSchema schema,
  List<int> lengths,
});

/// How many numbers a vector of [collection] has, a collection as the server
/// describes it.
///
/// Its `dimension` is whatever an update last said, and an update does not
/// change the vectors: the size of the attribute is the truth.
int vectorDimensionOf(Map<String, dynamic> collection) {
  for (final attribute
      in collection['attributes'] as List<dynamic>? ?? const []) {
    if (attribute case {
      'key': 'embeddings',
      'size': final int size,
    } when size > 0) {
      return size;
    }
  }
  return (collection['dimension'] as num).toInt();
}

/// The indexes of [table], a table or a vector collection as the server
/// describes it.
List<ServerIndex> indexesOf(Map<String, dynamic> table) => [
  for (final index in table['indexes'] as List<dynamic>? ?? const [])
    if (index
        case {
              'key': final String key,
              'type': final String type,
              'columns': final List<dynamic> columns,
            } ||
            {
              'key': final String key,
              'type': final String type,
              'attributes': final List<dynamic> columns,
            })
      (
        key: key,
        status: switch (index['status']) {
          final String status => status,
          _ => 'available',
        },
        error: switch (index['error']) {
          final String error => error,
          _ => '',
        },
        // Zero is no limit. Without any there is nothing to say.
        lengths: switch (index['lengths']) {
          final List<dynamic> lengths
              when lengths.any((length) => length != null && length != 0) =>
            [for (final length in lengths) (length as num? ?? 0).toInt()],
          _ => const [],
        },
        schema: IndexSchema(
          columns.cast(),
          type: type,
          descending: {
            // A search has no direction, whatever the server says.
            if (type != IndexSchema.fulltext)
              for (final (i, order)
                  in (index['orders'] as List<dynamic>? ?? const []).indexed)
                if (i < columns.length && '$order'.toLowerCase() == 'desc')
                  columns[i] as String,
          },
        ),
      ),
];

/// The indexes of [table] the server has built, in an order that does not
/// depend on when an index was made or what it is called: two servers with
/// the same indexes give the same snapshot.
///
/// An index that is not built neither keeps rows apart nor is used by a
/// read, so it is left out and told in [warnings].
List<IndexSchema> _builtIndexes(
  String tableId,
  Map<String, dynamic> table,
  List<String> warnings,
) {
  final found = <String, IndexSchema>{};
  for (final index in indexesOf(table)) {
    if (index.status != 'available') {
      warnings.add(
        'Index `$tableId.${index.key}` is skipped: its status is '
        '`${index.status}`.',
      );
      continue;
    }
    found[jsonEncode(index.schema.toJson())] = index.schema;
  }
  return [for (final key in found.keys.toList()..sort()) found[key]!];
}

/// The ids of the tables and the buckets [source] has and [spec] does not
/// name.
///
/// Only what the spec has some of is asked for. A list the server does not
/// give is an empty one: this is told in passing, and is no reason for a
/// command to fail.
Future<({List<String> tables, List<String> buckets})> outsideOf(
  ProjectSpec spec,
  SchemaSource source,
) async {
  Future<List<String>> others(
    Iterable<String> known,
    Future<List<Map<String, dynamic>>> Function() list,
  ) async {
    if (known.isEmpty) return const [];
    try {
      return [
        for (final item in await list())
          if (item[r'$id'] case final String id when !known.contains(id)) id,
      ];
    } on GenerationException {
      return const [];
    }
  }

  return (
    tables: await others(spec.tableIds, source.tables),
    buckets: await others(spec.bucketIds, source.buckets),
  );
}

/// One difference between the schema of a server and a snapshot.
final class SchemaChange {
  /// Creates a [SchemaChange].
  const SchemaChange(
    this.description, {
    required this.breaksClient,
    this.place = '',
    this.uses,
    this.note,
    this.isUnused = false,
  });

  /// What differs, such as `notes.title: size 64 → 128`.
  final String description;

  /// Whether a client generated from the snapshot can fail against the
  /// server because of it: a read that does not decode, or a write or a
  /// query the server refuses.
  ///
  /// It is `true` for whatever is not known to be harmless. Without the uses
  /// of the packages it is judged by the two schemas alone, and then it is
  /// also `true` for a column no package works with.
  final bool breaksClient;

  /// The part of the schema it is in, such as `notes.title` or
  /// `bucket photos`.
  final String place;

  /// What of the packages it reaches, or null when that is not known. Empty
  /// for a change that reaches none and for one they all survive.
  final List<SchemaUse>? uses;

  /// What the change means, when the description does not say it.
  final String? note;

  /// Whether it would break a client that worked with [place], and no
  /// package does.
  final bool isUnused;

  /// The same change in other words.
  SchemaChange describedAs(String description) => SchemaChange(
    description,
    breaksClient: breaksClient,
    place: place,
    uses: uses,
    note: note,
    isUnused: isUnused,
  );

  @override
  String toString() => description;
}

/// Describes how the schema of a server, [pulled] from it, differs from the
/// [local] snapshot.
///
/// Empty when they are the same. [generated] is what the packages are
/// generated from, when that is more than [local]: what only it has and the
/// server has not is missed by a client all the same.
///
/// With [uses], what the packages do with the schema, a difference breaks a
/// client only when one of them works with what it is in.
List<SchemaChange> diffSnapshots(
  Snapshot local,
  PullResult pulled, {
  Snapshot? generated,
  SchemaUses? uses,
}) {
  final withClient = generated ?? local;
  final server = pulled.snapshot;
  final changes = <SchemaChange>[];
  // [reached] is what of the packages works with the part that changed.
  void add(
    String place,
    String what, {
    required bool breaksClient,
    List<SchemaUse> Function(SchemaUses uses)? reached,
    bool isHarmless = false,
    String? note,
  }) {
    final found =
        uses != null && reached != null && (breaksClient || isHarmless)
        ? reached(uses)
        : const <SchemaUse>[];
    // What a package that does not fit the snapshot uses is not known.
    final isKnown = uses != null && uses.unknown.isEmpty && reached != null;
    changes.add(
      SchemaChange(
        '$place: $what',
        breaksClient: breaksClient && (!isKnown || found.isNotEmpty),
        place: place,
        uses: isKnown || found.isNotEmpty ? found : null,
        note: note,
        isUnused: breaksClient && isKnown && found.isEmpty,
      ),
    );
  }

  if (local.appwrite != server.appwrite) {
    add(
      'Appwrite',
      '${local.appwrite} → ${server.appwrite}',
      breaksClient: true,
    );
  }
  final localTables = {for (final table in local.tables) table.id: table};
  for (final id in pulled.missingTables) {
    localTables.remove(id);
    // A table nothing says anything of has no client yet.
    add(
      id,
      'the table is not on the server',
      breaksClient: withClient.tables.any((table) => table.id == id),
      reached: (uses) => uses.ofTable(id),
    );
  }
  for (final table in server.tables) {
    final known = localTables.remove(table.id);
    if (known == null) {
      // The spec got a table since the snapshot was written: there is no
      // client of it yet to break.
      add(
        table.id,
        'the table is not in the snapshot',
        breaksClient: false,
      );
      continue;
    }
    final before = {for (final c in known.columns) c.key: c};
    final after = {for (final c in table.columns) c.key: c};
    for (final key in after.keys.where((k) => !before.containsKey(k))) {
      // A client that does not know a column leaves it out of what it
      // creates, which the server takes unless the column is required.
      add(
        '${table.id}.$key',
        'on the server, not in the snapshot',
        breaksClient: after[key]!.isRequired,
        reached: (uses) => uses.ofCreating(table.id),
      );
    }
    for (final key in before.keys.where((k) => !after.containsKey(k))) {
      add(
        '${table.id}.$key',
        'in the snapshot, not on the server',
        breaksClient: true,
        reached: (uses) => uses.ofColumn(table.id, key),
      );
    }
    for (final key in after.keys.where(before.containsKey)) {
      final was = before[key]!.raw;
      final now = after[key]!.raw;
      final properties = {...was.keys, ...now.keys}.toList()..sort();
      for (final property in properties) {
        final old = jsonEncode(was[property]);
        final current = jsonEncode(now[property]);
        if (old == current) continue;
        add(
          '${table.id}.$key',
          '$property $old → $current',
          breaksClient: !columnStillFits(
            property,
            was[property],
            now[property],
          ),
          reached: (uses) =>
              uses.ofProperty(table.id, key, property, now[property]),
          note: property == 'elements'
              ? _aboutValues(was[property], now[property])
              : null,
        );
      }
    }
  }
  for (final table in server.tables) {
    final known = local.tables.where((t) => t.id == table.id).firstOrNull;
    if (known == null) continue;
    String identity(IndexSchema index) => jsonEncode(index.toJson());
    final before = {for (final i in known.indexes) identity(i): i};
    final after = {for (final i in table.indexes) identity(i): i};
    for (final MapEntry(:key, value: index) in after.entries) {
      if (before.containsKey(key)) continue;
      // With a unique one another row with the same values is now refused,
      // which every write has a failure for.
      add(
        table.id,
        '$index: on the server, not in the snapshot',
        breaksClient: false,
      );
    }
    for (final MapEntry(:key, value: index) in before.entries) {
      if (after.containsKey(key)) continue;
      add(
        table.id,
        '$index: in the snapshot, not on the server',
        breaksClient: switch (index.type) {
          // A read by these columns may now find one row of several.
          IndexSchema.unique => !table.hasUniqueIndexOn(index.columns),
          // The server refuses a search without it.
          IndexSchema.fulltext => true,
          // The same answers, only slower.
          _ => false,
        },
        reached: (uses) => uses.ofIndex(table.id, index, table),
        isHarmless: index.type == IndexSchema.key,
        note: index.type == IndexSchema.key
            ? 'The answers are the same, only slower.'
            : null,
      );
    }
  }
  for (final id in localTables.keys) {
    add(id, 'the table is no longer in the spec', breaksClient: false);
  }
  final localBuckets = {for (final bucket in local.buckets) bucket.id: bucket};
  for (final id in pulled.missingBuckets) {
    localBuckets.remove(id);
    add(
      'bucket $id',
      'not on the server',
      breaksClient: withClient.buckets.any((bucket) => bucket.id == id),
      reached: (uses) => uses.ofBucket(id),
    );
  }
  for (final bucket in server.buckets) {
    final known = localBuckets.remove(bucket.id);
    if (known == null) {
      add('bucket ${bucket.id}', 'not in the snapshot', breaksClient: false);
      continue;
    }
    final properties = {...known.raw.keys, ...bucket.raw.keys}.toList()..sort();
    for (final property in properties) {
      final old = jsonEncode(known.raw[property]);
      final current = jsonEncode(bucket.raw[property]);
      if (old == current) continue;
      add(
        'bucket ${bucket.id}',
        '$property $old → $current',
        breaksClient: !bucketStillFits(
          property,
          known.raw[property],
          bucket.raw[property],
        ),
        reached: (uses) => uses.ofBucket(bucket.id, property),
      );
    }
  }
  for (final id in localBuckets.keys) {
    add('bucket $id', 'no longer in the spec', breaksClient: false);
  }
  final localVectors = {
    for (final collection in local.vectors) collection.path: collection,
  };
  for (final path in pulled.missingVectors) {
    localVectors.remove(path);
    add(
      'vectors $path',
      'not on the server',
      breaksClient: withClient.vectors.any((one) => one.path == path),
      reached: (uses) => uses.ofVectors(path),
    );
  }
  for (final collection in server.vectors) {
    final known = localVectors.remove(collection.path);
    if (known == null) {
      add(
        'vectors ${collection.path}',
        'not in the snapshot',
        breaksClient: false,
      );
      continue;
    }
    final properties = {
      ...known.raw.keys,
      ...collection.raw.keys,
    }.toList()..sort();
    for (final property in properties) {
      final old = jsonEncode(known.raw[property]);
      final current = jsonEncode(collection.raw[property]);
      if (old == current) continue;
      add(
        'vectors ${collection.path}',
        '$property $old → $current',
        // A vector of another length is refused, both ways. Whether the
        // documents have permissions of their own, or the collection is
        // enabled, is the business of the server.
        breaksClient: property == 'dimension' || property == r'$id',
        reached: (uses) => uses.ofVectors(collection.path),
      );
    }
  }
  for (final path in localVectors.keys) {
    add('vectors $path', 'no longer in the spec', breaksClient: false);
  }
  return changes;
}

/// What the change of the values of an enum from [was] to [now] means for a
/// client that is out already.
String? _aboutValues(Object? was, Object? now) {
  if (was is! List<Object?> || now is! List<Object?>) return null;
  final added = now.where((value) => !was.contains(value)).toList();
  final removed = was.where((value) => !now.contains(value)).toList();
  if (added.isEmpty && removed.isEmpty) {
    return 'The same values in another order.';
  }
  String listed(List<Object?> values) =>
      values.map((value) => '`$value`').join(', ');
  final them = removed.length == 1 ? 'it' : 'them';
  final gone =
      'The server takes no ${listed(removed)} any more; rows with $them are '
      'still read.';
  return [
    if (removed.isNotEmpty) gone,
    if (added.isNotEmpty)
      'A client generated before reads ${listed(added)} as an unknown value.',
    if (added.isNotEmpty && removed.isNotEmpty)
      'If this is a new name of a value, the rows keep the old one.',
  ].join(' ');
}

/// The types of a column a generated model holds in the same Dart type and
/// sends the same way: a change inside one of the sets shows to no client.
const _interchangeableTypes = [
  {'varchar', 'text', 'mediumtext', 'longtext', 'string'},
  {'integer', 'bigint'},
];

/// Whether a client generated when [property] of a column was [was] still
/// reads and writes the column now that it is [now].
///
/// Only what is known to be harmless is: a property this does not name
/// counts as breaking.
bool columnStillFits(String property, Object? was, Object? now) =>
    switch ((property, was, now)) {
      // What the column is for, in words.
      ('description', _, _) => true,
      // A column that lost its default holds nothing in the rows made
      // without a value, where the model has a field that cannot be empty.
      // Another default, or a first one, changes no type.
      ('default', _, final now) => now != null,
      ('type', final String was, final String now) => _interchangeableTypes.any(
        (types) => types.contains(was) && types.contains(now),
      ),
      // More values of an enum: a read keeps one it does not know apart, and
      // every value a write can send is still allowed.
      ('elements', final List<Object?> was, final List<Object?> now) =>
        was.every(now.contains),
      // More room: whatever fitted still fits.
      ('size', final num was, final num now) => now >= was,
      ('min', final num was, final num now) => now <= was,
      ('max', final num was, final num now) => now >= was,
      // The text is no longer checked for being an email or an address.
      ('format', _, null) => true,
      // How the server keeps the value, and what it does to the rows of the
      // other table: neither is read or sent.
      ('encrypt', _, false) => true,
      ('onDelete' || 'twoWay' || 'twoWayKey', _, _) => true,
      _ => false,
    };

/// The same as [columnStillFits] for a property of a bucket.
bool bucketStillFits(String property, Object? was, Object? now) =>
    switch ((property, was, now)) {
      // How the server keeps a file does not show to a client.
      ('antivirus' || 'compression' || 'encryption', _, _) => true,
      // No limit is written as zero.
      ('maximumFileSize', final num was, final num now) =>
        now == 0 || (was != 0 && now >= was),
      // An empty list allows every extension.
      ('allowedFileExtensions', _, final List<Object?> now) when now.isEmpty =>
        true,
      (
        'allowedFileExtensions',
        final List<Object?> was,
        final List<Object?> now,
      ) =>
        was.isNotEmpty && _lowerCased(was).every(_lowerCased(now).contains),
      // Turned on: what worked before still does. With file security on,
      // the permissions of the bucket still let in whoever they let in.
      ('enabled' || 'transformations' || 'fileSecurity', _, true) => true,
      _ => false,
    };

/// [extensions] the way the server compares them.
Set<String> _lowerCased(List<Object?> extensions) => {
  for (final extension in extensions) '$extension'.toLowerCase(),
};

/// The source that reads the schema of [environment].
HttpSchemaSource sourceFor(
  ServerEnvironment environment, {
  String purpose = 'read the schema from the server',
  String scopes = 'tables.read and columns.read',
}) {
  final (:server, :database) = environment.schemaAccess(
    purpose: purpose,
    scopes: scopes,
  );
  return HttpSchemaSource(
    endpoint: server.endpoint,
    project: server.project,
    database: database,
    apiKey: server.apiKey,
  );
}
