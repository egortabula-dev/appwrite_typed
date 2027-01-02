import 'dart:convert';

import 'package:appwrite_typed_gen/src/column_shape.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/indexes.dart';
import 'package:appwrite_typed_gen/src/json_format.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/schema_plan.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';
import 'package:appwrite_typed_gen/src/server.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

/// What the packages say of a column, when they all say the same: the key of
/// the schema it goes to, and its value.
typedef ColumnFact = (String key, Object value);

/// What the packages of [spec] say of the columns under `files`, `json` and
/// `convert`, by table and column.
///
/// A fact is only taken when every package with the column says it: one that
/// reads the column as it is would be changed by it otherwise. [stays] is
/// told of the others, and [moves] of every line the packages no longer need.
Map<(String table, String column), ColumnFact> columnFactsOf(
  ProjectSpec spec, {
  required void Function(String place) moves,
  required void Function(String place) stays,
}) {
  final holders = [
    for (final package in spec.packages)
      for (final table in package.tables)
        (
          name: package.packageName,
          table: table,
          buckets: {for (final bucket in package.buckets) bucket.id},
        ),
    for (final function in spec.allFunctions)
      for (final table in function.uses)
        (
          name: 'the function ${function.id}',
          table: table,
          buckets: {for (final bucket in function.usedBuckets) bucket.id},
        ),
  ];
  final said = <(String, String), Set<String>>{};
  final found = <(String, String), ColumnFact>{};
  for (final holder in holders) {
    final table = holder.table;
    for (final key in {
      ...table.files.keys,
      ...table.json.keys,
      ...table.conversions.keys,
    }) {
      if (table.inherited.contains(key)) continue;
      final fact = _factOf(table, key)!;
      (said[(table.id, key)] ??= {}).add('$fact');
      found[(table.id, key)] = fact;
    }
  }
  final facts = <(String, String), ColumnFact>{};
  for (final MapEntry(key: (tableId, key), value: fact) in found.entries) {
    final with_ = [
      for (final holder in holders)
        if (holder.table.id == tableId &&
            (holder.table.columns?.any((column) => column.value == key) ??
                true))
          holder,
    ];
    final isShared =
        said[(tableId, key)]!.length == 1 &&
        with_.every(
          (holder) =>
              _factOf(holder.table, key) != null ||
              // Without the bucket the column stays plain text there.
              (fact.$1 == 'file' && !holder.buckets.contains(fact.$2)),
        );
    final section = switch (fact.$1) {
      'file' => 'files',
      final section => section,
    };
    for (final holder in with_) {
      if (_factOf(holder.table, key) == null) continue;
      (isShared ? moves : stays)('${holder.name}: $tableId, `$section`, $key');
    }
    if (isShared) facts[(tableId, key)] = fact;
  }
  return facts;
}

ColumnFact? _factOf(TableSpec table, String key) {
  if (table.files[key] case final bucket?) return ('file', bucket.value);
  if (table.json[key] case final json?) {
    return ('json', json.isList ? {'list': json.type} : json.type);
  }
  if (table.conversions[key] case final read?) {
    return (
      'convert',
      read.unit == null ? read.type : {'type': read.type, 'unit': read.unit!},
    );
  }
  return null;
}

/// The `schema` that says what the server with [state] has, as YAML.
///
/// An index that serves one of [needs] is left out: it follows from the
/// queries. [facts] is what the packages say of the columns.
String schemaToYaml(
  ServerState state, {
  List<IndexNeed> needs = const [],
  Map<(String, String), ColumnFact> facts = const {},
}) => [
  if (state.databaseName case final name?)
    'database: {name: ${yamlScalar(name)}}',
  'tables:${state.tables.isEmpty ? ' {}' : ''}',
  for (final table in state.tables.values)
    ..._entry(table.id, tableValue(table, needs: needs, facts: facts), 1),
  if (state.buckets.isNotEmpty) ...[
    'buckets:',
    for (final MapEntry(:key, :value) in state.buckets.entries)
      ..._entry(key, bucketValue(value), 1),
  ],
  if (state.vectors.isNotEmpty) ...[
    'vectors:',
    for (final MapEntry(:key, :value) in state.vectors.entries)
      ..._entry(key, vectorDatabaseValue(value), 1),
  ],
  '',
].join('\n');

