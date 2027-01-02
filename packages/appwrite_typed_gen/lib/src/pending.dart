import 'package:appwrite_typed_gen/src/column_shape.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/indexes.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/schema_plan.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';
import 'package:appwrite_typed_gen/src/schema_uses.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// The tables, buckets and vector collections the packages of [project] name
/// that its `schema` has and [snapshot] has not, as they are told: `the table
/// `posts``. Those are made by `awgen apply`; until then the packages are
/// generated from the `schema`, see [withPending].
List<String> notAppliedYet(ProjectSpec project, Snapshot? snapshot) {
  final (:tables, :buckets, :vectors) = _pendingOf(project, snapshot);
  return [
    for (final table in tables) 'the table `${table.id}`',
    for (final bucket in buckets) 'the bucket `${bucket.id}`',
    for (final (:database, :collection) in vectors)
      'the vector collection `$database/${collection.id}`',
  ];
}

/// Whether [project] names something that neither [snapshot] nor its
/// `schema` has, when there is no snapshot at all.
bool needsSnapshot(ProjectSpec project, Snapshot? snapshot) =>
    snapshot == null &&
    notAppliedYet(project, null).length <
        project.tableIds.length +
            project.bucketIds.length +
            project.vectorCollections.length;

typedef _Pending = ({
  List<DeclaredTable> tables,
  List<DeclaredBucket> buckets,
  List<({String database, DeclaredVectorCollection collection})> vectors,
});

_Pending _pendingOf(ProjectSpec project, Snapshot? snapshot) {
  final schema = project.schema;
  final tables = {...?snapshot?.tables.map((table) => table.id)};
  final buckets = {...?snapshot?.buckets.map((bucket) => bucket.id)};
  final vectors = {...?snapshot?.vectors.map((one) => one.path)};
  return (
    tables: [
      for (final id in project.tableIds)
        if (!tables.contains(id)) ?schema?.table(id),
    ],
    buckets: [
      for (final id in project.bucketIds)
        if (!buckets.contains(id)) ?schema?.bucket(id),
    ],
    vectors: [
      for (final (:database, :id) in project.vectorCollections)
        if (!vectors.contains('$database/$id'))
          if (schema?.vectorCollection(database, id) case final collection?)
            (database: database, collection: collection),
    ],
  );
}

/// What the packages of [project] are generated from: [snapshot], and what
/// it lacks as the `schema` of the spec describes it.
///
/// What the snapshot has is taken from it, whatever the schema says: only a
/// table, a bucket or a vector collection it does not have at all comes from
/// the schema, as `awgen apply` is going to make it. That goes for the
/// indexes the queries need, and for the other side of a relationship, which
/// is a column of a table the snapshot may well have.
Snapshot withPending(ProjectSpec project, Snapshot? snapshot) {
  final base =
      snapshot ?? Snapshot(appwrite: project.appwrite, tables: const []);
  final schema = project.schema;
  final pending = _pendingOf(project, snapshot);
  if (schema == null ||
      pending.tables.isEmpty &&
          pending.buckets.isEmpty &&
          pending.vectors.isEmpty) {
    return base;
  }
  final coming = {for (final table in pending.tables) table.id};
  Snapshot completed(Map<String, List<IndexSchema>> derived) => Snapshot(
    appwrite: base.appwrite,
    tables: _inOrder(project.tableIds, (table) => table.id, [
      for (final table in base.tables)
        _withOtherSides(table, schema, of: coming),
      for (final table in pending.tables)
        TableSchema(
          id: table.id,
          columns: schema.columnsOf(table),
          indexes: [
            for (final index in table.indexes) index.schema,
            ...?derived[table.id],
          ],
        ),
    ]),
    buckets: _inOrder(project.bucketIds, (bucket) => bucket.id, [
      ...base.buckets,
      for (final bucket in pending.buckets)
        BucketSchema({
          r'$id': bucket.id,
          for (final MapEntry(:key, :value) in bucket.settings.entries)
            if (BucketSchema.keys.contains(key)) key: value,
        }),
    ]),
    vectors: _inOrder(
      [
        for (final (:database, :id) in project.vectorCollections)
          '$database/$id',
      ],
      (collection) => collection.path,
      [
        ...base.vectors,
        for (final (:database, :collection) in pending.vectors)
          VectorCollectionSchema({
            r'$id': collection.id,
            'databaseId': database,
            'dimension': collection.dimension,
            'documentSecurity': collection.documentSecurity ?? false,
            'enabled': collection.enabled ?? true,
          }),
      ],
    ),
  );
  final draft = completed(const {});
  if (coming.isEmpty) return draft;
  // A mistake in a query is told when its package is generated.
  final problems = Problems();
  final needs = [
    for (final spec in project.querySpecs)
      ...?problems.guard(() => indexNeedsOf(spec, draft, problems: problems)),
  ];
  final derived = <String, List<IndexSchema>>{};
  for (final index in missingIndexes(wantedNeeds(schema, needs), draft)) {
    derived.putIfAbsent(index.tableId, () => []).add(index.schema);
  }
  return completed(derived);
}

