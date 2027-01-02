import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:appwrite_typed_gen/src/column_shape.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/json_format.dart';
import 'package:appwrite_typed_gen/src/pending.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:path/path.dart' as p;

typedef _Json = Map<String, Object?>;

/// The path of the JSON schema an editor checks the spec at [specPath] with:
/// next to the spec, and called after it.
String editorSchemaPath(String specPath) =>
    p.setExtension(specPath, '.schema.json');

/// The address of the schema of the spec at [specPath], for a file next to
/// it. [part] is the place in the schema that describes a file of its own,
/// such as `settings`.
String editorSchemaAddress(String specPath, {String? part}) => [
  './${p.basename(editorSchemaPath(specPath))}',
  if (part != null) '#/\$defs/$part',
].join();

/// The comment that tells an editor of the schema of the YAML spec at
/// [specPath], or of a [part] of it.
///
/// It is the form JetBrains has made, which the language server of YAML
/// understands too, and with it VS Code and the others.
String editorSchemaComment(String specPath, {String? part}) =>
    '# \$schema: ${editorSchemaAddress(specPath, part: part)}';

/// What a person puts at the start of the spec at [specPath] to have hints in
/// the editor, and where: a comment in YAML, a key in JSON.
({String line, String place}) editorSchemaLine(String specPath) =>
    isJsonFile(specPath)
    ? (
        line: '"\$schema": ${jsonEncode(editorSchemaAddress(specPath))},',
        place: 'as the first key',
      )
    : (line: editorSchemaComment(specPath), place: 'on the first line');

/// Whether the spec at [specPath], with the text [source], names a schema for
/// an editor: in the comments it starts with, or in JSON under a key.
bool namesEditorSchema(String specPath, String source) => isJsonFile(specPath)
    ? (jsonDecode(source) as _Json).containsKey(r'$schema')
    : const LineSplitter()
          .convert(source)
          .takeWhile((line) => line.trim().isEmpty || line.startsWith('#'))
          .any(
            RegExp(
              r'^#\s*(yaml-language-server:\s*)?\$schema[:=]',
            ).hasMatch,
          );

/// The JSON schema of any spec, `spec.schema.json` of this package.
///
/// It says which keys there are, and nothing of a project.
String baseSpecSchema() {
  final library = Isolate.resolvePackageUriSync(
    Uri.parse('package:appwrite_typed_gen/appwrite_typed_gen.dart'),
  );
  final file = library == null || !library.isScheme('file')
      ? null
      : File(
          p.join(p.dirname(p.dirname(p.fromUri(library))), 'spec.schema.json'),
        );
  if (file == null || !file.existsSync()) {
    throw const GenerationException(
      'awgen does not find its own `spec.schema.json`, which the hints of the '
      'editor are made from. Run awgen as `dart run appwrite_typed_gen:awgen` '
      'or after `dart pub global activate`, not as a file compiled from it.',
    );
  }
  return file.readAsStringSync();
}

/// The JSON schema of the spec of one project, on one line.
///
/// It is the schema of any spec, and with it the names the project has: the
/// tables, columns, relationships, buckets and vector collections of
/// [snapshot], the structs and the environments of [spec].
///
/// A table the snapshot does not have is not a mistake: the schema may have
/// it, and the server not yet. Neither is a struct or an environment, which
/// were perhaps written a moment ago. A column a known table does not have
/// is one, as it is for `generate`.
///
/// What the packages name and only the `schema` has is known as the schema
/// describes it: that is what they are generated from.
String editorSchemaOf(ProjectSpec spec, Snapshot? snapshot) {
  final schema = jsonDecode(baseSpecSchema()) as _Json;
  _Hints(schema, spec, withPending(spec, snapshot)).add();
  return '${jsonEncode({
    r'$schema': schema.remove(r'$schema'),
    r'$comment': 'Written by awgen for the editor. Do not edit.',
    ...schema,
  })}\n';
}

final class _Hints {
  _Hints(this.root, this.spec, Snapshot snapshot)
    : defs = root[r'$defs']! as _Json,
      tables = {
        for (final table in snapshot.tables) table.id: table,
      },
      buckets = [
        for (final bucket in snapshot.buckets) bucket.id,
      ],
      vectors = snapshot.vectors;

  final _Json root;
  final _Json defs;
  final ProjectSpec spec;

  /// The tables of the snapshot by id.
  final Map<String, TableSchema> tables;
  final List<String> buckets;
  final List<VectorCollectionSchema> vectors;