/// What the schema says of the server's [table].
Map<String, Object> tableValue(
  ServerTable table, {
  List<IndexNeed> needs = const [],
  Map<(String, String), ColumnFact> facts = const {},
}) {
  final settings = table.settings ?? const {};
  final name = settings['name'];
  final indexes = <String, Object>{
    for (final index in table.indexes)
      if (const {'available', 'processing'}.contains(index.status) &&
          !servesQueries(table.id, index, needs))
        '${index.schema} ${index.lengths}': indexValue(index),
  };
  return {
    if (name is String && name.isNotEmpty && name != table.id) 'name': name,
    if (settings['description'] case final String text when text.isNotEmpty)
      'description': text,
    'permissions': permissionsValue(permissionsOf(settings)),
    'rowSecurity': settings['rowSecurity'] == true,
    if (settings['enabled'] == false) 'enabled': false,
    'columns': {
      for (final column in table.columns)
        // The other side of a relationship is said where the relationship
        // is.
        if (ColumnShape.of(column) case final shape
            when !(shape.relation?.isChild ?? false))
          column.key: columnValue(shape, fact: facts[(table.id, column.key)]),
    },
    if (indexes.isNotEmpty) 'indexes': indexes.values.toList(),
  };
}

/// What the schema says of a column of [shape]: a type, or a mapping.
Object columnValue(ColumnShape shape, {ColumnFact? fact}) {
  if (shape.relation case final relation?) {
    return _Flow({
      'relation': relation.table,
      'kind': relation.kind,
      // Written even where it is the default: what happens to the rows of
      // another table is worth seeing.
      'onDelete': relation.onDelete,
      'twoWay': ?relation.twoWay,
      'description': ?shape.description,
    });
  }
  final settings = <String, Object>{
    'type': shape.notation,
    if (shape.type == 'enum') 'values': shape.elements,
    'min': ?shape.min,
    'max': ?shape.max,
    'default': ?shape.defaultValue,
    if (shape.encrypt) 'encrypt': true,
    'description': ?shape.description,
    if (fact case (final key, final value)) key: value,
  };
  return settings.length == 1 ? shape.notation : settings;
}

/// What the schema says of the permissions the server calls [permissions].
Map<String, Object> permissionsValue(Set<String> permissions) {
  final roles = <String, List<String>>{};
  for (final action in permissionActions) {
    for (final permission in permissions) {
      final match = RegExp(r'^(\w+)\("(.*)"\)$').firstMatch(permission);
      if (match?[1] == action) (roles[action] ??= []).add(match![2]!);
    }
  }
  return roles;
}

/// What the schema says of an [index] of the server.
Object indexValue(ServerIndex index) {
  final schema = index.schema;
  final columns = [
    for (final column in schema.columns)
      if (schema.descending.contains(column)) '$column desc' else column,
  ];
  if (index.lengths.isNotEmpty) {
    return _Flow({
      'columns': columns,
      if (schema.type != IndexSchema.key) 'type': schema.type,
      'lengths': index.lengths,
    });
  }
  return schema.type == IndexSchema.key
      ? (columns.length == 1 ? columns.single : columns)
      : _Flow({schema.type: columns});
}

/// What the schema says of a bucket the server describes as [raw].
Map<String, Object> bucketValue(Map<String, dynamic> raw) => {
  if (raw['name'] case final String name when name != raw[r'$id']) 'name': name,
  'permissions': permissionsValue(permissionsOf(raw)),
  for (final key in DeclaredBucket.keys)
    if (raw[key] case final Object value when value != '')
      key: bucketSettingValue(key, value),
};

/// What the schema says of the VectorsDB database [database] of the server.
Map<String, Object> vectorDatabaseValue(ServerVectorDatabase database) {
  final settings = database.settings ?? const {};
  return {
    if (settings['name'] case final String name when name != database.id)
      'name': name,
    if (settings['description'] case final String text when text.isNotEmpty)
      'description': text,
    if (settings['enabled'] == false) 'enabled': false,
    'collections': {
      for (final MapEntry(:key, :value) in database.collections.entries)
        key: vectorCollectionValue(value),
    },
  };
}

