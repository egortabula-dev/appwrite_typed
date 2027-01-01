import 'package:appwrite_typed_gen/src/column_shape.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/index_builder.dart';
import 'package:appwrite_typed_gen/src/indexes.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/server_step.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

export 'package:appwrite_typed_gen/src/server_step.dart';

/// What a server has, as far as the `schema` of a spec can say it.
final class ServerState {
  /// Creates a [ServerState].
  const ServerState({
    required this.tables,
    required this.buckets,
    this.vectors = const {},
    this.hasDatabase = true,
    this.databaseName,
  });

  /// What [snapshot] says of the server it was pulled from: the columns
  /// alone. Permissions and the like are not in it.
  ServerState.ofSnapshot(Snapshot snapshot)
    : hasDatabase = true,
      databaseName = null,
      tables = {
        for (final table in snapshot.tables)
          table.id: ServerTable(
            id: table.id,
            columns: table.columns,
            indexes: [
              for (final index in table.indexes)
                (
                  key: '',
                  status: 'available',
                  error: '',
                  schema: index,
                  lengths: const [],
                ),
            ],
          ),
      },
      buckets = {for (final bucket in snapshot.buckets) bucket.id: bucket.raw},
      vectors = {
        for (final id in {
          for (final collection in snapshot.vectors) collection.database,
        })
          id: ServerVectorDatabase(
            id: id,
            collections: {
              for (final collection in snapshot.vectors)
                if (collection.database == id)
                  collection.id: ServerVectorCollection(collection.raw),
            },
          ),
      };

  /// Reads the state of the server of [source].
  ///
  /// [withBuckets] is for a schema with buckets: another one needs no scope
  /// for them. [withName] reads the name of the database too. [vectors] are
  /// the ids of the VectorsDB databases to read. Without [withTables] the
  /// database of the tables is not looked at: there may be none.
  static Future<ServerState> read(
    HttpSchemaSource source, {
    required bool withBuckets,
    bool withName = false,
    bool withTables = true,
    Iterable<String> vectors = const [],
  }) async {
    final vectorDatabases = await vectorsOf(source, vectors);
    if (!withTables) {
      return ServerState(
        tables: const {},
        buckets: withBuckets ? await _buckets(source) : const {},
        vectors: vectorDatabases,
      );
    }
    final List<Map<String, dynamic>> tables;
    try {
      tables = await source.tables();
    } on ServerRefusal catch (refusal) {
      if (refusal.type != 'database_not_found') rethrow;
      return ServerState(
        hasDatabase: false,
        tables: const {},
        buckets: withBuckets ? await _buckets(source) : const {},
        vectors: vectorDatabases,
      );
    }
    return ServerState(
      vectors: vectorDatabases,
      databaseName: withName ? await source.databaseName() : null,
      tables: {
        for (final table in tables)
          table[r'$id'] as String: ServerTable(
            id: table[r'$id'] as String,
            settings: table,
            columns: [
              for (final column
                  in table['columns'] as List<dynamic>? ?? const [])
                ColumnSchema(column as Map<String, dynamic>),
            ],
            indexes: indexesOf(table),
          ),
      },
      buckets: withBuckets ? await _buckets(source) : const {},
    );
  }

  /// The ones of the VectorsDB databases [ids] that [source] has.
  static Future<Map<String, ServerVectorDatabase>> vectorsOf(
    HttpSchemaSource source,
    Iterable<String> ids,
  ) async => {
    for (final id in ids)
      if (await source.vectorDatabase(id) case final database?)
        id: ServerVectorDatabase(
          id: id,
          settings: database,
          collections: {
            for (final collection in await source.vectorCollections(id))
              collection[r'$id'] as String: ServerVectorCollection(collection),
          },
        ),
  };

  static Future<Map<String, Map<String, dynamic>>> _buckets(
    HttpSchemaSource source,
  ) async => {
    for (final bucket in await source.buckets())
      bucket[r'$id'] as String: bucket,
  };

  /// Whether the database of the tables is there.
  final bool hasDatabase;

  /// The name of the database, when it was asked for.
  final String? databaseName;

  /// The tables, by id.
  final Map<String, ServerTable> tables;

  /// The buckets the way the server describes them, by id.
  final Map<String, Map<String, dynamic>> buckets;

  /// The VectorsDB databases that were asked for and are there, by id.
  final Map<String, ServerVectorDatabase> vectors;
}

/// A VectorsDB database of a server.
final class ServerVectorDatabase {
  /// Creates a [ServerVectorDatabase].
  const ServerVectorDatabase({
    required this.id,
    required this.collections,
    this.settings,
  });

  /// The id of the database.
  final String id;

  /// The database the way the server describes it. Null when only a snapshot
  /// is known.
  final Map<String, dynamic>? settings;

  /// The collections, by id.
  final Map<String, ServerVectorCollection> collections;
}

/// A vector collection of a server.
final class ServerVectorCollection {
  /// Wraps [settings], the collection the way the server or a snapshot
  /// describes it.
  const ServerVectorCollection(this.settings);

  /// The collection the way the server describes it.
  final Map<String, dynamic> settings;

  /// How many numbers a vector has.
  int get dimension => vectorDimensionOf(settings);

  /// Whether the indexes are known: a snapshot does not have them.
  bool get hasIndexes => settings.containsKey('indexes');

  /// The indexes, whatever their status, besides the one the server makes
  /// every collection with.
  List<ServerIndex> get indexes => [
    for (final index in indexesOf(settings))
      if (index.key != DeclaredVectorCollection.builtInIndex &&
          index.status != 'deleting')
        index,
  ];
}