  /// The names of the structs of the spec.
  late final List<String> structs = [
    for (final struct
        in spec.packages.firstOrNull?.structs ?? const <StructSpec>[])
      struct.name,
  ];

  /// The tables and buckets the schema has and neither the snapshot nor a
  /// package does.
  late final List<String> comingTables = [
    for (final table in spec.schema?.tables ?? const <DeclaredTable>[])
      if (!tables.containsKey(table.id)) table.id,
  ];
  late final List<String> comingBuckets = [
    for (final bucket in spec.schema?.buckets ?? const <DeclaredBucket>[])
      if (!buckets.contains(bucket.id)) bucket.id,
  ];

  void add() {
    // Before the definitions of the tables are made from the common one.
    _nameStructs();
    for (final table in tables.values) {
      defs['columns.${table.id}'] = _columns(table);
      defs['condition.${table.id}'] = _condition(table);
      defs['relationLoad.${table.id}'] = _relationLoad(table);
      defs['table.${table.id}'] = _table(table);
    }
    final properties = _map(root, ['properties']);
    for (final holder in [
      properties,
      _map(properties, ['packages', 'additionalProperties', 'properties']),
    ]) {
      _list(_map(holder, ['tables']), {
        for (final id in tables.keys) id: _ref('table.$id'),
        for (final id in comingTables) id: _ref('table'),
      });
    }
    _list(_map(defs, ['buckets']), {
      for (final id in [...buckets, ...comingBuckets])
        id: _ref('buckets/additionalProperties'),
    });
    _list(_map(defs, ['vectors']), {
      for (final collection in vectors)
        collection.id: _ref('vectors/additionalProperties'),
    });
    _nameFunctions();
    final aliases = _map(defs, [
      'joins', 'additionalProperties', 'properties', //
    ]);
    aliases['table'] = _suggest(
      [...tables.keys, ...comingTables],
      aliases['table'],
    );
    // Files of their own are checked with these two. The language server of
    // YAML adds to such a part what the whole schema says and the part does
    // not: that a spec needs `appwrite` and a package.
    for (final part in const ['schema', 'settings']) {
      _map(defs, [part]).addAll({
        'required': <Object?>[],
        'oneOf': [true],
      });
    }
    final environments = [for (final it in spec.environments) it.name];
    if (environments.isNotEmpty) {
      properties['pullFrom'] = _suggest(environments, properties['pullFrom']);
      _nameEnvironments(defs['settings'], environments);
    }
  }

  /// What a function uses and which tables it gets the events of.
  void _nameFunctions() {
    final function = _map(defs, [
      'functions', 'additionalProperties', 'properties', //
    ]);
    const path = r'#/$defs/functions/additionalProperties/properties';
    final used = _map(function, ['uses', 'properties', 'tables']);
    final usedTable = jsonEncode(used['additionalProperties']);
    _list(used, {
      // An operation list, or the settings of this very table.
      for (final id in tables.keys)
        id: jsonDecode(
          usedTable.replaceAll(
            jsonEncode(_ref('table')),
            jsonEncode(_ref('table.$id')),
          ),
        ),
      for (final id in comingTables)
        id: {r'$ref': '$path/uses/properties/tables/additionalProperties'},
    });
    _list(_map(function, ['uses', 'properties', 'buckets']), {
      for (final id in [...buckets, ...comingBuckets])
        id: {r'$ref': '$path/uses/properties/buckets/additionalProperties'},
    });
    _list(_map(function, ['events']), {
      for (final id in [...tables.keys, ...comingTables])
        id: {r'$ref': '$path/events/additionalProperties'},
    });
  }

  /// Offers the names of the structs wherever one is written.
  void _nameStructs() {
    if (structs.isEmpty) return;
    const plain = ['string', 'int', 'double', 'bool'];
    final json = _map(defs, [
      'table', 'properties', 'json', 'additionalProperties', //
    ]);
    final field = _map(root, [
      'properties', 'structs', 'additionalProperties', //
      'additionalProperties',
    ]);
    final value = _map(defs, ['functionValue']);
    for (final (holder, names, lists) in [
      (json, structs, const ['list']),
      (value, structs, const ['list']),
      (field, [...plain, ...structs], const ['type', 'list']),
    ]) {
      final options = holder['oneOf']! as List<Object?>;
      options[0] = _suggest(names, options[0]);
      final full = _map(options[1]! as _Json, ['properties']);
      for (final key in lists) {
        full[key] = _suggest([
          ...plain,
          if (key == 'type') 'enum',
          ...structs,
        ], full[key]);
      }
    }
    final vector = _map(defs, [
      'vectors', 'additionalProperties', 'properties', //
    ]);
    vector['metadata'] = _suggest(structs, vector['metadata']);
  }