/// What the schema says of a vector collection of the server.
Map<String, Object> vectorCollectionValue(ServerVectorCollection collection) {
  final settings = collection.settings;
  final indexes = <String, Object>{
    for (final index in collection.indexes)
      if (const {'available', 'processing'}.contains(index.status))
        '${index.schema}': vectorIndexValue(index.schema),
  };
  return {
    if (settings['name'] case final String name when name != settings[r'$id'])
      'name': name,
    if (settings['description'] case final String text when text.isNotEmpty)
      'description': text,
    'dimension': collection.dimension,
    'permissions': permissionsValue(permissionsOf(settings)),
    'documentSecurity': settings['documentSecurity'] == true,
    if (settings['enabled'] == false) 'enabled': false,
    if (indexes.isNotEmpty) 'indexes': indexes.values.toList(),
  };
}

/// What the schema says of an [index] of a vector collection.
Object vectorIndexValue(IndexSchema index) {
  if (DeclaredVectorCollection.measures.contains(index.type)) {
    return index.type;
  }
  final attributes = [
    for (final key in index.columns)
      if (index.descending.contains(key)) '$key desc' else key,
  ];
  if (index.type == IndexSchema.key) {
    return attributes.length == 1 ? attributes.single : attributes;
  }
  return _Flow({'type': index.type, 'attributes': attributes});
}

/// The [value] of the setting [key] of a bucket as the schema writes it.
Object bucketSettingValue(String key, Object value) => switch ((key, value)) {
  ('maximumFileSize', final int bytes) => switch (writeFileSize(bytes)) {
    final text when text == '$bytes' => bytes,
    final text => text,
  },
  _ => value,
};

/// A mapping written on one line.
final class _Flow {
  const _Flow(this.values);

  final Map<String, Object> values;
}

/// [key] with [value], [depth] levels deep, as lines of YAML.
List<String> _entry(String key, Object value, int depth) {
  final start = '${'  ' * depth}${yamlScalar(key)}:';
  return switch (value) {
    final Map<String, Object> map when map.isNotEmpty => [
      start,
      for (final MapEntry(:key, :value) in map.entries)
        ..._entry(key, value, depth + 1),
    ],
    final List<Object> items
        when items.any((item) => item is! String && item is! num) =>
      [
        start,
        for (final item in items) '${'  ' * (depth + 1)}- ${_inline(item)}',
      ],
    _ => ['$start ${_inline(value)}'],
  };
}

/// [value] on one line.
String _inline(Object value) {
  switch (value) {
    case _Flow(:final values):
      return _inline(values);
    case final Map<Object?, Object?> map:
      final entries = [
        for (final MapEntry(:key, :value) in map.entries)
          '${yamlScalar(key!)}: ${_inInline(value!)}',
      ];
      return '{${entries.join(', ')}}';
    case final List<Object?> items:
      return '[${[for (final item in items) _inInline(item!)].join(', ')}]';
    default:
      return yamlScalar(value);
  }
}

String _inInline(Object value) => switch (value) {
  final String text => yamlScalar(text, isInFlow: true),
  _ => _inline(value),
};

/// [value] as YAML reads it back. Text is left without quotes where it
/// reads as the same text.
String yamlScalar(Object value, {bool isInFlow = false}) {
  if (value is! String) return '$value';
  final isPlain =
      RegExp(
        r'^[\p{L}\p{N}_$][\p{L}\p{N}_$ ./()\[\]?:-]*$',
        unicode: true,
      ).hasMatch(value) &&
      !value.endsWith(' ') &&
      !value.contains(': ') &&
      !value.endsWith(':') &&
      !(isInFlow && RegExp(r'[\[\]]').hasMatch(value));
  if (isPlain) {
    try {
      if (loadYaml(value) == value) return value;
    } on YamlException {
      // It goes in quotes.
    }
  }
  final escaped = value
      .replaceAll(r'\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r')
      .replaceAll('\t', r'\t');
  return '"$escaped"';
}

/// [value] as a node `yaml_edit` writes on one line: what it makes of a block
/// inside another one is not always YAML.
YamlNode _node(Object value) => loadYamlNode(_inline(value));