/// A table of a server.
final class ServerTable {
  /// Creates a [ServerTable].
  const ServerTable({
    required this.id,
    required this.columns,
    required this.indexes,
    this.settings,
  });

  /// The id of the table.
  final String id;

  /// The table the way the server describes it, with its name and its
  /// permissions. Null when only a snapshot is known.
  final Map<String, dynamic>? settings;

  /// The columns, whatever their status.
  final List<ColumnSchema> columns;

  /// The indexes, whatever their status.
  final List<ServerIndex> indexes;

  /// The column [key], if there is one.
  ColumnSchema? column(String key) =>
      columns.where((column) => column.key == key).firstOrNull;

  /// The table as a snapshot holds it.
  TableSchema toSchema() => TableSchema(
    id: id,
    columns: columns,
    indexes: [
      for (final index in indexes)
        if (index.status == 'available') index.schema,
    ],
  );
}

/// One difference between a server and the `schema` of the spec, as the step
/// that makes the server what the schema says.
sealed class SchemaStep extends ServerStep {
  const SchemaStep({super.hold, super.reason, super.breaksClient});
}

/// The database is not there.
final class CreateDatabase extends SchemaStep {
  /// Creates a [CreateDatabase].
  const CreateDatabase(this.id, this.name);

  /// The id of the database.
  final String id;

  /// The name it gets.
  final String name;

  @override
  String get sign => '+';
  @override
  String get place => 'database $id';
  @override
  String get change => 'new database';
  @override
  String get drift => 'not on the server';
}

/// The database has another name.
final class RenameDatabase extends SchemaStep {
  /// Creates a [RenameDatabase].
  const RenameDatabase(this.id, this.was, this.name);

  /// The id of the database.
  final String id;

  /// Its name on the server.
  final String was;

  /// Its name in the schema.
  final String name;

  @override
  String get sign => '~';
  @override
  String get place => 'database $id';
  @override
  String get change => 'name $was → $name';
  @override
  String get drift => 'name $was on the server, $name in the schema';
}

/// A step of one table.
sealed class TableStep extends SchemaStep {
  const TableStep(
    this.tableId, {
    super.hold,
    super.reason,
    super.breaksClient,
  });

  /// The id of the table.
  final String tableId;
}

/// A table is not there.
final class CreateTable extends TableStep {
  /// Creates a [CreateTable].
  CreateTable(this.table) : super(table.id);

  /// The table of the schema.
  final DeclaredTable table;

  @override
  String get sign => '+';
  @override
  String get place => tableId;
  @override
  String get change => 'new table';
  @override
  String get drift => 'the table is not on the server';
}

/// A setting of a table is another one.
final class ChangeTable extends TableStep {
  /// Creates a [ChangeTable].
  const ChangeTable(
    super.tableId,
    this.setting, {
    required this.was,
    required this.now,
    super.breaksClient,
  });

  /// What the schema calls the setting, such as `rowSecurity`.
  final String setting;

  /// The value on the server.
  final Object? was;

  /// The value of the schema.
  final Object now;

  @override
  String get sign => '~';
  @override
  String get place => tableId;
  @override
  String get change => '$setting ${_shown(was)} → ${_shown(now)}';
  @override
  String get drift =>
      '$setting ${_shown(was)} on the server, ${_shown(now)} in the schema';
}

/// A column is not there.
final class AddColumn extends TableStep {
  /// Creates an [AddColumn].
  const AddColumn(
    super.tableId,
    this.column, {
    this.replacesFailed = false,
    super.hold,
    super.reason,
    super.breaksClient,
  });

  /// The column of the schema.
  final DeclaredColumn column;

  /// Whether the server has a column of this key that it failed to make: it
  /// holds nothing, and goes first.
  final bool replacesFailed;

  @override
  String get sign => '+';
  @override
  String get place => '$tableId.${column.key}';
  @override
  String get change => column.shape.notation;
  @override
  String get drift => 'in the schema, not on the server';
}

/// A column has another name on the server: `renamedFrom`.
final class RenameColumn extends TableStep {
  /// Creates a [RenameColumn].
  const RenameColumn(
    super.tableId,
    this.column,
    this.old, {
    super.hold,
    super.reason,
    super.breaksClient,
  });

  /// The column of the schema.
  final DeclaredColumn column;

  /// Its name on the server.
  final String old;

  @override
  String get sign => '~';
  @override
  String get place => '$tableId.${column.key}';
  @override
  String get change => 'renamed from $old';
  @override
  String get drift => 'still called $old on the server';
}

/// A property of a column is another one.
final class ChangeColumn extends TableStep {
  /// Creates a [ChangeColumn].
  const ChangeColumn(
    super.tableId,
    this.column,
    this.property, {
    required this.serverKey,
    required this.server,
    required this.was,
    required this.now,
    super.hold,
    super.reason,
    super.breaksClient,
  });

  /// The column of the schema.
  final DeclaredColumn column;

  /// What the schema calls the property, such as `min` or `type`.
  final String property;

  /// The key of the column on the server, before a rename.
  final String serverKey;

  /// The column on the server.
  final ColumnShape server;

  /// The value on the server.
  final Object? was;

  /// The value of the schema.
  final Object? now;