/// [items] in the order a pull writes them, which is that of [ids].
List<T> _inOrder<T>(
  List<String> ids,
  String Function(T item) idOf,
  List<T> items,
) {
  final left = {for (final item in items) idOf(item): item};
  return [for (final id in ids) ?left.remove(id), ...left.values];
}

/// [table] with the columns the relationships of the tables [of] make in it.
TableSchema _withOtherSides(
  TableSchema table,
  DeclaredSchema schema, {
  required Set<String> of,
}) {
  final known = {for (final column in table.columns) column.key};
  final made = [
    for (final column in schema.otherSidesIn(table.id))
      if (of.contains(column.relatedTable) && !known.contains(column.key))
        column,
  ];
  return made.isEmpty
      ? table
      : TableSchema(
          id: table.id,
          columns: [...table.columns, ...made],
          indexes: table.indexes,
        );
}

/// How [server] differs from what the packages of [project] take from the
/// `schema` because [snapshot] does not have it, as far as a client of it
/// may not survive.
///
/// What is not on the server at all is told by [diffSnapshots].
List<SchemaChange> diffPending(
  ProjectSpec project,
  Snapshot? snapshot,
  Snapshot server, {
  SchemaUses? uses,
}) {
  final pending = _pendingOf(project, snapshot);
  final tables = {for (final table in pending.tables) table.id};
  final buckets = {for (final bucket in pending.buckets) bucket.id};
  final vectors = {
    for (final (:database, :collection) in pending.vectors)
      '$database/${collection.id}',
  };
  final made = withPending(project, snapshot);
  // The server and the schema write the same column in different words.
  TableSchema plain(TableSchema table) => TableSchema(
    id: table.id,
    indexes: table.indexes,
    columns: [
      for (final column in table.columns)
        ColumnShape.of(column).toSchema(column.key),
    ],
  );
  final onServer = {for (final bucket in server.buckets) bucket.id: bucket};
  Snapshot only(Snapshot all) => Snapshot(
    appwrite: server.appwrite,
    tables: [
      for (final table in all.tables)
        if (tables.contains(table.id) &&
            server.tables.any((own) => own.id == table.id))
          plain(table),
    ],
    buckets: [
      for (final bucket in all.buckets)
        if (buckets.contains(bucket.id))
          // What the schema does not say of a bucket is as the server has it.
          if (onServer[bucket.id] case final own?)
            BucketSchema({...own.raw, ...bucket.raw}),
    ],
    vectors: [
      for (final collection in all.vectors)
        if (vectors.contains(collection.path) &&
            server.vectors.any((own) => own.path == collection.path))
          collection,
    ],
  );
  return [
    for (final change in diffSnapshots(only(made), (
      snapshot: only(server),
      warnings: const [],
      missingTables: const [],
      missingBuckets: const [],
      missingVectors: const [],
    ), uses: uses))
      if (change.breaksClient)
        change.describedAs(
          change.description.replaceAll('in the snapshot', 'in the schema'),
        ),
  ];
}