/// Whether [step], a difference between a server and the schema, can be
/// taken into the schema. The rest is for `apply`, or for a person.
bool canTake(SchemaStep step) => switch (step) {
  RenameDatabase() ||
  ChangeTable() ||
  ChangeColumn() ||
  DropColumn() ||
  ChangeBucket() ||
  ChangeVectorDatabase() ||
  RemakeVectorCollection() ||
  ChangeVectorCollection() ||
  AddVectorIndex() => true,
  // One the server failed to build is nothing to ask for.
  DropIndex(:final index) || DropVectorIndex(:final index) => isBuilt(index),
  AddColumn(:final column) => column.renamedFrom == null,
  // An index that follows from a query is not in the schema.
  AddIndex(:final queries) => queries.isEmpty,
  RenameColumn() ||
  CreateDatabase() ||
  CreateTable() ||
  CreateBucket() ||
  CreateVectorDatabase() ||
  CreateVectorCollection() => false,
};

/// The text of the file with the schema, [source], after [steps] are taken
/// into it: each is a difference [canTake] says so of.
///
/// Only what differs is written anew, so the comments and the order stay. A
/// file that [isJson] is laid out as awgen writes JSON, and keeps the order.
/// [root] are the keys that lead to the schema in the file. [tables] and
/// [buckets] are added to the schema whole, and so are [collections], the
/// vector ones, each with the id of its database.
String takeIntoSchema(
  String source,
  List<SchemaStep> steps,
  ServerState state, {
  required DeclaredSchema schema,
  bool isJson = false,
  List<String> root = const [],
  Iterable<String> tables = const [],
  Iterable<String> buckets = const [],
  Iterable<(String, String)> collections = const [],
  List<IndexNeed> needs = const [],
  Map<(String, String), ColumnFact> facts = const {},
}) {
  final editor = YamlEditor(
    isJson ? writeJson(jsonDecode(source)) : source,
  );
  YamlNode? at(List<Object> path) {
    final node = editor.parseAt(
      path,
      orElse: () => YamlScalar.wrap(null),
    );
    return node.value == null ? null : node;
  }

  /// Writes [value] at [path], with the mappings that lead to it.
  void set(List<Object> path, Object value) {
    for (var i = 1; i < path.length; i++) {
      final parent = path.take(i).toList();
      if (at(parent) != null) continue;
      editor.update(
        parent,
        _node(
          path
              .skip(i)
              .toList()
              .reversed
              .fold(value, (inner, key) => {'$key': inner}),
        ),
      );
      return;
    }
    editor.update(path, _node(value));
  }

  void remove(List<Object> path) {
    if (at(path) != null) editor.remove(path);
  }

  /// Adds [value] to the indexes at [path].
  void addIndex(List<Object> path, Object value) {
    if (at(path) case YamlList()) {
      editor.appendToList(path, _node(value));
    } else {
      set(path, [value]);
    }
  }

  List<Object> ofCollection(VectorCollectionStep step, String key) => [
    ...root,
    'vectors',
    step.databaseId,
    'collections',
    step.collectionId,
    key,
  ];

  for (final step in steps) {
    switch (step) {
      case RenameDatabase(:final was):
        set([...root, 'database', 'name'], was);
      case ChangeTable(:final tableId, :final setting, :final was):
        set(
          [...root, 'tables', tableId, setting],
          switch (was) {
            final Set<String> permissions => permissionsValue(permissions),
            null => '',
            final value => value,
          },
        );
      case DropColumn(:final tableId, :final key, :final shape):
        set([
          ...root,
          'tables',
          tableId,
          'columns',
          key,
        ], columnValue(shape, fact: facts[(tableId, key)]));
      case AddColumn(:final tableId, :final column):
        remove([...root, 'tables', tableId, 'columns', column.key]);
      case ChangeColumn(:final tableId, :final column):
        _takeColumn(
          step,
          [...root, 'tables', tableId, 'columns', column.key],
          at: at,
          set: set,
          remove: remove,
        );
        // `yaml_edit` puts a new key where the alphabet has it.
        final path = [...root, 'tables', tableId, 'columns', column.key];
        if (at(path) case YamlMap(style: CollectionStyle.FLOW) && final map) {
          const order = ['type', 'values', 'min', 'max', 'default'];
          set(path, {
            for (final key in {
              ...order.where(map.containsKey),
              ...map.keys.cast<String>(),
            })
              key: map[key] as Object,
          });
        }
      case DropIndex(:final tableId, :final index):
        addIndex([...root, 'tables', tableId, 'indexes'], indexValue(index));
      case AddIndex(:final tableId, :final index, :final lengths):
        final path = [...root, 'tables', tableId, 'indexes'];
        final own = schema.table(tableId)!.indexes;
        // The ones before it may be gone already, so it is found anew.
        final listed = [
          for (final index in own) '${index.schema} ${index.lengths}',
        ];
        for (final other in steps.takeWhile((other) => other != step)) {
          if (other is AddIndex && other.tableId == tableId) {
            listed.remove('${other.index} ${other.lengths}');
          }
        }
        final i = listed.indexOf('$index $lengths');
        if (i < 0) break;
        if (at(path) case YamlList(length: 1)) {
          editor.remove(path);
        } else {
          editor.remove([...path, i]);
        }
      case ChangeBucket(:final bucketId, :final setting, :final was):
        set(
          [...root, 'buckets', bucketId, setting],
          switch (was) {
            final Set<String> permissions => permissionsValue(permissions),
            null => '',
            final value => bucketSettingValue(setting, value),
          },
        );
      case ChangeVectorDatabase(
        :final databaseId,
        :final setting,
        :final was,
      ):
        set([...root, 'vectors', databaseId, setting], was ?? '');
      case RemakeVectorCollection(:final server):
        set(ofCollection(step, 'dimension'), server.dimension);
      case ChangeVectorCollection(:final setting, :final was):
        set(
          ofCollection(step, setting),
          switch (was) {
            final Set<String> permissions => permissionsValue(permissions),
            final value => value ?? '',
          },
        );
      case DropVectorIndex(:final index):
        addIndex(ofCollection(step, 'indexes'), vectorIndexValue(index.schema));
      case AddVectorIndex(:final databaseId, :final collectionId, :final index):
        final listed = [
          for (final own
              in schema.vectorCollection(databaseId, collectionId)!.indexes)
            '${own.schema}',
        ];
        for (final other in steps.takeWhile((other) => other != step)) {
          if (other is AddVectorIndex && other.place == step.place) {
            listed.remove('${other.index}');
          }
        }
        final i = listed.indexOf('$index');
        if (i < 0) break;
        final path = ofCollection(step, 'indexes');
        if (at(path) case YamlList(length: 1)) {
          editor.remove(path);
        } else {
          editor.remove([...path, i]);
        }
      case RenameColumn() ||
          CreateDatabase() ||
          CreateTable() ||
          CreateBucket() ||
          CreateVectorDatabase() ||
          CreateVectorCollection():
        throw StateError('`$step` cannot be taken into the schema.');
    }
  }
  for (final id in tables) {
    set([...root, 'tables', id], const <String, Object>{});
  }
  for (final id in buckets) {
    set([...root, 'buckets', id], const <String, Object>{});
  }
  for (final (database, id) in collections) {
    set([
      ...root,
      'vectors',
      database,
      'collections',
      id,
    ], const <String, Object>{});
  }
  var text = '$editor';
  for (final id in tables) {
    text = _unfold(text, [
      ...root,
      'tables',
      id,
    ], tableValue(state.tables[id]!, needs: needs, facts: facts));
  }
  for (final id in buckets) {
    text = _unfold(
      text,
      [...root, 'buckets', id],
      bucketValue(state.buckets[id]!),
    );
  }
  for (final (database, id) in collections) {
    text = _unfold(
      text,
      [...root, 'vectors', database, 'collections', id],
      vectorCollectionValue(state.vectors[database]!.collections[id]!),
    );
  }
  return isJson ? yamlToJson(text) : text;
}