  /// [shape], the column on the server, with this property as the schema
  /// has it.
  ColumnShape applyTo(ColumnShape shape) {
    final wanted = column.shape;
    return switch (property) {
      'size' => shape.copyWith(size: wanted.size),
      'min' => shape.copyWith(min: () => wanted.min),
      'max' => shape.copyWith(max: () => wanted.max),
      'values' => shape.copyWith(elements: wanted.elements),
      'default' => shape.copyWith(defaultValue: () => wanted.defaultValue),
      'description' => shape.copyWith(description: wanted.description),
      'onDelete' => shape.copyWith(relation: wanted.relation),
      // A required column has no default.
      'required' => shape.copyWith(
        isRequired: wanted.isRequired,
        defaultValue: wanted.isRequired ? () => null : null,
      ),
      _ => shape,
    };
  }

  @override
  String get sign => '~';
  @override
  String get place => '$tableId.${column.key}';
  @override
  String get change => switch (property) {
    'required' => now == true ? 'becomes required' : 'may be empty from now on',
    _ => '$property ${_shown(was)} → ${_shown(now)}',
  };
  @override
  String get drift => switch (property) {
    'required' =>
      was == true
          ? 'required on the server, may be empty in the schema'
          : 'may be empty on the server, required in the schema',
    _ =>
      '$property ${_shown(was)} on the server, ${_shown(now)} in the '
          'schema',
  };
}

/// The server has a column the schema does not.
final class DropColumn extends TableStep {
  /// Creates a [DropColumn].
  const DropColumn(super.tableId, this.key, this.shape, {super.breaksClient})
    : super(hold: Hold.loses);

  /// The key of the column.
  final String key;

  /// The column on the server.
  final ColumnShape shape;

  @override
  String get sign => '-';
  @override
  String get place => '$tableId.$key';
  @override
  String get change => '${shape.notation}, not in the schema';
  @override
  String get drift => '${shape.notation} on the server, not in the schema';
}

/// An index is not there.
final class AddIndex extends TableStep {
  /// Creates an [AddIndex].
  const AddIndex(
    super.tableId,
    this.key,
    this.index, {
    this.lengths = const [],
    this.queries = const [],
    super.hold,
    super.reason,
  });

  /// The name the index gets.
  final String key;

  /// The index.
  final IndexSchema index;

  /// How much of each column it holds, when not all.
  final List<int> lengths;

  /// The queries of the spec it is for. Empty for one the schema lists.
  final List<String> queries;

  @override
  String get sign => '+';
  @override
  String get place => tableId;
  @override
  String get change => [
    '$index',
    if (queries.isNotEmpty) ', for ${queries.join(', ')}',
  ].join();
  @override
  String get drift => '$index in the schema, not on the server';
}

/// The server has an index nothing asks for.
final class DropIndex extends TableStep {
  /// Creates a [DropIndex].
  const DropIndex(super.tableId, this.index, {super.breaksClient})
    : super(hold: Hold.loses);

  /// The index on the server.
  final ServerIndex index;

  @override
  String get sign => '-';
  @override
  String get place => tableId;
  @override
  String get change => index.status == 'available'
      ? '${index.schema} (${index.key}), not in the schema and for no query'
      : '${index.schema} (${index.key}), with the status ${index.status}';
  @override
  String get drift => '${index.schema} on the server, not in the schema';
}

/// A bucket is not there.
final class CreateBucket extends SchemaStep {
  /// Creates a [CreateBucket].
  const CreateBucket(this.bucket);

  /// The bucket of the schema.
  final DeclaredBucket bucket;

  @override
  String get sign => '+';
  @override
  String get place => 'bucket ${bucket.id}';
  @override
  String get change => 'new bucket';
  @override
  String get drift => 'not on the server';
}

/// A setting of a bucket is another one.
final class ChangeBucket extends SchemaStep {
  /// Creates a [ChangeBucket].
  const ChangeBucket(
    this.bucketId,
    this.setting, {
    required this.was,
    required this.now,
    super.breaksClient,
  });

  /// The id of the bucket.
  final String bucketId;

  /// What the schema calls the setting.
  final String setting;

  /// The value on the server.
  final Object? was;

  /// The value of the schema.
  final Object now;

  String _value(Object? value) => setting == 'maximumFileSize' && value is int
      ? writeFileSize(value)
      : _shown(value);

  @override
  String get sign => '~';
  @override
  String get place => 'bucket $bucketId';
  @override
  String get change => '$setting ${_value(was)} → ${_value(now)}';
  @override
  String get drift =>
      '$setting ${_value(was)} on the server, ${_value(now)} in the schema';
}

/// A step of VectorsDB.
sealed class VectorStep extends SchemaStep {
  const VectorStep(
    this.databaseId, {
    super.hold,
    super.reason,
    super.breaksClient,
  });

  /// The id of the VectorsDB database.
  final String databaseId;
}

/// A VectorsDB database is not there.
final class CreateVectorDatabase extends VectorStep {
  /// Creates a [CreateVectorDatabase].
  CreateVectorDatabase(this.database) : super(database.id);

  /// The database of the schema.
  final DeclaredVectorDatabase database;

  @override
  String get sign => '+';
  @override
  String get place => 'vectors $databaseId';
  @override
  String get change => 'new vector database';
  @override
  String get drift => 'not on the server';
}

/// A setting of a VectorsDB database is another one.
final class ChangeVectorDatabase extends VectorStep {
  /// Creates a [ChangeVectorDatabase].
  const ChangeVectorDatabase(
    super.databaseId,
    this.setting, {
    required this.was,
    required this.now,
    super.breaksClient,
  });

