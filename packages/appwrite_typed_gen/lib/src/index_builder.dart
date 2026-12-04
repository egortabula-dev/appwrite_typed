import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/indexes.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/server.dart';

/// An index to create: the name it gets, and what it is.
typedef PlannedIndex = ({String key, MissingIndex index});

/// An index the server already has, but has not built, where one is missing.
typedef UnbuiltIndex = ({ServerIndex server, MissingIndex index});

/// What to do about the indexes a server does not have.
final class IndexPlan {
  const IndexPlan._({
    required this.create,
    required this.building,
    required this.broken,
  });

  /// The ones to create.
  final List<PlannedIndex> create;

  /// The ones the server is building already.
  final List<UnbuiltIndex> building;

  /// The ones the server could not build. They are in the way of a new one,
  /// and only a person knows whether they may be deleted.
  final List<UnbuiltIndex> broken;

  /// Compares [missing] with what [source] says of their tables.
  static Future<IndexPlan> of(
    List<MissingIndex> missing,
    SchemaSource source,
  ) async {
    final create = <PlannedIndex>[];
    final building = <UnbuiltIndex>[];
    final broken = <UnbuiltIndex>[];
    for (final tableId in {for (final index in missing) index.tableId}) {
      final known = indexesOf(await source.table(tableId) ?? const {});
      // The server takes names apart without their case.
      final taken = {for (final index in known) index.key.toLowerCase()};
      for (final index in missing.where((m) => m.tableId == tableId)) {
        final same = known
            .where((k) => k.status != 'deleting')
            .where((k) => index.needs.every((n) => n.isServedBy(k.schema)))
            .firstOrNull;
        if (same != null) {
          // One that is available was built since the schema was read.
          (const {'processing', 'available'}.contains(same.status)
                  ? building
                  : broken)
              .add((server: same, index: index));
          continue;
        }
        final key = _keyOf(index.schema, taken);
        taken.add(key.toLowerCase());
        create.add((key: key, index: index));
      }
    }
    return IndexPlan._(create: create, building: building, broken: broken);
  }

  /// A name that says what the index is, and that is not one of [taken].
  static String _keyOf(IndexSchema index, Set<String> taken) {
    final name = [
      switch (index.type) {
        IndexSchema.key => 'by',
        IndexSchema.fulltext => 'search',
        final type => type,
      },
      ...index.columns,
    ].join('_').replaceAll(RegExp('[^A-Za-z0-9_]'), '');
    String cut(String suffix) {
      final length = _maxKeyLength - suffix.length;
      return '${name.length > length ? name.substring(0, length) : name}'
          '$suffix';
    }

    var key = cut('');
    for (var i = 2; taken.contains(key.toLowerCase()); i++) {
      key = cut('_$i');
    }
    return key;
  }

  /// The longest name the server takes.
  static const _maxKeyLength = 36;
}

/// Creates the indexes of [plan] with [source] and waits until the server
/// has built them, the ones it was building before included.
///
/// Tells [onBuilt] of each that is ready, and returns what went wrong, one
/// text for each index that is not. An index that cannot be built is deleted
/// again: it would do nothing and keep its name. No other is ever touched.
Future<List<String>> buildIndexes(
  IndexPlan plan,
  HttpSchemaSource source, {
  required void Function(String tableId, String key, IndexSchema index) onBuilt,
  Duration interval = const Duration(seconds: 1),
  Duration patience = const Duration(minutes: 10),
}) async {
  final failures = <String>[];
  final waiting = <({String tableId, String key}), ({bool isOwn})>{
    for (final (:server, :index) in plan.building)
      (tableId: index.tableId, key: server.key): (isOwn: false),
  };
  for (final (:key, :index) in plan.create) {
    try {
      await source.createIndex(index.tableId, key, index.schema);
      waiting[(tableId: index.tableId, key: key)] = (isOwn: true);
    } on ServerRefusal catch (refusal) {
      // None of the others will be let through either.
      if (refusal.isMissingScope) rethrow;
      failures.add('${index.tableId}: ${index.schema}: ${refusal.message}');
    }
  }
  final watch = Stopwatch()..start();
  while (waiting.isNotEmpty) {
    for (final tableId in {for (final index in waiting.keys) index.tableId}) {
      final known = {
        for (final index in indexesOf(await source.table(tableId) ?? const {}))
          index.key: index,
      };
      for (final MapEntry(key: name, value: (:isOwn))
          in waiting.entries.toList()) {
        if (name.tableId != tableId) continue;
        final index = known[name.key];
        // The server answers from a cache that may be a moment behind.
        if (index == null || index.status == 'processing') continue;
        waiting.remove(name);
        if (index.status == 'available') {
          onBuilt(tableId, name.key, index.schema);
          continue;
        }
        final reason = index.error.isEmpty ? index.status : index.error;
        failures.add(
          '$tableId: ${index.schema}: the server could not build it: $reason',
        );
        if (isOwn) await _drop(source, tableId, name.key, failures);
      }
    }
    if (waiting.isEmpty) break;
    if (watch.elapsed > patience) {
      failures.add(
        'Still being built after ${patience.inMinutes} minutes: '
        '${waiting.keys.map((i) => '${i.tableId}.${i.key}').join(', ')}. The '
        'server goes on with them: run the command again later to see how '
        'they ended.',
      );
      break;
    }
    await Future<void>.delayed(interval);
  }
  return failures;
}

Future<void> _drop(
  HttpSchemaSource source,
  String tableId,
  String key,
  List<String> failures,
) async {
  try {
    await source.deleteIndex(tableId, key);
  } on GenerationException catch (error) {
    failures.add(
      '$tableId: the index `$key` that was not built could not be deleted: '
      '${error.message}',
    );
  }
}

/// The page of the console with the indexes of a table.
///
/// A server of one's own has a single region, `default`; in Appwrite Cloud it
/// is the first part of the address of the API.
Uri consoleIndexes({
  required String endpoint,
  required String project,
  required String database,
  required String tableId,
}) {
  final api = Uri.parse(endpoint);
  final region = RegExp(
    r'^(\w+)\.(cloud\.appwrite\.io)$',
  ).firstMatch(api.host);
  return Uri(
    scheme: api.scheme,
    host: region?[2] ?? api.host,
    port: api.hasPort ? api.port : null,
    pathSegments: [
      'console',
      'project-${region?[1] ?? 'default'}-$project',
      'databases',
      'database-$database',
      'table-$tableId',
      'indexes',
    ],
  );
}
