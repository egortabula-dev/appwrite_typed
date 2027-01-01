import 'package:appwrite_typed_gen/src/column_shape.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/schema_plan.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';
import 'package:appwrite_typed_gen/src/server.dart';

/// Makes [steps] on the server of [source] and returns what went wrong, one
/// text for each step that was not made.
///
/// Every step given is made, whatever its [SchemaStep.hold]: the caller has
/// chosen them. What is new is made first and what goes is deleted last, so
/// a run that stops half way has lost nothing. Tells [onDone] of each step
/// that is ready.
Future<List<String>> applySchema(
  List<SchemaStep> steps,
  ServerState state,
  HttpSchemaSource source, {
  required void Function(SchemaStep step) onDone,
  Duration interval = const Duration(seconds: 1),
  Duration patience = const Duration(minutes: 10),
}) => _Applier(
  steps,
  state,
  source,
  onDone,
  interval: interval,
  patience: patience,
).run();

final class _Applier {
  _Applier(
    this.steps,
    this.state,
    this.source,
    this.onDone, {
    required this.interval,
    required this.patience,
  });

  final List<SchemaStep> steps;
  final ServerState state;
  final HttpSchemaSource source;
  final void Function(SchemaStep step) onDone;
  final Duration interval;
  final Duration patience;

  final _failures = <String>[];

  /// The tables that could not be created: their other steps are not tried.
  final _absent = <String>{};

  Iterable<T> _all<T extends SchemaStep>() => steps.whereType<T>();

  Future<List<String>> run() async {
    for (final step in _all<CreateDatabase>()) {
      // Without the database there is nowhere to put the rest.
      await source.createDatabase(step.name);
      onDone(step);
    }
    for (final step in _all<RenameDatabase>()) {
      await _make([step], () => source.renameDatabase(step.name));
    }
    for (final step in _all<CreateBucket>()) {
      await _make([step], () => _createBucket(step.bucket));
    }
    for (final id in {for (final step in _all<ChangeBucket>()) step.bucketId}) {
      final own = [
        for (final step in _all<ChangeBucket>())
          if (step.bucketId == id) step,
      ];
      await _make(own, () => _changeBucket(id, own));
    }
    for (final step in _all<CreateTable>()) {
      final isMade = await _make([step], () => _createTable(step.table));
      if (!isMade) _absent.add(step.tableId);
    }
    for (final id in {for (final step in _all<ChangeTable>()) step.tableId}) {
      final own = [
        for (final step in _all<ChangeTable>())
          if (step.tableId == id) step,
      ];
      await _make(
        own,
        () => source.updateTable(id, {
          for (final step in own)
            step.setting: switch (step.now) {
              final Set<Object?> values => values.toList(),
              final value => value,
            },
        }),
      );
    }
    await _changeColumns();
    final added = [
      for (final step in _all<AddColumn>())
        if (!_absent.contains(step.tableId)) step,
    ];
    for (final isRelation in const [false, true]) {
      // A relationship comes after the table it is to.
      final accepted = <AddColumn>[];
      for (final step in added) {
        if ((step.column.shape.relation != null) != isRelation) continue;
        if (await _isAccepted(step)) accepted.add(step);
      }
      await _waitForColumns(accepted);
    }
    await _createIndexes();
    await _makeVectors();
    for (final step in _all<DropIndex>()) {
      await _make(
        [step],
        () => source.deleteIndex(step.tableId, step.index.key),
      );
    }
    for (final step in _all<DropColumn>()) {
      await _make([step], () => source.deleteColumn(step.tableId, step.key));
    }
    return _failures;
  }

  /// Runs [request], which makes [made] at once. Returns whether it did.
  Future<bool> _make(
    List<SchemaStep> made,
    Future<void> Function() request, {
    String? place,
  }) async {
    try {
      await request();
      made.forEach(onDone);
      return true;
    } on ServerRefusal catch (refusal) {
      // None of the others will be let through either.
      if (refusal.isMissingScope) rethrow;
      _failures.addAll([
        if (place != null) '$place: ${refusal.message}',
        for (final step in made)
          '${step.place}: ${step.change}: ${refusal.message}',
      ]);
      return false;
    }
  }