  /// What the schema calls the setting.
  final String setting;

  /// The value on the server.
  final Object? was;

  /// The value of the schema.
  final Object now;

  @override
  String get sign => '~';
  @override
  String get place => 'vectors $databaseId';
  @override
  String get change => '$setting ${_shown(was)} → ${_shown(now)}';
  @override
  String get drift =>
      '$setting ${_shown(was)} on the server, ${_shown(now)} in the schema';
}

/// A step of one vector collection.
sealed class VectorCollectionStep extends VectorStep {
  const VectorCollectionStep(
    super.databaseId,
    this.collectionId, {
    super.hold,
    super.reason,
    super.breaksClient,
  });

  /// The id of the collection.
  final String collectionId;

  @override
  String get place => 'vectors $databaseId/$collectionId';
}

/// A vector collection is not there.
final class CreateVectorCollection extends VectorCollectionStep {
  /// Creates a [CreateVectorCollection].
  CreateVectorCollection(String databaseId, this.collection)
    : super(databaseId, collection.id);

  /// The collection of the schema.
  final DeclaredVectorCollection collection;

  @override
  String get sign => '+';
  @override
  String get change => 'new collection, dimension ${collection.dimension}';
  @override
  String get drift => 'the collection is not on the server';
}

/// The vectors have another length on the server, which cannot change it:
/// the collection is deleted with its documents and made anew.
final class RemakeVectorCollection extends VectorCollectionStep {
  /// Creates a [RemakeVectorCollection].
  RemakeVectorCollection(
    String databaseId,
    this.collection,
    this.server, {
    required this.kept,
    super.breaksClient,
  }) : super(
         databaseId,
         collection.id,
         hold: Hold.loses,
         reason:
             'the server cannot change the length of vectors: the collection '
             'is made anew, empty, and the documents have to be written again',
       );

  /// The collection of the schema.
  final DeclaredVectorCollection collection;

  /// The collection on the server.
  final ServerVectorCollection server;

  /// The indexes of the server the schema has too: they are made again.
  final List<ServerIndex> kept;

  @override
  String get sign => '-';
  @override
  String get change =>
      'dimension ${server.dimension} → ${collection.dimension}';
  @override
  String get drift =>
      'dimension ${server.dimension} on the server, ${collection.dimension} '
      'in the schema';
}

/// A setting of a vector collection is another one.
final class ChangeVectorCollection extends VectorCollectionStep {
  /// Creates a [ChangeVectorCollection].
  const ChangeVectorCollection(
    super.databaseId,
    super.collectionId,
    this.setting, {
    required this.was,
    required this.now,
    super.breaksClient,
  });

  /// What the schema calls the setting, such as `documentSecurity`.
  final String setting;

  /// The value on the server.
  final Object? was;

  /// The value of the schema.
  final Object now;

  @override
  String get sign => '~';
  @override
  String get change => '$setting ${_shown(was)} → ${_shown(now)}';
  @override
  String get drift =>
      '$setting ${_shown(was)} on the server, ${_shown(now)} in the schema';
}

/// An index of a vector collection is not there.
final class AddVectorIndex extends VectorCollectionStep {
  /// Creates an [AddVectorIndex].
  const AddVectorIndex(
    super.databaseId,
    super.collectionId,
    this.key,
    this.index, {
    super.hold,
    super.reason,
  });

  /// The name the index gets.
  final String key;

  /// The index.
  final IndexSchema index;

  @override
  String get sign => '+';
  @override
  String get change => '$index';
  @override
  String get drift => '$index in the schema, not on the server';
}

/// The server has an index of a vector collection the schema does not.
final class DropVectorIndex extends VectorCollectionStep {
  /// Creates a [DropVectorIndex].
  const DropVectorIndex(super.databaseId, super.collectionId, this.index)
    : super(hold: Hold.loses);

  /// The index on the server.
  final ServerIndex index;

  @override
  String get sign => '-';
  @override
  String get change => index.status == 'available'
      ? '${index.schema} (${index.key}), not in the schema'
      : '${index.schema} (${index.key}), with the status ${index.status}';
  @override
  String get drift => '${index.schema} on the server, not in the schema';
}

String _shown(Object? value) => switch (value) {
  null || '' => 'none',
  final Iterable<Object?> values when values.isEmpty => 'none',
  final Iterable<Object?> values => values.join(', '),
  _ => '$value',
};

/// What it takes to make a server with [state] what [schema] says, in the
/// order of the schema.
///
/// [needs] is what the queries of the spec need of the indexes, and
/// [snapshot] the one of the repository: a client generated from it may not
/// survive some of the changes.
///
/// With [isPartial] the state is the one of a snapshot, which does not have
/// every table: one it lacks is not told.
List<SchemaStep> planSchema(
  DeclaredSchema schema,
  ServerState state, {
  required String databaseId,
  List<IndexNeed> needs = const [],
  Snapshot? snapshot,
  bool isPartial = false,
}) {
  final known = {
    for (final table in snapshot?.tables ?? const <TableSchema>[])
      table.id: table,
  };
  return [
    if (!state.hasDatabase)
      CreateDatabase(databaseId, schema.databaseName ?? databaseId)
    else if ((state.databaseName, schema.databaseName) case (
      final was?,
      final name?,
    ) when was != name)
      RenameDatabase(databaseId, was, name),
    for (final table in schema.tables)
      if (state.tables[table.id] case final server?) ...[
        ..._tableSettings(table, server, known[table.id]),
        ..._columns(schema, state, table, server, known[table.id]),
        ..._indexes(table, server, needs, known[table.id]),
      ] else if (!isPartial) ...[
        CreateTable(table),
        for (final column in table.columns)
          _added(schema, state, table, column),
        ..._indexes(
          table,
          ServerTable(id: table.id, columns: const [], indexes: const []),
          needs,
          null,
        ),
      ],
    for (final bucket in schema.buckets)
      if (state.buckets[bucket.id] case final server?)
        ..._bucket(bucket, server, snapshot)
      else if (!isPartial)
        CreateBucket(bucket),
    for (final database in schema.vectors)
      ..._vectors(database, state, snapshot, isPartial: isPartial),
  ];
}

