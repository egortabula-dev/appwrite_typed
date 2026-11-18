import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// Where the schema comes from. Implemented over HTTP and faked in tests.
abstract interface class SchemaSource {
  /// The full version of the server, such as `2.7.1`.
  Future<String> version();

  /// The columns of the table with [tableId], as the server describes them.
  Future<List<Map<String, dynamic>>> columns(String tableId);

  /// Whether row security is enabled on the table, or null when the server
  /// could not tell.
  Future<bool?> hasRowSecurity(String tableId);

  /// The settings of the storage bucket [bucketId], as the server sends
  /// them.
  Future<Map<String, dynamic>> bucket(String bucketId);

  /// Whether some row of the table has no value in [column].
  ///
  /// Null when the server could not tell: the table is too large to answer
  /// in time, or the key may not read rows.
  Future<bool?> hasRowsWithout(String tableId, String column);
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

  static const _pageSize = 100;

  Future<Map<String, dynamic>> _get(
    String path, {
    List<String> queries = const [],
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
      final request = await client.getUrl(uri);
      request.headers
        ..set('X-Appwrite-Project', project)
        ..set('X-Appwrite-Response-Format', '$appwriteServerVersion.0');
      if (withKey) request.headers.set('X-Appwrite-Key', apiKey);
      final response = await request.close();
      final body = await utf8.decodeStream(response);
      if (response.statusCode != 200) {
        final message = switch (_tryDecode(body)) {
          {'message': final String message} => message,
          _ => body,
        };
        throw GenerationException(
          'The server answered ${response.statusCode} for $path: $message',
        );
      }
      return jsonDecode(body) as Map<String, dynamic>;
    } on SocketException catch (error) {
      throw GenerationException('Cannot reach $endpoint: ${error.message}');
    } on HandshakeException catch (error) {
      throw GenerationException('Cannot reach $endpoint: ${error.message}');
    } finally {
      client.close();
    }
  }

  @override
  Future<Map<String, dynamic>> bucket(String bucketId) =>
      _get('/storage/buckets/$bucketId');

  @override
  Future<bool?> hasRowSecurity(String tableId) async {
    try {
      final table = await _get('/tablesdb/$database/tables/$tableId');
      return table['rowSecurity'] as bool?;
    } on GenerationException {
      return null;
    }
  }