/// [source] with the empty mapping at [path] replaced by [value], written as a
/// block, or on one line inside a mapping that is.
String _unfold(String source, List<String> path, Map<String, Object> value) {
  var node = loadYamlNode(source);
  late YamlNode key;
  var isBlock = true;
  for (final step in path) {
    final map = node as YamlMap;
    isBlock = isBlock && map.style != CollectionStyle.FLOW;
    key = map.nodes.keys.cast<YamlNode>().firstWhere(
      (key) => '${key.value}' == step,
    );
    node = map.nodes[key]!;
  }
  final lines = _entry(path.last, value, 0);
  final indent = ' ' * key.span.start.column;
  return source.replaceRange(
    key.span.start.offset,
    node.span.end.offset,
    isBlock
        ? [
            lines.first,
            for (final line in lines.skip(1)) '$indent$line',
          ].join('\n')
        : '${yamlScalar(path.last)}: ${_inline(value)}',
  );
}

/// Takes one property of a column: the rest of what is written stays.
void _takeColumn(
  ChangeColumn step,
  List<Object> path, {
  required YamlNode? Function(List<Object> path) at,
  required void Function(List<Object> path, Object value) set,
  required void Function(List<Object> path) remove,
}) {
  final server = step.server;
  final now = at(path);
  final isRelation = server.relation != null;
  final wasRelation = now is YamlMap && now.containsKey('relation');
  if (isRelation != wasRelation) {
    set(path, columnValue(server));
    return;
  }
  final property = step.property;
  if (property == 'type') {
    final fresh = switch (columnValue(server)) {
      final Map<String, Object> settings => settings,
      final type => {'type': type},
    };
    if (now is! YamlMap) {
      set(path, columnValue(server));
      return;
    }
    for (final key in now.keys.cast<String>().toList()) {
      // What the packages read in the column is not the server's to say.
      if (fresh.containsKey(key) ||
          const {'file', 'json', 'convert'}.contains(key)) {
        continue;
      }
      remove([...path, key]);
    }
    fresh.forEach((key, value) => set([...path, key], value));
    return;
  }
  final typePath = now is YamlMap ? [...path, 'type'] : path;
  if (property == 'size' || property == 'required') {
    final type = '${at(typePath)!.value}';
    set(
      typePath,
      property == 'size'
          ? type.replaceFirst(RegExp(r'\(\d+\)'), '(${server.size})')
          : server.isRequired
          ? type.replaceFirst('?', '')
          : '$type?',
    );
    if (property == 'size') return;
    if (now is YamlMap && server.defaultValue == null) {
      remove([...path, 'default']);
    }
    if (server.defaultValue == null) return;
  }
  final key = property == 'required' ? 'default' : property;
  final value = switch (key) {
    'encrypt' => server.encrypt ? true : null,
    'values' => server.elements,
    'default' => server.defaultValue,
    _ => step.was,
  };
  if (now is! YamlMap) {
    if (value != null) set(path, {'type': '${at(path)!.value}', key: value});
  } else if (value == null) {
    remove([...path, key]);
  } else {
    set([...path, key], value);
  }
}