Iterable<SchemaStep> _vectors(
  DeclaredVectorDatabase database,
  ServerState state,
  Snapshot? snapshot, {
  required bool isPartial,
}) sync* {
  final known = {
    for (final collection
        in snapshot?.vectors ?? const <VectorCollectionSchema>[])
      if (collection.database == database.id) collection.id,
  };
  final server = state.vectors[database.id];
  if (server == null) {
    if (isPartial) return;
    yield CreateVectorDatabase(database);
  }
  if (server?.settings case final settings?) {
    for (final (key, now) in [
      ('name', database.name),
      ('description', database.description),
      ('enabled', database.enabled),
    ]) {
      if (now == null || now == (settings[key] ?? '')) continue;
      yield ChangeVectorDatabase(
        database.id,
        key,
        was: settings[key],
        now: now,
        breaksClient: known.isNotEmpty && key == 'enabled' && now == false,
      );
    }
  }
  for (final collection in database.collections) {
    final own = server?.collections[collection.id];
    if (own == null) {
      if (isPartial) continue;
      yield CreateVectorCollection(database.id, collection);
      yield* _vectorIndexes(database.id, collection, const []);
      continue;
    }
    final settings = own.settings;
    final isKnown = known.contains(collection.id);
    final present = own.indexes;
    final kept = [
      for (final index in present)
        if (isBuilt(index) &&
            collection.indexes.any(
              (other) => isSameIndex(index, other.schema, const []),
            ))
          index,
    ];
    if (own.dimension != collection.dimension) {
      yield RemakeVectorCollection(
        database.id,
        collection,
        own,
        kept: kept,
        breaksClient: isKnown,
      );
    }
    for (final (key, now) in [
      ('name', collection.name),
      ('description', collection.description),
      ('documentSecurity', collection.documentSecurity),
      ('enabled', collection.enabled),
    ]) {
      if (now == null || now == (settings[key] ?? '')) continue;
      // A snapshot leaves out what no client depends on.
      if (isPartial && !settings.containsKey(key)) continue;
      yield ChangeVectorCollection(
        database.id,
        collection.id,
        key,
        was: settings[key],
        now: now,
        breaksClient: isKnown && key == 'enabled' && now == false,
      );
    }
    if (collection.permissions case final now?
        when settings.containsKey(r'$permissions')) {
      final was = permissionsOf(settings);
      if (!_isSameSet(was, now)) {
        yield ChangeVectorCollection(
          database.id,
          collection.id,
          'permissions',
          was: was,
          now: now,
        );
      }
    }
    if (!own.hasIndexes) continue;
    yield* _vectorIndexes(database.id, collection, present);
    for (final index in present) {
      if (!kept.contains(index)) {
        yield DropVectorIndex(database.id, collection.id, index);
      }
    }
  }
}

/// The indexes of [collection] that are not among the [present] ones.
Iterable<AddVectorIndex> _vectorIndexes(
  String databaseId,
  DeclaredVectorCollection collection,
  List<ServerIndex> present,
) sync* {
  final taken = {
    DeclaredVectorCollection.builtInIndex,
    for (final index in present) index.key.toLowerCase(),
  };
  for (final own in collection.indexes) {
    if (present.any(
      (index) => isBuilt(index) && isSameIndex(index, own.schema, const []),
    )) {
      continue;
    }
    final isTaken = taken.contains(own.name?.toLowerCase());
    final key = own.name ?? indexKeyOf(own.schema, taken);
    taken.add(key.toLowerCase());
    yield AddVectorIndex(
      databaseId,
      collection.id,
      key,
      own.schema,
      hold: isTaken ? Hold.never : Hold.none,
      reason: isTaken
          ? 'the server has another index called `$key`. Give this one '
                'another `name`'
          : null,
    );
  }
}

/// Whether the server has built [index], or is about to.
bool isBuilt(ServerIndex index) =>
    const {'available', 'processing'}.contains(index.status);

Iterable<SchemaStep> _tableSettings(
  DeclaredTable table,
  ServerTable server,
  TableSchema? known,
) sync* {
  final settings = server.settings;
  if (settings == null) return;
  for (final (key, now) in [
    ('name', table.name),
    ('description', table.description),
    ('rowSecurity', table.rowSecurity),
    ('enabled', table.enabled),
  ]) {
    if (now == null || now == (settings[key] ?? '')) continue;
    yield ChangeTable(
      table.id,
      key,
      was: settings[key],
      now: now,
      breaksClient: known != null && key == 'enabled' && now == false,
    );
  }
  if (table.permissions case final now?) {
    final was = permissionsOf(settings);
    if (!_isSameSet(was, now)) {
      yield ChangeTable(table.id, 'permissions', was: was, now: now);
    }
  }
}