  /// Offers [environments] wherever a setting is given for each of them.
  void _nameEnvironments(Object? node, List<String> environments) {
    switch (node) {
      case final List<Object?> nodes:
        for (final node in nodes) {
          _nameEnvironments(node, environments);
        }
      case final _Json node:
        if (node case {
          'description': 'For each environment.',
          'additionalProperties': final Object value,
        }) {
          _list(node, {for (final name in environments) name: value});
        }
        for (final child in node.values) {
          _nameEnvironments(child, environments);
        }
    }
  }

  _Json _table(TableSchema table) {
    final result = _copy(defs['table'])!;
    final properties = _map(result, ['properties']);
    final keys = _ref('columns.${table.id}');
    _map(properties, ['columns'])['items'] = keys;
    _map(properties, ['where'])['items'] = _ref('condition.${table.id}');
    _relations(properties, table);
    for (final key in const ['files', 'json', 'convert']) {
      final holder = _map(properties, [key]);
      final value = key == 'files'
          ? _suggest(
              [...buckets, ...comingBuckets],
              holder['additionalProperties'],
            )
          : holder['additionalProperties'];
      holder['additionalProperties'] = false;
      holder['properties'] = {
        for (final column in table.columns)
          if (column.type != ColumnShape.relationship &&
              // What `files` and `json` are for is kept as text.
              (key == 'convert' || ColumnShape.texts.contains(column.type)))
            column.key: {
              'description': _describe(column),
              'allOf': [value],
            },
      };
    }

    final relationships = [
      for (final column in table.columns)
        if (column.type == ColumnShape.relationship)
          (column.key, _describe(column)),
    ];
    if (relationships.isNotEmpty) {
      _map(properties, ['createWith'])['items'] = _choice(relationships);
    }
    final enums = _map(properties, ['enums']);
    final own = enums['additionalProperties'];
    enums['additionalProperties'] = false;
    enums['properties'] = {
      for (final column in table.columns)
        if (column.elements.isNotEmpty)
          column.key: {
            'description': _describe(column),
            'allOf': [own],
            'properties': {
              'constants': {
                'propertyNames': {'enum': column.elements},
              },
            },
          },
    };

    final query = _map(properties, [
      'queries', 'additionalProperties', 'properties', //
    ]);
    _map(query, ['columns'])['items'] = keys;
    _map(query, ['where'])['items'] = _ref('condition.${table.id}');
    _map(query, ['orderBy'])['items'] = _order(table);
    _relations(query, table);
    final by = _choice([
      (r'$id', 'the id of the row'),
      for (final column in table.columns)
        if (column.type != ColumnShape.relationship)
          (column.key, _describe(column)),
    ]);
    final options = _map(query, ['by'])['oneOf']! as List<Object?>;
    options[0] = by;
    (options[1]! as _Json)['items'] = by;

    final stream = _map(properties, [
      'streams', 'additionalProperties', 'properties', //
    ]);
    _map(stream, ['where'])['items'] = _ref('condition.${table.id}');
    final live = _map(properties, [
      'liveQueries', 'additionalProperties', 'properties', //
    ]);
    _map(live, ['where'])['items'] = _ref('condition.${table.id}');
    _map(live, ['orderBy'])['items'] = _order(table);
    final aggregate = _map(properties, [
      'aggregates', 'additionalProperties', 'properties', //
    ]);
    _map(aggregate, ['where'])['items'] = _ref('condition.${table.id}');
    _map(aggregate, ['groupBy'])['items'] = _orJoined(_sortable(table));
    // What is the same for every table is there once.
    final common = _map(defs, ['table', 'properties']);
    for (final key in properties.keys.toList()) {
      if (jsonEncode(properties[key]) == jsonEncode(common[key])) {
        properties[key] = _ref('table/properties/$key');
      }
    }
    return result;
  }

  /// The relationships of [table] under `relations` of [holder].
  void _relations(_Json holder, TableSchema table) {
    final relations = _map(holder, ['relations']);
    final any = relations['additionalProperties'];
    relations['additionalProperties'] = false;
    relations['properties'] = {
      for (final column in table.columns)
        if (column.type == ColumnShape.relationship)
          column.key: {
            'description': _describe(column),
            'allOf': [
              if (tables.containsKey(column.relatedTable))
                _ref('relationLoad.${column.relatedTable}')
              else
                any,
            ],
          },
    };
  }