  @override
  Future<bool?> hasRowsWithout(String tableId, String column) async {
    try {
      final page = await _get(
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
      ).timeout(dataCheckTimeout);
      return (page['rows'] as List<dynamic>).isNotEmpty;
    } on GenerationException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  static Object? _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  /// Asked without the key: the endpoint is public, and a key without the
  /// `health.read` scope would be refused.
  @override
  Future<String> version() async =>
      (await _get('/health/version', withKey: false))['version'] as String;

  @override
  Future<List<Map<String, dynamic>>> columns(String tableId) async {
    final all = <Map<String, dynamic>>[];
    while (true) {
      final page = await _get(
        '/tablesdb/$database/tables/$tableId/columns',
        queries: [
          jsonEncode({
            'method': 'limit',
            'values': [_pageSize],
          }),
          jsonEncode({
            'method': 'offset',
            'values': [all.length],
          }),
        ],
      );
      final columns = (page['columns'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      all.addAll(columns);
      if (columns.length < _pageSize) return all;
    }
  }
}

/// Which required columns to look for missing values in.
enum DataCheck {
  /// Columns that became required since the previous snapshot. Without a
  /// previous snapshot nothing is checked.
  changed,

  /// Every required column. One query per column; on a large table without
  /// an index on the column a query scans the whole table.
  all,
}

/// Fields of a column that change without the schema changing.
const _volatile = {r'$createdAt', r'$updatedAt', 'status', 'error'};

/// A snapshot together with what was left out of it.
typedef PullResult = ({Snapshot snapshot, List<String> warnings});

/// Reads the schema of the tables of every package of [spec] from [source].
///
/// Appwrite does not fill a required column in the rows that existed before
/// the column was added or became required. Such rows do not decode into the
/// model. This never stops the pull: it is reported in the warnings, for the
/// columns selected by [dataCheck] against the [previous] snapshot.
Future<PullResult> pull(
  ProjectSpec spec,
  SchemaSource source, {
  Snapshot? previous,
  DataCheck dataCheck = DataCheck.changed,
}) async {
  final version = await source.version();
  final line = version.split('.').take(2).join('.');
  if (line != appwriteServerVersion) {
    throw GenerationException(
      'The server runs Appwrite $version, but this generator emits code for '
      'Appwrite $appwriteServerVersion.x. Use the generator of the $line '
      'line.',
    );
  }
  final warnings = <String>[];
  final tables = <TableSchema>[];
  for (final tableId in spec.tableIds) {
    final columns = <ColumnSchema>[];
    for (final column in await source.columns(tableId)) {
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
    tables.add(TableSchema(id: tableId, columns: columns));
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
      if (!column.isRequired) continue;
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
    if (await source.hasRowSecurity(tableId) == false) {
      warnings.add(
        'Table `$tableId` has a permission policy in the spec ($policy), '
        'but row security is disabled on the table. The server ignores the '
        'permissions of its rows: only the permissions of the table apply. '
        'Enable row security on the table, or remove the policy.',
      );
    }
  }
  final buckets = <BucketSchema>[];
  for (final bucketId in spec.bucketIds) {
    final raw = await source.bucket(bucketId);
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
  return (
    snapshot: Snapshot(
      appwrite: line,
      databaseId: spec.database!,
      tables: tables,
      buckets: buckets,
    ),
    warnings: warnings,
  );
}

/// Describes how [server] differs from the [local] snapshot.
///
/// Empty when they are the same.
List<String> diffSnapshots(Snapshot local, Snapshot server) {
  final changes = <String>[];
  if (local.appwrite != server.appwrite) {
    changes.add('Appwrite: ${local.appwrite} → ${server.appwrite}');
  }
  final localTables = {for (final table in local.tables) table.id: table};
  for (final table in server.tables) {
    final known = localTables.remove(table.id);
    if (known == null) {
      changes.add('${table.id}: the table is not in the snapshot');
      continue;
    }
    final before = {for (final c in known.columns) c.key: c.raw};
    final after = {for (final c in table.columns) c.key: c.raw};
    for (final key in after.keys.where((k) => !before.containsKey(k))) {
      changes.add('${table.id}.$key: added on the server');
    }
    for (final key in before.keys.where((k) => !after.containsKey(k))) {
      changes.add('${table.id}.$key: removed on the server');
    }
    for (final key in after.keys.where(before.containsKey)) {
      final properties = {...before[key]!.keys, ...after[key]!.keys}.toList()
        ..sort();
      for (final property in properties) {
        final was = jsonEncode(before[key]![property]);
        final now = jsonEncode(after[key]![property]);
        if (was != now) changes.add('${table.id}.$key: $property $was → $now');
      }
    }
  }
  for (final id in localTables.keys) {
    changes.add('$id: the table is no longer in the spec');
  }
  final localBuckets = {for (final bucket in local.buckets) bucket.id: bucket};
  for (final bucket in server.buckets) {
    final known = localBuckets.remove(bucket.id);
    if (known == null) {
      changes.add('bucket ${bucket.id}: not in the snapshot');
      continue;
    }
    final properties = {...known.raw.keys, ...bucket.raw.keys}.toList()..sort();
    for (final property in properties) {
      final was = jsonEncode(known.raw[property]);
      final now = jsonEncode(bucket.raw[property]);
      if (was != now) {
        changes.add('bucket ${bucket.id}: $property $was → $now');
      }
    }
  }
  for (final id in localBuckets.keys) {
    changes.add('bucket $id: no longer in the spec');
  }
  return changes;
}

/// The source described by [spec], with the key from the environment.
SchemaSource sourceFor(
  ProjectSpec spec,
  Map<String, String> environment,
) {
  final endpoint = spec.endpoint ?? environment['APPWRITE_ENDPOINT'];
  final project = spec.project ?? environment['APPWRITE_PROJECT'];
  final missing = [
    if (endpoint == null) 'endpoint (or APPWRITE_ENDPOINT)',
    if (project == null) 'project (or APPWRITE_PROJECT)',
    if (spec.database == null) 'database',
  ];
  if (missing.isNotEmpty) {
    throw GenerationException(
      'To read the schema from the server the spec needs: '
      '${missing.join(', ')}.',
    );
  }
  final apiKey = environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    throw const GenerationException(
      'Set the APPWRITE_API_KEY environment variable to an API key with the '
      'tables.read and columns.read scopes.',
    );
  }
  return HttpSchemaSource(
    endpoint: endpoint!,
    project: project!,
    database: spec.database!,
    apiKey: apiKey,
  );
}