/// The permissions of a table or a bucket the server describes.
Set<String> permissionsOf(Map<String, dynamic> described) => {
  for (final permission
      in described[r'$permissions'] as List<dynamic>? ?? const [])
    '$permission',
};

bool _isSameSet(Iterable<Object?> a, Iterable<Object?> b) {
  final (one, other) = (a.toSet(), b.toSet());
  return one.length == other.length && one.containsAll(other);
}

AddColumn _added(
  DeclaredSchema schema,
  ServerState state,
  DeclaredTable table,
  DeclaredColumn column, {
  TableSchema? known,
}) {
  final relation = column.shape.relation;
  final reason = switch (relation) {
    RelationShape(table: final related)
        when schema.table(related) == null &&
            !state.tables.containsKey(related) =>
      'neither the schema nor the server has the table `$related`',
    // Checked on 2.8.2: the column ends up as `failed`.
    RelationShape(table: final related, kind: 'manyToOne' || 'oneToOne')
        when related == table.id =>
      'the server cannot make a ${relation.kind} relationship of a table to '
          'itself. Describe the other side: `{relation: $related, kind: '
          'oneToMany, twoWay: ${column.key}}`',
    _ => null,
  };
  return AddColumn(
    table.id,
    column,
    hold: reason == null ? Hold.none : Hold.never,
    reason: reason,
    breaksClient:
        known != null &&
        column.shape.isRequired &&
        known.columns.every((other) => other.key != column.key),
  );
}

Iterable<SchemaStep> _columns(
  DeclaredSchema schema,
  ServerState state,
  DeclaredTable table,
  ServerTable server,
  TableSchema? known,
) sync* {
  final renamed = <String>{};
  for (final column in table.columns) {
    final old = column.renamedFrom;
    final own = server.column(column.key);
    if (own?.raw['status'] case 'failed' || 'stuck' || 'deleting') {
      final status = own!.raw['status'];
      final error = switch (own.raw['error']) {
        final String error when error.isNotEmpty => ': $error',
        _ => '',
      };
      yield status == 'failed'
          ? AddColumn(
              table.id,
              column,
              replacesFailed: true,
              reason: 'the server failed to make it before$error',
            )
          : AddColumn(
              table.id,
              column,
              hold: Hold.never,
              reason:
                  'the server has it with the status $status$error. Delete '
                  'it in the console first',
            );
      continue;
    }
    final before = old == null ? null : server.column(old);
    if (own != null && before != null) {
      // Which of the two holds the data is not for a tool to say.
      renamed.add(old!);
      yield RenameColumn(
        table.id,
        column,
        old,
        hold: Hold.never,
        reason:
            'the server has both. Move the data and delete `$old`, or '
            'remove `renamedFrom`',
      );
    }
    final found = own ?? before;
    if (found == null) {
      yield _added(schema, state, table, column, known: known);
      continue;
    }
    if (own == null) {
      renamed.add(old!);
      yield RenameColumn(
        table.id,
        column,
        old,
        breaksClient:
            known?.columns.any((column) => column.key == old) ?? false,
      );
    }
    yield* _changes(
      table.id,
      column,
      found,
      known?.columns.where((c) => c.key == found.key).firstOrNull,
    );
  }
  for (final column in server.columns) {
    if (table.column(column.key) != null || renamed.contains(column.key)) {
      continue;
    }
    final shape = ColumnShape.of(column);
    // The other side of a relationship: it is described in the other table,
    // and comes and goes with the column there.
    if (shape.relation?.isChild ?? false) continue;
    yield DropColumn(
      table.id,
      column.key,
      shape,
      breaksClient: known?.columns.any((c) => c.key == column.key) ?? false,
    );
  }
}

const _byHand =
    'the server cannot change it in place: add a column of another name, '
    'move the data, then delete this one';

