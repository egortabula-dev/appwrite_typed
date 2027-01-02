import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/src/column_shape.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:path/path.dart' as p;

/// Reads the schema from the file the Appwrite CLI keeps a project in:
/// `appwrite.config.json`, or `appwrite.json` of an older one.
///
/// The file is what `appwrite pull` wrote of the server, or what `appwrite
/// push` is going to bring to it. It does not say which Appwrite the server
/// runs, and has neither the descriptions of columns nor whether a bucket
/// renders previews.
final class ConfigSchemaSource implements SchemaSource {
  ConfigSchemaSource._(this.path, this._root, this._database);

  /// Reads the file at [path], with the files its `includes` name.
  ///
  /// The tables are the ones of [database]. Without it they are the ones of
  /// the only database that has tables in the file.
  factory ConfigSchemaSource.read(String path, {String? database}) {
    final root = switch (_decode(path, path)) {
      final Map<String, dynamic> root => root,
      _ => throw GenerationException('$path is not a JSON object.'),
    };
    final includes = switch (root['includes']) {
      null => const <String, dynamic>{},
      final Map<String, dynamic> includes => includes,
      _ => throw GenerationException('$path: `includes` is not a mapping.'),
    };
    return ConfigSchemaSource._(path, {
      ...root,
      for (final key in const ['tablesDB', 'tables', 'collections', 'buckets'])
        if (includes[key] case final String include when include.isNotEmpty)
          key: _decode(
            p.join(p.dirname(path), include),
            '$include, which `includes` of $path names,',
          ),
    }, database);
  }

  /// The path of the file, as it was given.
  final String path;

  final Map<String, dynamic> _root;
  final String? _database;

  static Object? _decode(String path, String name) {
    final file = File(path);
    if (!file.existsSync()) throw GenerationException('There is no $name.');
    try {
      return jsonDecode(file.readAsStringSync());
    } on FormatException catch (error) {
      throw GenerationException('$name is not JSON: ${error.message}');
    } on FileSystemException catch (error) {
      throw GenerationException('Cannot read $name: ${error.message}');
    }
  }

  /// The entries the file has under [key], each with an id.
  List<Map<String, dynamic>> _entries(String key) => [
    for (final entry in _list(_root, key, 'the file'))
      if (entry case {r'$id': String _})
        entry
      else
        throw _invalid('an entry of `$key` has no `\$id`'),
  ];

  /// The mappings [holder] has under [key]; none when it has no [key].
  List<Map<String, dynamic>> _list(
    Map<String, dynamic> holder,
    String key,
    String where,
  ) => switch (holder[key]) {
    null => const [],
    final List<dynamic> items
        when items.every((item) => item is Map<String, dynamic>) =>
      items.cast(),
    _ => throw _invalid('`$key` of $where is not a list of mappings'),
  };

  GenerationException _invalid(String what) =>
      GenerationException('$path: $what.');

  late final List<Map<String, dynamic>> _tables = () {
    final all = _entries('tables');
    final databases = {for (final table in all) '${table['databaseId']}'};
    final known = {
      for (final database in _entries('tablesDB')) '${database[r'$id']}',
      ...databases,
    };
    final database = _database;
    if (database == null && databases.length > 1) {
      throw _invalid(
        'it has tables of several databases: ${databases.join(', ')}. Say '
        'which one in `database` of the spec, or in APPWRITE_DATABASE',
      );
    }
    if (database != null && known.isNotEmpty && !known.contains(database)) {
      throw _invalid(
        'it does not have the database `$database` of the spec. It has: '
        '${known.join(', ')}',
      );
    }
    return [
      for (final table in all)
        if (database == null || table['databaseId'] == database)
          _asOnServer(table),
    ];
  }();

  late final List<Map<String, dynamic>> _buckets = _entries('buckets');

  /// Why the file may lack [tables] or [vectors] of the spec, when there is
  /// something to say.
  String? whyMissing({
    required List<String> tables,
    required List<String> vectors,
  }) {
    final collections = {
      for (final collection in _entries('collections')) collection[r'$id'],
    };
    final why = StringBuffer();
    if (tables.any(collections.contains)) {
      why.write(
        'The file has `collections`, of the old Databases API: `appwrite pull '
        'tables` writes the `tables` awgen reads. ',
      );
    }
    if (vectors.isNotEmpty) {
      why.write(
        'The Appwrite CLI does not keep vector collections: describe them in '
        'the `schema` of the spec, or pull from the server.',
      );
    }
    return why.isEmpty ? null : '$why'.trim();
  }

