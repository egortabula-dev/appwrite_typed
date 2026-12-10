import 'dart:convert';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:source_span/source_span.dart';

/// One column of a table, as Appwrite describes it.
class ColumnSchema {
  /// Creates a [ColumnSchema] from the server representation.
  const ColumnSchema(this.raw);

  /// The column as returned by the server.
  final Map<String, dynamic> raw;

  /// The column key.
  String get key => raw['key'] as String;

  /// The base type: `varchar`, `integer`, `relationship` and so on.
  String get type => raw['type'] as String;

  /// The string format: `email`, `url`, `ip` or `enum`.
  String? get format => raw['format'] as String?;

  /// Whether a value is required.
  bool get isRequired => raw['required'] as bool? ?? false;

  /// Whether the column holds a list of values.
  bool get isArray => raw['array'] as bool? ?? false;

  /// The default value, if any.
  Object? get defaultValue => raw['default'];

  /// The allowed values of an enum column.
  List<String> get elements =>
      (raw['elements'] as List<dynamic>? ?? const []).cast<String>();

  /// The maximum length of a text column.
  int? get size => raw['size'] as int?;

  /// The lower bound of a numeric column.
  num? get min => raw['min'] as num?;

  /// The upper bound of a numeric column.
  num? get max => raw['max'] as num?;

  /// The id of the table a relationship points at.
  String? get relatedTable => raw['relatedTable'] as String?;

  /// `oneToOne`, `oneToMany`, `manyToOne` or `manyToMany`, named from the
  /// parent side of the relationship.
  String? get relationType => raw['relationType'] as String?;

  /// Whether the related table has a column for the relationship too.
  bool get isTwoWay => raw['twoWay'] as bool? ?? false;

  /// The key of the column of the related table that is the other side of
  /// a two-way relationship.
  String? get twoWayKey => raw['twoWayKey'] as String?;

  /// `parent` or `child`: which side of the relationship this column is.
  String get side => raw['side'] as String? ?? 'parent';

  /// Whether this side of a relationship holds many related rows.
  ///
  /// The type is named from the parent side, so the child side of a
  /// one-to-many relationship holds one row, and the child side of a
  /// many-to-one relationship holds many.
  bool get isToMany => switch (relationType) {
    'manyToMany' => true,
    'oneToMany' => side == 'parent',
    'manyToOne' => side == 'child',
    _ => false,
  };

  /// The description entered in the console.
  String get description => raw['description'] as String? ?? '';
}

/// One index of a table.
final class IndexSchema {
  /// Creates an [IndexSchema].
  const IndexSchema(
    this.columns, {
    this.type = key,
    this.descending = const {},
  });

  /// The type of an index that makes reads by its columns fast.
  static const key = 'key';

  /// The type of an index that also keeps the rows apart.
  static const unique = 'unique';

  /// The type of an index a search needs.
  static const fulltext = 'fulltext';

  /// The keys of the columns, in the order of the index.
  final List<String> columns;

  /// [key], [unique], [fulltext], or another one the server knows.
  final String type;

  /// The ones of [columns] kept from the largest value to the smallest.
  final Set<String> descending;

  /// The index as the snapshot holds it: the same for the same index,
  /// whatever it is called.
  Map<String, dynamic> toJson() => {
    'columns': columns,
    if (descending.isNotEmpty) 'orders': orders,
    'type': type,
  };

  /// The direction of each of [columns], as the server takes it.
  List<String> get orders => [
    for (final column in columns)
      if (descending.contains(column)) 'desc' else 'asc',
  ];

  /// `unique index on userId, kind`.
  @override
  String toString() => [
    if (type != key) '$type ',
    'index on ',
    [
      for (final column in columns)
        if (descending.contains(column)) '$column desc' else column,
    ].join(', '),
  ].join();
}

/// One table of the snapshot.
class TableSchema {
  /// Creates a [TableSchema].
  const TableSchema({
    required this.id,
    required this.columns,
    this.indexes = const [],
  });

  /// The table id.
  final String id;

  /// The columns, in server order.
  final List<ColumnSchema> columns;

  /// The indexes the server has built, besides the ones it makes for every
  /// table by itself.
  final List<IndexSchema> indexes;

