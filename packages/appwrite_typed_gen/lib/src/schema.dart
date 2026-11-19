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

/// One table of the snapshot.
class TableSchema {
  /// Creates a [TableSchema].
  const TableSchema({required this.id, required this.columns});

  /// The table id.
  final String id;

  /// The columns, in server order.
  final List<ColumnSchema> columns;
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

/// The schema of the tables a spec refers to, as last pulled from the server.
class Snapshot {
  /// Creates a [Snapshot].
  const Snapshot({
    required this.appwrite,
    required this.databaseId,
    required this.tables,
    this.buckets = const [],
  });

  /// Parses the snapshot file.
  factory Snapshot.fromJson(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    return Snapshot(
      appwrite: json['appwrite'] as String,
      databaseId: json['databaseId'] as String,
      tables: [
        for (final table
            in (json['tables'] as List<dynamic>).cast<Map<String, dynamic>>())
          TableSchema(
            id: table[r'$id'] as String,
            columns: [
              for (final column
                  in (table['columns'] as List<dynamic>)
                      .cast<Map<String, dynamic>>())
                ColumnSchema(column),
            ],
          ),
      ],
      buckets: [
        for (final bucket
            in (json['buckets'] as List<dynamic>? ?? const [])
                .cast<Map<String, dynamic>>())
          BucketSchema(bucket),
      ],
    );
  }

  /// The Appwrite release line of the server, as `major.minor`.
  final String appwrite;

  /// The id of the database the tables belong to.
  final String databaseId;

  /// The tables.
  final List<TableSchema> tables;

  /// The storage buckets.
  final List<BucketSchema> buckets;

  /// The snapshot file content: stable key order, so that diffs are readable.
  String toJson() {
    final json = const JsonEncoder.withIndent('  ').convert({
      'appwrite': appwrite,
      'databaseId': databaseId,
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