  /// [table] with its columns written the way the server writes them.
  Map<String, dynamic> _asOnServer(Map<String, dynamic> table) {
    final id = table[r'$id'] as String;
    for (final index in _list(table, 'indexes', 'the table `$id`')) {
      if (index case {
        'key': String _,
        'type': String _,
        'columns': final List<dynamic> columns,
      } when columns.every((column) => column is String)) {
        if (index['orders'] is List<dynamic>?) continue;
      }
      throw _invalid('an index of the table `$id` is not one the CLI writes');
    }
    return {
      ...table,
      'columns': [
        for (final column in _list(table, 'columns', 'the table `$id`'))
          _columnOf(id, column),
      ],
    };
  }

  Map<String, dynamic> _columnOf(String table, Map<String, dynamic> column) {
    final key = column['key'];
    final isValid =
        key is String &&
        column['type'] is String &&
        column['format'] is String? &&
        column['required'] is bool? &&
        column['array'] is bool? &&
        column['size'] is int? &&
        column['min'] is num? &&
        column['max'] is num? &&
        column['description'] is String? &&
        column['relatedTable'] is String? &&
        column['relationType'] is String? &&
        column['twoWay'] is bool? &&
        column['twoWayKey'] is String? &&
        column['onDelete'] is String? &&
        column['side'] is String? &&
        switch (column['elements']) {
          null => true,
          final List<dynamic> elements => elements.every(
            (one) => one is String,
          ),
          _ => false,
        };
    if (!isValid) {
      throw _invalid(
        'the column `$table.${key ?? '?'}` is not one the CLI writes',
      );
    }
    if (column['type'] == ColumnShape.relationship &&
        (column['relatedTable'] == null || column['relationType'] == null)) {
      throw _invalid(
        'the relationship `$table.$key` needs `relatedTable` and '
        '`relationType`',
      );
    }
    // The shape puts right what the file writes in its own way: a key that
    // is left out, and the limits of a number an older CLI rounded.
    final written = ColumnShape.of(ColumnSchema(column)).toSchema(key).raw;
    return {
      for (final MapEntry(key: name, :value) in written.entries)
        // Without a word in the file it is not known, rather than empty.
        if (name != 'description' || column.containsKey(name)) name: value,
    };
  }

  /// The one this generator emits code for: the file does not say.
  @override
  Future<String> version() async => appwriteServerVersion;

  @override
  Future<Map<String, dynamic>?> table(String tableId) async =>
      _tables.where((table) => table[r'$id'] == tableId).firstOrNull;

  @override
  Future<List<Map<String, dynamic>>?> columns(String tableId) async =>
      ((await table(tableId))?['columns'] as List<dynamic>?)?.cast();

  @override
  Future<List<Map<String, dynamic>>> tables() async => _tables;

  @override
  Future<List<Map<String, dynamic>>> buckets() async => _buckets;

  @override
  Future<Map<String, dynamic>?> bucket(String bucketId) async =>
      _buckets.where((bucket) => bucket[r'$id'] == bucketId).firstOrNull;

  @override
  Future<Map<String, dynamic>?> vectorCollection(
    String databaseId,
    String collectionId,
  ) async => null;

  @override
  Future<bool?> hasRowsWithout(String tableId, String column) async => null;
}

/// [snapshot] written so that it can be compared with [file], a snapshot of
/// what the file of the Appwrite CLI has: each column the way
/// [ConfigSchemaSource] writes it, and without what the file does not say.
Snapshot comparableWith(Snapshot file, Snapshot snapshot) {
  final tables = {for (final table in file.tables) table.id: table};
  final buckets = {for (final bucket in file.buckets) bucket.id: bucket};
  return Snapshot(
    appwrite: snapshot.appwrite,
    vectors: snapshot.vectors,
    tables: [
      for (final table in snapshot.tables)
        TableSchema(
          id: table.id,
          indexes: table.indexes,
          columns: [
            for (final column in table.columns)
              _comparable(
                column,
                tables[table.id]?.columns
                    .where((one) => one.key == column.key)
                    .firstOrNull,
              ),
          ],
        ),
    ],
    buckets: [
      for (final bucket in snapshot.buckets)
        BucketSchema({
          for (final MapEntry(:key, :value) in bucket.raw.entries)
            if (buckets[bucket.id]?.raw.containsKey(key) ?? true) key: value,
        }),
    ],
  );
}

ColumnSchema _comparable(ColumnSchema column, ColumnSchema? inFile) =>
    ColumnSchema({
      for (final MapEntry(:key, :value) in ColumnShape.of(
        column,
      ).toSchema(column.key).raw.entries)
        if (key != 'description' || (inFile?.raw.containsKey(key) ?? true))
          key: value,
    });