  /// How much of a related row of [table] is loaded.
  _Json _relationLoad(TableSchema table) {
    final result = _copy(defs['relationLoad'])!;
    final options = result['oneOf']! as List<Object?>;
    final keys = {
      'anyOf': [
        _ref('columns.${table.id}'),
        _choice(const [
          (r'$id', 'always read; alone, it says that only the id is'),
          (r'$createdAt', 'every row has it'),
          (r'$updatedAt', 'every row has it'),
        ]),
      ],
    };
    (options[1]! as _Json)['items'] = keys;
    final full = _map(options[2]! as _Json, ['properties']);
    final columns = _map(full, ['columns'])['oneOf']! as List<Object?>;
    (columns[1]! as _Json)['items'] = keys;
    _relations(full, table);
    _map(full, ['where'])['items'] = _ref('condition.${table.id}');
    _map(full, ['orderBy'])['items'] = _order(table);
    return result;
  }

  /// A filter on [table]. What is inside the text cannot be checked; an
  /// editor offers the columns to start it with.
  _Json _condition(TableSchema table) {
    final common = jsonEncode(defs['condition']).replaceAll(
      jsonEncode(_ref('condition')),
      jsonEncode(_ref('condition.${table.id}')),
    );
    final result = jsonDecode(common) as _Json;
    ((result['oneOf']! as List<Object?>)[0]! as _Json)['examples'] = [
      for (final column in table.columns) column.key,
      ..._systemColumns,
    ];
    return result;
  }

  _Json _columns(TableSchema table) => _choice([
    for (final column in table.columns) (column.key, _describe(column)),
  ]);

  List<(String, String)> _sortable(TableSchema table) => [
    for (final column in table.columns)
      if (column.type != ColumnShape.relationship)
        (column.key, _describe(column)),
    for (final key in _systemColumns) (key, 'every row has it'),
  ];

  /// An item of `orderBy`.
  _Json _order(TableSchema table) {
    final columns = _sortable(table);
    const directions = {
      'enum': ['asc', 'desc'],
    };
    return {
      'oneOf': [
        _orJoined([...columns, ('random', 'in no order')]),
        {
          'type': 'object',
          'minProperties': 1,
          'maxProperties': 1,
          'properties': {
            for (final (key, description) in columns)
              key: {'description': description, ...directions},
          },
          'patternProperties': {_joined: directions},
          'additionalProperties': false,
        },
      ],
    };
  }

  /// One of [names], or a column of a joined table.
  _Json _orJoined(List<(String, String)> names) => {
    'anyOf': [
      _choice(names),
      {'type': 'string', 'pattern': _joined},
    ],
  };

  static const _joined = r'^[a-z][A-Za-z0-9]*\.\S+$';
  static const _systemColumns = [r'$id', r'$createdAt', r'$updatedAt'];

  static String _describe(ColumnSchema column) => [
    if (column.type == ColumnShape.relationship)
      '${column.isToMany ? 'many rows' : 'a row'} of `${column.relatedTable}`'
    else if (column.format == 'enum')
      '${ColumnShape.of(column).notation}: ${column.elements.join(', ')}'
    else
      ColumnShape.of(column).notation,
    if (column.description.isNotEmpty) column.description,
  ].join(' — ');

  static _Json _choice(List<(String, String)> names) => {
    'enum': [for (final (name, _) in names) name],
    'enumDescriptions': [for (final (_, text) in names) text],
  };

  /// [schema], with [names] offered by the editor. What is not among them
  /// stays as right as it was.
  static Object? _suggest(List<String> names, Object? schema) => names.isEmpty
      ? schema
      : {
          if (schema case {'description': final Object description})
            'description': description,
          'anyOf': [
            {'enum': names},
            schema,
          ],
        };

  /// Adds [entries] to the keys [holder], a mapping by names, offers.
  static void _list(_Json holder, Map<String, Object?> entries) {
    if (entries.isNotEmpty) holder['properties'] = entries;
  }

  static _Json _ref(String name) => {r'$ref': '#/\$defs/$name'};

  static _Json? _copy(Object? json) => jsonDecode(jsonEncode(json)) as _Json?;

  static _Json _map(_Json from, List<String> path) =>
      path.fold(from, (at, key) => at[key]! as _Json);
}