  /// The unique ones of [indexes].
  Iterable<IndexSchema> get uniqueIndexes =>
      indexes.where((index) => index.type == IndexSchema.unique);

  /// Whether a unique index is on exactly the columns with [keys], in any
  /// order: at most one row has the same values in all of them.
  bool hasUniqueIndexOn(Iterable<String> keys) {
    final wanted = keys.toSet();
    return uniqueIndexes.any(
      (index) =>
          index.columns.length == wanted.length &&
          wanted.containsAll(index.columns),
    );
  }

  /// Whether the server takes a search in the column [key].
  bool isSearchable(String key) => indexes.any(
    (index) =>
        index.type == IndexSchema.fulltext &&
        index.columns.length == 1 &&
        index.columns.single == key,
  );
}

/// The settings of one storage bucket of the snapshot.
class BucketSchema {
  /// Wraps the JSON of the bucket.
  const BucketSchema(this.raw);

  /// The settings of a bucket that the generated code depends on.
  static const keys = [
    r'$id',
    'allowedFileExtensions',
    'antivirus',
    'compression',
    'enabled',
    'encryption',
    'fileSecurity',
    'maximumFileSize',
    'transformations',
  ];

  /// The bucket JSON, limited to [keys].
  final Map<String, dynamic> raw;

  /// The bucket id.
  String get id => raw[r'$id'] as String;

  /// The largest file the bucket accepts, in bytes.
  int? get maximumFileSize => (raw['maximumFileSize'] as num?)?.toInt();

  /// The extensions the bucket accepts, lower case; empty when any will do.
  List<String> get allowedFileExtensions => [
    for (final extension
        in raw['allowedFileExtensions'] as List<dynamic>? ?? const [])
      '$extension'.toLowerCase(),
  ];

  /// Whether files have permissions of their own.
  bool get hasFileSecurity => raw['fileSecurity'] as bool? ?? false;

  /// Whether the bucket renders previews of images.
  bool get hasTransformations => raw['transformations'] as bool? ?? true;
}

/// The settings of one collection of VectorsDB of the snapshot.
class VectorCollectionSchema {
  /// Wraps the JSON of the collection.
  const VectorCollectionSchema(this.raw);

  /// The settings of a collection that the generated code depends on.
  static const keys = [
    r'$id',
    'databaseId',
    'dimension',
    'documentSecurity',
    'enabled',
  ];

  /// The collection JSON, limited to [keys].
  final Map<String, dynamic> raw;

  /// The collection id.
  String get id => raw[r'$id'] as String;

  /// The id of its database.
  String get database => raw['databaseId'] as String;

  /// The number of values in a vector of the collection.
  int get dimension => (raw['dimension'] as num).toInt();

  /// `database/id`, what names the collection in messages.
  String get path => '$database/$id';
}

/// The schema of the tables a spec refers to, as last pulled from the server.
///
/// It holds the schema and nothing about the server it came from: the same
/// schema pulled from another server is the same snapshot. A file written
/// before this was so names a database; that is read past.
class Snapshot {
  /// Creates a [Snapshot].
  const Snapshot({
    required this.appwrite,
    required this.tables,
    this.buckets = const [],
    this.vectors = const [],
  });