  /// Makes the steps of VectorsDB. The databases come first, and what is
  /// inside one that could not be made is not tried.
  Future<void> _makeVectors() async {
    final absent = <String>{};
    bool isReachable(VectorCollectionStep step) =>
        !absent.contains(step.databaseId) && !absent.contains(step.place);
    for (final step in _all<CreateVectorDatabase>()) {
      final database = step.database;
      final isMade = await _make(
        [step],
        () => source.createVectorDatabase({
          'databaseId': database.id,
          'name': database.name ?? database.id,
          'description': ?database.description,
          'enabled': ?database.enabled,
        }),
      );
      if (!isMade) absent.add(step.databaseId);
    }
    for (final id in {
      for (final step in _all<ChangeVectorDatabase>()) step.databaseId,
    }) {
      final own = [
        for (final step in _all<ChangeVectorDatabase>())
          if (step.databaseId == id) step,
      ];
      final now = state.vectors[id]!.settings!;
      await _make(
        own,
        () => source.updateVectorDatabase(id, {
          // The server turns a database on again when it is not told.
          'name': now['name'],
          'enabled': now['enabled'] ?? true,
          for (final step in own) step.setting: step.now,
        }),
      );
    }
    final waiting = <VectorCollectionStep, List<(String, IndexSchema)>>{};
    final remade = <String>{};
    for (final step in _all<RemakeVectorCollection>()) {
      final was = step.server.settings;
      final isMade = await _make(const [], place: '$step', () async {
        await source.deleteVectorCollection(step.databaseId, step.collectionId);
        await source.createVectorCollection(step.databaseId, {
          'collectionId': step.collectionId,
          'name': was['name'],
          'dimension': step.collection.dimension,
          'permissions': permissionsOf(was).toList(),
          'documentSecurity': was['documentSecurity'] ?? false,
          'enabled': was['enabled'] ?? true,
          'description': was['description'] ?? '',
        });
        for (final index in step.kept) {
          await source.createVectorIndex(
            step.databaseId,
            step.collectionId,
            index.key,
            index.schema,
          );
        }
      });
      if (!isMade) {
        absent.add(step.place);
        continue;
      }
      remade.add(step.place);
      waiting[step] = [
        for (final index in step.kept) (index.key, index.schema),
      ];
    }
    for (final step in _all<CreateVectorCollection>()) {
      if (!isReachable(step)) continue;
      final collection = step.collection;
      final isMade = await _make(
        [step],
        () => source.createVectorCollection(step.databaseId, {
          'collectionId': collection.id,
          'name': collection.name ?? collection.id,
          'dimension': collection.dimension,
          'permissions': ?collection.permissions?.toList(),
          'documentSecurity': ?collection.documentSecurity,
          'enabled': ?collection.enabled,
          'description': ?collection.description,
        }),
      );
      if (!isMade) absent.add(step.place);
    }
    for (final place in {
      for (final step in _all<ChangeVectorCollection>())
        if (isReachable(step)) step.place,
    }) {
      final own = [
        for (final step in _all<ChangeVectorCollection>())
          if (step.place == place) step,
      ];
      final ChangeVectorCollection(:databaseId, :collectionId) = own.first;
      await _make(
        own,
        () => source.updateVectorCollection(databaseId, collectionId, {
          // The one the server wants every time.
          'name': state
              .vectors[databaseId]!
              .collections[collectionId]!
              .settings['name'],
          for (final step in own)
            step.setting: switch (step.now) {
              final Set<Object?> values => values.toList(),
              final value => value,
            },
        }),
      );
    }
    for (final step in _all<AddVectorIndex>()) {
      if (!isReachable(step)) continue;
      final isAccepted = await _make(
        const [],
        place: '$step',
        () => source.createVectorIndex(
          step.databaseId,
          step.collectionId,
          step.key,
          step.index,
        ),
      );
      if (isAccepted) waiting[step] = [(step.key, step.index)];
    }
    await _waitForVectors(waiting);
    for (final step in _all<DropVectorIndex>()) {
      if (absent.contains(step.place)) continue;
      // It went with the collection that was made anew.
      if (remade.contains(step.place)) {
        onDone(step);
        continue;
      }
      await _make(
        [step],
        () => source.deleteVectorIndex(
          step.databaseId,
          step.collectionId,
          step.index.key,
        ),
      );
    }
  }