/// [spec], the text of a spec file, with the file [path] named under [key]
/// among its first lines. The rest of the text stays as it is.
String nameSchemaFile(
  String spec,
  String path, {
  String key = 'schema',
  bool isJson = false,
}) {
  final root =
      loadYamlNode(
            // Only the places matter, and no escape may move them.
            isJson
                ? spec.replaceAllMapped(
                    RegExp(r'\\(?:u[0-9a-fA-F]{4}|.)'),
                    (match) => 'x' * match[0]!.length,
                  )
                : spec,
          )
          as YamlMap;
  final before = [
    for (final key in const [
      'appwrite',
      'endpoint',
      'project',
      'database',
      'pullFrom',
      'snapshot',
      'schema',
    ])
      if (root.nodes[key] case final node?) node.span.end,
  ]..sort();
  if (before.isEmpty) {
    throw const GenerationException('The spec needs a `appwrite` value.');
  }
  if (isJson) {
    final first = root.nodes.keys.cast<YamlNode>().first.span.start;
    final isOnOneLine = first.line == root.span.start.line;
    return spec.replaceRange(
      before.last.offset,
      before.last.offset,
      [
        ',',
        if (isOnOneLine)
          ' '
        else
          '\n${spec.substring(first.offset - first.column, first.offset)}',
        '${jsonEncode(key)}: ${jsonEncode(path)}',
      ].join(),
    );
  }
  final lines = spec.split('\n')
    ..insert(before.last.line + 1, '$key: ${yamlScalar(path)}');
  return lines.join('\n');
}