Iterable<ChangeColumn> _changes(
  String tableId,
  DeclaredColumn column,
  ColumnSchema found,
  ColumnSchema? known,
) sync* {
  final wanted = column.shape;
  final server = ColumnShape.of(found);
  final after = wanted.toSchema(column.key).raw;
  ChangeColumn change(
    String property,
    Object? was,
    Object? now, {
    Hold hold = Hold.none,
    String? reason,
    String? raw,
  }) => ChangeColumn(
    tableId,
    column,
    property,
    serverKey: found.key,
    server: server,
    was: was,
    now: now,
    hold: hold,
    reason: reason,
    breaksClient:
        known != null &&
        raw != null &&
        known.raw[raw] != after[raw] &&
        !columnStillFits(raw, known.raw[raw], after[raw]),
  );
  if (server.relation?.isChild ?? false) {
    yield change(
      'relation',
      'described in ${server.relation!.table}',
      'described here',
      hold: Hold.never,
      reason:
          'the server keeps it with the column '
          '`${server.relation!.table}.${server.relation!.twoWay}`: describe '
          'it there, with `twoWay: ${found.key}`',
    );
    return;
  }
  if (server.type != wanted.type || server.isArray != wanted.isArray) {
    yield change(
      'type',
      server.notation,
      wanted.notation,
      hold: Hold.never,
      reason: _byHand,
      raw: 'type',
    );
    return;
  }
  if (server.encrypt != wanted.encrypt) {
    yield change(
      'encrypt',
      server.encrypt,
      wanted.encrypt,
      hold: Hold.never,
      reason: _byHand,
    );
  }
  if ((server.relation, wanted.relation) case (
    final was?,
    final now?,
  )) {
    for (final (property, before, next) in [
      ('relation', was.table, now.table),
      ('kind', was.kind, now.kind),
      ('twoWay', was.twoWay, now.twoWay),
    ]) {
      if (before == next) continue;
      yield change(
        property,
        before,
        next,
        hold: Hold.never,
        reason: _byHand,
      );
    }
    if (was.onDelete != now.onDelete) {
      yield change('onDelete', was.onDelete, now.onDelete, raw: 'onDelete');
    }
  }
  if (server.isRequired != wanted.isRequired) {
    yield change(
      'required',
      server.isRequired,
      wanted.isRequired,
      raw: 'required',
    );
  }
  final becomesRequired = wanted.isRequired && !server.isRequired;
  if (!becomesRequired &&
      !isSameDefault(wanted.type, server.defaultValue, wanted.defaultValue)) {
    yield change(
      'default',
      server.defaultValue,
      wanted.defaultValue,
      raw: 'default',
    );
  }
  if ((server.size, wanted.size) case (
    final was?,
    final now?,
  ) when was != now) {
    yield change(
      'size',
      was,
      now,
      hold: now < was ? Hold.loses : Hold.none,
      raw: 'size',
    );
  }
  if (server.min != wanted.min) {
    final lowest = ColumnShape.lowest(wanted.type);
    yield change(
      'min',
      server.min,
      wanted.min,
      hold: (wanted.min ?? lowest) > (server.min ?? lowest)
          ? Hold.loses
          : Hold.none,
      raw: 'min',
    );
  }
  if (server.max != wanted.max) {
    final highest = ColumnShape.highest(wanted.type);
    yield change(
      'max',
      server.max,
      wanted.max,
      hold: (wanted.max ?? highest) < (server.max ?? highest)
          ? Hold.loses
          : Hold.none,
      raw: 'max',
    );
  }
  if (!_isSameSet(server.elements, wanted.elements)) {
    yield change(
      'values',
      server.elements,
      wanted.elements,
      hold: server.elements.every(wanted.elements.contains)
          ? Hold.none
          : Hold.loses,
      raw: 'elements',
    );
  }
  if (wanted.description case final now? when now != server.description) {
    yield change('description', server.description, now, raw: 'description');
  }
}

/// Whether the server index [a] is what [schema] and [lengths] say.
bool isSameIndex(ServerIndex a, IndexSchema schema, List<int> lengths) =>
    '${a.schema}' == '$schema' && '${a.lengths}' == '$lengths';

/// Whether [index] is there for one of [needs] of its table.
bool servesQueries(String tableId, ServerIndex index, List<IndexNeed> needs) =>
    index.lengths.isEmpty &&
    needs.any(
      (need) => need.tableId == tableId && need.isServedBy(index.schema),
    );

Iterable<SchemaStep> _indexes(
  DeclaredTable table,
  ServerTable server,
  List<IndexNeed> allNeeds,
  TableSchema? known,
) sync* {
  final needs = wantedNeeds(
    DeclaredSchema(tables: [table], buckets: const []),
    allNeeds.where((need) => need.tableId == table.id),
  );
  // An index follows a column to its new name.
  final names = {
    for (final column in table.columns)
      if (column.renamedFrom case final old?
          when server.column(column.key) == null)
        old: column.key,
  };
  final present = [
    for (final index in server.indexes)
      if (index.status != 'deleting')
        (
          server: index,
          renamed: (
            key: index.key,
            status: index.status,
            error: index.error,
            lengths: index.lengths,
            schema: IndexSchema(
              [for (final key in index.schema.columns) names[key] ?? key],
              type: index.schema.type,
              descending: {
                for (final key in index.schema.descending) names[key] ?? key,
              },
            ),
          ),
        ),
  ];
  final kept = [
    for (final (server: _, :renamed) in present)
      if (isBuilt(renamed) &&
          (table.indexes.any(
                (own) => isSameIndex(renamed, own.schema, own.lengths),
              ) ||
              servesQueries(table.id, renamed, needs)))
        renamed,
  ];
  final surplus = [
    for (final (:server, :renamed) in present)
      if (!kept.contains(renamed)) server,
  ];
  final taken = {for (final index in server.indexes) index.key.toLowerCase()};
  for (final own in table.indexes) {
    if (kept.any((index) => isSameIndex(index, own.schema, own.lengths))) {
      continue;
    }
    final isTaken = taken.contains(own.name?.toLowerCase());
    final key = own.name ?? indexKeyOf(own.schema, taken);
    taken.add(key.toLowerCase());
    yield AddIndex(
      table.id,
      key,
      own.schema,
      lengths: own.lengths,
      hold: isTaken ? Hold.never : Hold.none,
      reason: isTaken
          ? 'the server has another index called `$key`. Give this one '
                'another `name`'
          : null,
    );
  }
  final missing = missingIndexes(
    needs,
    Snapshot(
      appwrite: '',
      tables: [
        TableSchema(
          id: table.id,
          columns: const [],
          indexes: [
            for (final own in table.indexes)
              if (own.lengths.isEmpty) own.schema,
            for (final index in kept)
              if (index.lengths.isEmpty) index.schema,
          ],
        ),
      ],
    ),
  );
  for (final index in missing) {
    final key = indexKeyOf(index.schema, taken);
    taken.add(key.toLowerCase());
    yield AddIndex(
      table.id,
      key,
      index.schema,
      queries: {for (final need in index.needs) need.query}.toList(),
    );
  }
  for (final index in surplus) {
    final schema = index.schema;
    yield DropIndex(
      table.id,
      index,
      breaksClient:
          isBuilt(index) &&
          (known?.indexes.any((other) => '$other' == '$schema') ?? false) &&
          switch (schema.type) {
            IndexSchema.unique => !table.indexes.any(
              (own) =>
                  own.schema.type == IndexSchema.unique &&
                  _isSameSet(own.schema.columns, schema.columns),
            ),
            IndexSchema.fulltext => true,
            _ => false,
          },
    );
  }
}