  /// Waits until the server has built the indexes of each step of [waiting].
  Future<void> _waitForVectors(
    Map<VectorCollectionStep, List<(String, IndexSchema)>> waiting,
  ) async {
    final watch = Stopwatch()..start();
    while (waiting.isNotEmpty) {
      for (final MapEntry(key: step, value: indexes)
          in waiting.entries.toList()) {
        final known = {
          if (indexes.isNotEmpty)
            for (final index in indexesOf(
              await source.vectorCollection(
                    step.databaseId,
                    step.collectionId,
                  ) ??
                  const {},
            ))
              index.key: index,
        };
        if (indexes.any(
          (own) => const {null, 'processing'}.contains(known[own.$1]?.status),
        )) {
          continue;
        }
        waiting.remove(step);
        var isBuilt = true;
        for (final (key, schema) in indexes) {
          final index = known[key]!;
          if (index.status == 'available') continue;
          isBuilt = false;
          _failures.add(
            '${step.place}: $schema: the server could not build it: '
            '${index.error.isEmpty ? index.status : index.error}',
          );
          // It would do nothing and keep its name.
          try {
            await source.deleteVectorIndex(
              step.databaseId,
              step.collectionId,
              key,
            );
          } on GenerationException catch (error) {
            _failures.add(
              '${step.place}: the index `$key` that was not built could not '
              'be deleted: ${error.message}',
            );
          }
        }
        if (isBuilt) onDone(step);
      }
      if (waiting.isEmpty) break;
      if (watch.elapsed > patience) {
        _failures.add(
          'Indexes still being built after ${patience.inMinutes} minutes: '
          '${{for (final step in waiting.keys) step.place}.join(', ')}. The '
          'server goes on with them.',
        );
        break;
      }
      await Future<void>.delayed(interval);
    }
  }

  Future<void> _createTable(DeclaredTable table) => source.createTable({
    'tableId': table.id,
    'name': table.name ?? table.id,
    'permissions': ?table.permissions?.toList(),
    'rowSecurity': ?table.rowSecurity,
    'enabled': ?table.enabled,
    'description': ?table.description,
  });

  Future<void> _createBucket(DeclaredBucket bucket) => source.createBucket({
    'bucketId': bucket.id,
    'name': bucket.name ?? bucket.id,
    'permissions': ?bucket.permissions?.toList(),
    ...bucket.settings,
  });

  Future<void> _changeBucket(String id, List<ChangeBucket> changes) {
    final now = state.buckets[id]!;
    return source.updateBucket(id, {
      // The server resets what it is not told.
      'name': now['name'],
      'permissions': permissionsOf(now).toList(),
      for (final key in DeclaredBucket.keys)
        if (now[key] != null) key: now[key],
      for (final change in changes)
        change.setting: switch (change.now) {
          final Set<Object?> values => values.toList(),
          final value => value,
        },
    });
  }

  Future<void> _createColumn(AddColumn step) {
    final shape = step.column.shape;
    return source.createColumn(step.tableId, shape.type, {
      'key': step.column.key,
      'description': ?shape.description,
      if (shape.relation case final relation?) ...{
        'relatedTableId': relation.table,
        'type': relation.kind,
        'onDelete': relation.onDelete,
        'twoWay': relation.twoWay != null,
        'twoWayKey': ?relation.twoWay,
      } else ...{
        'required': shape.isRequired,
        'default': ?shape.defaultValue,
        if (shape.isArray) 'array': true,
        if (shape.encrypt) 'encrypt': true,
        'size': ?shape.size,
        'min': ?shape.min,
        'max': ?shape.max,
        if (shape.type == 'enum') 'elements': shape.elements,
      },
    });
  }

  /// Renames and changes the columns, each in one request.
  Future<void> _changeColumns() async {
    final changed = <(String, String), List<TableStep>>{};
    for (final step in steps) {
      switch (step) {
        case RenameColumn(:final old):
          changed.putIfAbsent((step.tableId, old), () => []).add(step);
        case ChangeColumn(:final serverKey):
          changed.putIfAbsent((step.tableId, serverKey), () => []).add(step);
        default:
      }
    }
    for (final MapEntry(key: (tableId, key), value: own) in changed.entries) {
      await _make(own, () {
        final changes = own.whereType<ChangeColumn>().toList();
        final column = ColumnShape.of(state.tables[tableId]!.column(key)!);
        final shape = changes.fold(
          column,
          (shape, change) => change.applyTo(shape),
        );
        bool has(String property) =>
            changes.any((change) => change.property == property);
        return source.updateColumn(tableId, shape.type, key, {
          'newKey': ?own.whereType<RenameColumn>().firstOrNull?.column.key,
          if (has('description')) 'description': shape.description,
          if (shape.relation case final relation?)
            'onDelete': relation.onDelete
          else ...{
            // The two the server wants every time.
            'required': shape.isRequired,
            'default': shape.defaultValue,
            if (has('size')) 'size': shape.size,
            // A limit left out stays. None is the limit of the type.
            if (has('min')) 'min': shape.min ?? ColumnShape.lowest(shape.type),
            if (has('max')) 'max': shape.max ?? ColumnShape.highest(shape.type),
            if (shape.type == 'enum') 'elements': shape.elements,
          },
        });
      });
    }
  }