  /// Parses the snapshot file.
  ///
  /// The file is written by `pull`, but it lives in the repository, where a
  /// merge or a hand can damage it: what is not a snapshot is said to be so.
  factory Snapshot.fromJson(String source) {
    const invalid = GenerationException(
      'The schema snapshot is not one the generator wrote: it may have been '
      'edited or left with the marks of a merge. Pull the schema again.',
    );
    final Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException {
      throw invalid;
    }
    if (json
        case final Map<String, dynamic> snapshot &&
            {
              'appwrite': final String appwrite,
              'tables': final List<dynamic> tables,
            }) {
      return Snapshot(
        appwrite: appwrite,
        tables: [
          for (final table in tables)
            switch (table) {
              final Map<String, dynamic> table &&
                  {
                    r'$id': final String id,
                    'columns': final List<dynamic> columns,
                  } =>
                TableSchema(
                  id: id,
                  columns: [
                    for (final column in columns)
                      switch (column) {
                        final Map<String, dynamic> column &&
                            {'key': String _, 'type': String _} =>
                          ColumnSchema(column),
                        _ => throw invalid,
                      },
                  ],
                  indexes: switch (table['indexes']) {
                    null => const [],
                    final List<dynamic> indexes => [
                      for (final index in indexes)
                        switch (index) {
                          {
                            'type': final String type,
                            'columns': final List<dynamic> keys,
                          }
                              when keys.every((key) => key is String) =>
                            IndexSchema(
                              keys.cast(),
                              type: type,
                              descending: switch (index['orders']) {
                                null => const {},
                                final List<dynamic> orders
                                    when orders.length == keys.length =>
                                  {
                                    for (final (i, order) in orders.indexed)
                                      if (order == 'desc') keys[i] as String,
                                  },
                                _ => throw invalid,
                              },
                            ),
                          _ => throw invalid,
                        },
                    ],
                    _ => throw invalid,
                  },
                ),
              _ => throw invalid,
            },
        ],
        buckets: switch (snapshot['buckets']) {
          null => const [],
          final List<dynamic> buckets => [
            for (final bucket in buckets)
              switch (bucket) {
                final Map<String, dynamic> bucket && {r'$id': String _} =>
                  BucketSchema(bucket),
                _ => throw invalid,
              },
          ],
          _ => throw invalid,
        },
        vectors: switch (snapshot['vectors']) {
          null => const [],
          final List<dynamic> collections => [
            for (final collection in collections)
              switch (collection) {
                final Map<String, dynamic> collection &&
                    {
                      r'$id': String _,
                      'databaseId': String _,
                      'dimension': num _,
                    } =>
                  VectorCollectionSchema(collection),
                _ => throw invalid,
              },
          ],
          _ => throw invalid,
        },
      );
    }
    throw invalid;
  }

  /// The Appwrite release line of the server, as `major.minor`.
  final String appwrite;

  /// The tables.
  final List<TableSchema> tables;

  /// The storage buckets.
  final List<BucketSchema> buckets;

  /// The collections of VectorsDB.
  final List<VectorCollectionSchema> vectors;

  /// The snapshot file content: stable key order, so that diffs are readable.
  String toJson() {
    final json = const JsonEncoder.withIndent('  ').convert({
      'appwrite': appwrite,
      'tables': [
        for (final table in tables)
          {
            r'$id': table.id,
            'columns': [
              for (final column in table.columns)
                {
                  for (final key in column.raw.keys.toList()..sort())
                    key: column.raw[key],
                },
            ],
            // Left out when there are none, as the buckets are.
            if (table.indexes.isNotEmpty)
              'indexes': [for (final index in table.indexes) index.toJson()],
          },
      ],
      // Left out when there are none, so that a spec without buckets keeps
      // the snapshot it had.
      if (buckets.isNotEmpty)
        'buckets': [
          for (final bucket in buckets)
            {
              for (final key in bucket.raw.keys.toList()..sort())
                key: bucket.raw[key],
            },
        ],
      if (vectors.isNotEmpty)
        'vectors': [
          for (final collection in vectors)
            {
              for (final key in collection.raw.keys.toList()..sort())
                key: collection.raw[key],
            },
        ],
    });
    return '$json\n';
  }

  /// The bucket with [id].
  BucketSchema bucket(String id, {SourceSpan? at}) => buckets.firstWhere(
    (bucket) => bucket.id == id,
    orElse: () => throw GenerationException(
      'Bucket `$id` is in the spec but not in the schema snapshot. '
      'Pull the schema again.',
      span: at,
    ),
  );

  /// The collection of VectorsDB [id] of the database [database].
  VectorCollectionSchema vectorCollection(
    String database,
    String id, {
    SourceSpan? at,
  }) => vectors.firstWhere(
    (collection) => collection.database == database && collection.id == id,
    orElse: () => throw GenerationException(
      'Vector collection `$database/$id` is in the spec but not in the '
      'schema snapshot. Pull the schema again.',
      span: at,
    ),
  );

  /// The table with [id].
  TableSchema table(String id, {SourceSpan? at}) => tables.firstWhere(
    (table) => table.id == id,
    orElse: () => throw GenerationException(
      'Table `$id` is in the spec but not in the schema snapshot. '
      'Pull the schema again.',
      span: at,
    ),
  );
}