Iterable<SchemaStep> _bucket(
  DeclaredBucket bucket,
  Map<String, dynamic> server,
  Snapshot? snapshot,
) sync* {
  final known = snapshot?.buckets
      .where((other) => other.id == bucket.id)
      .firstOrNull;
  if (bucket.name case final now? when server.containsKey('name')) {
    if (now != server['name']) {
      yield ChangeBucket(bucket.id, 'name', was: server['name'], now: now);
    }
  }
  if (bucket.permissions case final now?
      when server.containsKey(r'$permissions')) {
    final was = permissionsOf(server);
    if (!_isSameSet(was, now)) {
      yield ChangeBucket(bucket.id, 'permissions', was: was, now: now);
    }
  }
  for (final MapEntry(key: setting, value: now) in bucket.settings.entries) {
    // A snapshot leaves out what no client depends on.
    if (!server.containsKey(setting)) continue;
    final was = server[setting];
    final isSame = now is List
        ? _isSameSet([
            for (final item in was as List<dynamic>? ?? const [])
              '$item'.toLowerCase(),
          ], now)
        : was == now;
    if (isSame) continue;
    yield ChangeBucket(
      bucket.id,
      setting,
      was: was,
      now: now,
      breaksClient:
          known != null &&
          known.raw.containsKey(setting) &&
          '${known.raw[setting]}' != '$now' &&
          !bucketStillFits(setting, known.raw[setting], now),
    );
  }
}

/// The ones of [needs] that [schema] asks an index for: with
/// `queryIndexes: false` a table gets only those a query cannot do without.
List<IndexNeed> wantedNeeds(
  DeclaredSchema? schema,
  Iterable<IndexNeed> needs,
) => [
  for (final need in needs)
    if (need.isRequired ||
        (schema?.table(need.tableId)?.hasQueryIndexes ?? true))
      need,
];

/// What the queries of [spec] need of the indexes once the server is what
/// [schema] says.
///
/// A table the schema does not have is the one on the server, or the one of
/// [snapshot] when it is not there. Fails when a query does not fit.
List<IndexNeed> needsAfter(
  ProjectSpec spec,
  DeclaredSchema schema,
  ServerState state,
  Snapshot? snapshot,
) => _needsOf(spec, [
  for (final table in schema.tables)
    TableSchema(id: table.id, columns: schema.columnsOf(table)),
  for (final id in spec.tableIds)
    if (schema.table(id) == null)
      ?state.tables[id]?.toSchema() ??
          snapshot?.tables.where((table) => table.id == id).firstOrNull,
]);

/// What the queries of [spec] need of the indexes of the server as it is,
/// or nothing when the spec does not fit it.
List<IndexNeed> needsNow(ProjectSpec spec, ServerState state) {
  try {
    return _needsOf(spec, [
      for (final table in state.tables.values) table.toSchema(),
    ]);
  } on GenerationException {
    return const [];
  }
}

List<IndexNeed> _needsOf(ProjectSpec spec, List<TableSchema> tables) {
  final snapshot = Snapshot(appwrite: spec.appwrite, tables: tables);
  final problems = Problems();
  final needs = [
    for (final package in spec.querySpecs)
      ...?problems.guard(() => indexNeedsOf(package, snapshot)),
  ];
  problems.throwIfAny();
  return needs;
}

/// [steps] with what the rows of the tables of [source] say of them: a
/// column does not become required while a row has no value in it.
Future<List<SchemaStep>> checkRows(
  List<SchemaStep> steps,
  HttpSchemaSource source,
) async {
  final created = {
    for (final step in steps)
      if (step is CreateTable) step.tableId,
  };
  final hasRows = <String, bool?>{};
  final checked = <SchemaStep>[];
  for (final step in steps) {
    switch (step) {
      case ChangeColumn(property: 'required', now: true, hold: Hold.none):
        final lacking = await source.hasRowsWithout(
          step.tableId,
          step.serverKey,
        );
        checked.add(
          lacking == false
              ? step
              : ChangeColumn(
                  step.tableId,
                  step.column,
                  step.property,
                  serverKey: step.serverKey,
                  server: step.server,
                  was: step.was,
                  now: step.now,
                  breaksClient: step.breaksClient,
                  hold: Hold.never,
                  reason: lacking == null
                      ? 'could not check that every row has a value: the key '
                            'needs the rows.read scope, or the table is too '
                            'large to look through'
                      : 'some rows have no value. Fill them in first',
                ),
        );
      case AddColumn(:final tableId, :final column, hold: Hold.none)
          when column.shape.isRequired && !created.contains(tableId):
        final isFilled = hasRows[tableId] ??= await source.hasRows(tableId);
        checked.add(
          isFilled ?? false
              ? AddColumn(
                  tableId,
                  column,
                  breaksClient: step.breaksClient,
                  reason:
                      'the rows there are get no value, and do not decode '
                      'until they are filled in',
                )
              : step,
        );
      default:
        checked.add(step);
    }
  }
  return checked;
}