  /// Asks for the column of [step]. Returns whether the server took it.
  Future<bool> _isAccepted(AddColumn step) => _make(const [], () async {
    if (step.replacesFailed) {
      await source.deleteColumn(step.tableId, step.column.key);
      await _waitUntil(step.tableId, (columns) {
        return !columns.containsKey(step.column.key);
      });
    }
    await _createColumn(step);
  }, place: '$step');

  /// Waits until [isReady] says so of the columns of the table [tableId], by
  /// key. Returns them, or null when it takes too long.
  Future<Map<String, Map<String, dynamic>>?> _waitUntil(
    String tableId,
    bool Function(Map<String, Map<String, dynamic>> columns) isReady,
  ) async {
    final watch = Stopwatch()..start();
    while (true) {
      final columns = {
        for (final column
            in await source.columns(tableId) ?? const <Map<String, dynamic>>[])
          '${column['key']}': column,
      };
      if (isReady(columns)) return columns;
      if (watch.elapsed > patience) return null;
      await Future<void>.delayed(interval);
    }
  }

  /// Waits until the server has made the columns of [added]: it answers
  /// before it does.
  Future<void> _waitForColumns(List<AddColumn> added) async {
    for (final tableId in {for (final step in added) step.tableId}) {
      final own = [
        for (final step in added)
          if (step.tableId == tableId) step,
      ];
      final columns = await _waitUntil(
        tableId,
        (columns) => own.every(
          (step) => !const {
            null,
            'processing',
          }.contains(columns[step.column.key]?['status']),
        ),
      );
      if (columns == null) {
        _failures.add(
          '$tableId: the columns are still being made after '
          '${patience.inMinutes} minutes. Run the command again later.',
        );
        continue;
      }
      for (final step in own) {
        final column = columns[step.column.key]!;
        if (column['status'] == 'available') {
          onDone(step);
          continue;
        }
        _failures.add(
          '${step.place}: the server could not make the column: '
          '${switch (column['error']) {
            final String error when error.isNotEmpty => error,
            _ => column['status'],
          }}',
        );
        // It holds nothing and would keep its name.
        try {
          await source.deleteColumn(tableId, step.column.key);
        } on GenerationException catch (error) {
          _failures.add(
            '${step.place}: the column that was not made could not be '
            'deleted: ${error.message}',
          );
        }
      }
    }
  }

  Future<void> _createIndexes() async {
    final waiting = <AddIndex>[];
    for (final step in _all<AddIndex>()) {
      if (_absent.contains(step.tableId)) continue;
      try {
        await source.createIndex(
          step.tableId,
          step.key,
          step.index,
          lengths: step.lengths,
        );
        waiting.add(step);
      } on ServerRefusal catch (refusal) {
        if (refusal.isMissingScope) rethrow;
        _failures.add('${step.tableId}: ${step.index}: ${refusal.message}');
      }
    }
    final watch = Stopwatch()..start();
    while (waiting.isNotEmpty) {
      for (final tableId in {for (final step in waiting) step.tableId}) {
        final known = {
          for (final index in indexesOf(
            await source.table(tableId) ?? const {},
          ))
            index.key: index,
        };
        for (final step in [...waiting]) {
          final index = known[step.key];
          if (step.tableId != tableId ||
              // The server answers from a cache that may be a moment behind.
              index == null ||
              index.status == 'processing') {
            continue;
          }
          waiting.remove(step);
          if (index.status == 'available') {
            onDone(step);
            continue;
          }
          _failures.add(
            '$tableId: ${step.index}: the server could not build it: '
            '${index.error.isEmpty ? index.status : index.error}',
          );
          // It would do nothing and keep its name.
          await _dropFailed(tableId, step.key);
        }
      }
      if (waiting.isEmpty) break;
      if (watch.elapsed > patience) {
        _failures.add(
          'Still being built after ${patience.inMinutes} minutes: '
          '${waiting.map((s) => '${s.tableId}.${s.key}').join(', ')}. The '
          'server goes on with them.',
        );
        break;
      }
      await Future<void>.delayed(interval);
    }
  }

  Future<void> _dropFailed(String tableId, String key) async {
    try {
      await source.deleteIndex(tableId, key);
    } on GenerationException catch (error) {
      _failures.add(
        '$tableId: the index `$key` that was not built could not be deleted: '
        '${error.message}',
      );
    }
  }
}
