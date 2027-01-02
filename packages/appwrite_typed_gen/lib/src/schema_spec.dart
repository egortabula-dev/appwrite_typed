import 'package:appwrite_typed_gen/src/column_shape.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:appwrite_typed_gen/src/struct_spec.dart';
import 'package:source_span/source_span.dart';

/// The `schema` of the spec: what the server has to have.
///
/// `awgen apply` makes a server so. The snapshot says what a server has, and
/// stays what the packages are generated from; only what it does not have at
/// all is taken from here.
final class DeclaredSchema {
  /// Creates a [DeclaredSchema].
  const DeclaredSchema({
    required this.tables,
    required this.buckets,
    this.vectors = const [],
    this.databaseName,
    this.path,
  });

  /// Reads the schema [yaml]. [path] is the file it is in, when it is not
  /// the spec itself.
  factory DeclaredSchema.read(SpecMap yaml, {String? path}) {
    yaml.keys(
      const {
        // For the editor, in a file of its own.
        r'$schema',
        'database', 'tables', 'buckets', 'vectors',
      },
      hints: const {'collections': 'It is called `tables`.'},
    );
    final problems = yaml.problems;
    final databaseName = problems.guard(() {
      final database = yaml['database']?.map('`schema.database`')
        ?..keys(
          const {'name'},
          hints: const {
            'id':
                'The id of the database is `database` of the spec, or of '
                'each environment.',
          },
        );
      return database?['name']?.name();
    });
    final tables = [
      for (final (id, node) in _entriesOf(yaml, 'tables'))
        ?problems.guard(
          () => DeclaredTable.read(id, node.mapOrEmpty(_ofTable(id.value))),
        ),
    ];
    final buckets = [
      for (final (id, node) in _entriesOf(yaml, 'buckets'))
        ?problems.guard(
          () => DeclaredBucket.read(
            id,
            node.mapOrEmpty('Schema, bucket `$id`'),
          ),
        ),
    ];
    final vectors = [
      for (final (id, node) in _entriesOf(yaml, 'vectors'))
        ?problems.guard(
          () => DeclaredVectorDatabase.read(
            id,
            node.mapOrEmpty('Schema, vector database `$id`'),
          ),
        ),
    ];
    return DeclaredSchema(
      databaseName: databaseName,
      tables: tables,
      buckets: buckets,
      vectors: vectors,
      path: path,
    ).._checkRelations(problems);
  }

  /// The name of the database, when it is given.
  final String? databaseName;

  /// The tables, in the order of the file.
  final List<DeclaredTable> tables;

  /// The buckets, in the order of the file.
  final List<DeclaredBucket> buckets;

  /// The VectorsDB databases, in the order of the file.
  final List<DeclaredVectorDatabase> vectors;

  /// The path of the file the schema is in, as the spec writes it. Null when
  /// the schema is in the spec itself.
  final String? path;

  /// The table [id], when the schema has it.
  DeclaredTable? table(String id) =>
      tables.where((table) => table.id == id).firstOrNull;

  /// The bucket [id], when the schema has it.
  DeclaredBucket? bucket(String id) =>
      buckets.where((bucket) => bucket.id == id).firstOrNull;

  /// The collection [id] of the VectorsDB database [database], when the
  /// schema has it.
  DeclaredVectorCollection? vectorCollection(String database, String id) => [
    for (final own in vectors)
      if (own.id == database)
        for (final collection in own.collections)
          if (collection.id == id) collection,
  ].firstOrNull;

  /// The columns of [table] as the server would describe them, with the
  /// other sides of the relationships other tables describe.
  List<ColumnSchema> columnsOf(DeclaredTable table) => [
    for (final column in table.columns) column.shape.toSchema(column.key),
    ...otherSidesIn(table.id),
  ];

  /// The columns the relationships of the tables make in the table
  /// [tableId], which they point at, as the server would describe them.
  List<ColumnSchema> otherSidesIn(String tableId) => [
    for (final other in tables)
      for (final column in other.columns)
        if (column.shape.relation
            case RelationShape(
                  :final twoWay?,
                  table: final related,
                ) &&
                final relation when related == tableId)
          ColumnShape(
            type: ColumnShape.relationship,
            relation: RelationShape(
              table: other.id,
              kind: relation.kind,
              onDelete: relation.onDelete,
              twoWay: column.key,
              isChild: true,
            ),
          ).toSchema(twoWay),
  ];

  /// Tells [problems] of a relationship described on both sides.
  void _checkRelations(Problems problems) {
    final taken = {
      for (final table in tables)
        table.id: {for (final column in table.columns) column.key},
    };
    for (final table in tables) {
      for (final column in table.columns) {
        final relation = column.shape.relation;
        if (relation == null) continue;
        final at = '${_ofTable(table.id)}, column `${column.key}`';
        final other = relation.twoWay;
        if (other == null || (taken[relation.table]?.add(other) ?? true)) {
          continue;
        }
        problems.add(
          Problem(
            '$at: `twoWay` makes the column `$other` in the table '
            '`${relation.table}`, which has one already. A relationship is '
            'described once, on one side.',
            span: column.span,
          ),
        );
      }
    }
  }
}

/// What is written under [key] of [yaml], with nothing there as none.
List<(SpecText, SpecNode)> _entriesOf(SpecMap yaml, String key) =>
    yaml.problems.guard<List<(SpecText, SpecNode)>?>(
      () => yaml[key]?.mapOrEmpty().entries(),
    ) ??
    const [];

String _ofTable(String id) => 'Schema, table `$id`';

/// A table of the schema.
final class DeclaredTable {
  /// Creates a [DeclaredTable].
  const DeclaredTable({
    required this.id,
    required this.columns,
    this.indexes = const [],
    this.name,
    this.description,
    this.permissions,
    this.rowSecurity,
    this.enabled,
    this.hasQueryIndexes = true,
    this.span,
  });

  /// Reads the table [id].
  factory DeclaredTable.read(SpecText id, SpecMap yaml) {
    _checkId(id, 'table');
    yaml.keys(
      const {
        'name', 'description', 'permissions', 'rowSecurity', 'enabled', //
        'columns', 'indexes', 'queryIndexes',
      },
      hints: const {
        'documentSecurity': 'It is called `rowSecurity`.',
        'attributes': 'It is called `columns`.',
        'files': 'Write `file` at the column.',
        'json': 'Write `json` at the column.',
        'convert': 'Write `convert` at the column.',
      },
    );
    final problems = yaml.problems;
    final columns = [
      for (final (key, node) in _entriesOf(yaml, 'columns'))
        (
          key,
          problems.guard(() => DeclaredColumn.read(id.value, key, node)),
        ),
    ];
    final keys = {for (final (key, _) in columns) key.value};
    for (final (key, column) in columns) {
      final old = column?.renamedFrom;
      if (old == null || !keys.contains(old)) continue;
      problems.add(
        Problem(
          '${_ofTable(id.value)}, column `$key`: `renamedFrom` names '
          '`$old`, which the table still has. Remove one of the two.',
          span: key.span,
        ),
      );
    }
    final byLowerCase = <String>{};
    for (final (key, _) in columns) {
      if (byLowerCase.add(key.value.toLowerCase())) continue;
      problems.add(
        Problem(
          '${_ofTable(id.value)}: the server takes no two columns whose keys '
          'differ in case alone: `$key`.',
          span: key.span,
        ),
      );
    }
    return DeclaredTable(
      id: id.value,
      span: id.span,
      name: problems.guard<String?>(() => yaml['name']?.name()),
      description: problems.guard<String?>(() => yaml['description']?.text()),
      permissions: problems.guard<Set<String>?>(
        () => _permissions(yaml, 'permissions'),
      ),
      rowSecurity: problems.guard<bool?>(
        () => yaml['rowSecurity']?.boolean(),
      ),
      enabled: problems.guard<bool?>(() => yaml['enabled']?.boolean()),
      hasQueryIndexes:
          problems.guard<bool?>(() => yaml['queryIndexes']?.boolean()) ?? true,
      columns: [for (final (_, column) in columns) ?column],
      indexes: [
        for (final node
            in problems.guard<List<SpecNode>?>(
                  () => yaml['indexes']?.list().items,
                ) ??
                const <SpecNode>[])
          ?problems.guard(
            () => DeclaredIndex.read(id.value, node, columns),
          ),
      ],
    );
  }

  /// The id of the table.
  final String id;

  /// The name the console shows. Null leaves it as it is; a new table is
  /// called by its id.
  final String? name;

  /// What the table is for. Null leaves it as it is.
  final String? description;

  /// The permissions of the table the way the server writes them, such as
  /// `read("any")`. Null leaves them as they are.
  final Set<String>? permissions;

  /// Whether rows have permissions of their own. Null leaves it as it is.
  final bool? rowSecurity;

  /// Whether the table can be used. Null leaves it as it is.
  final bool? enabled;

  /// Whether `apply` makes the indexes the queries of the spec are faster
  /// with. The ones a query cannot do without are made anyway.
  final bool hasQueryIndexes;

  /// The columns, all of them.
  final List<DeclaredColumn> columns;

  /// The indexes that do not follow from the queries.
  final List<DeclaredIndex> indexes;

  /// Where the table is named in the file.
  final SourceSpan? span;

  /// The column [key], when the table has it.
  DeclaredColumn? column(String key) =>
      columns.where((column) => column.key == key).firstOrNull;
}

/// A column of the schema: what the server has to have, and what the
/// packages read in it.
final class DeclaredColumn {
  /// Creates a [DeclaredColumn].
  const DeclaredColumn({
    required this.key,
    required this.shape,
    this.renamedFrom,
    this.file,
    this.json,
    this.conversion,
    this.span,
  });

  /// Reads the column [key] of the table [table].
  factory DeclaredColumn.read(String table, SpecText key, SpecNode node) {
    _checkKey(table, key);
    final at = '${_ofTable(table)}, column `$key`';
    if (node is SpecScalar) {
      final type = node.value == null
          ? throw GenerationException(
              '$at needs a type, such as `varchar(255)`.',
              span: key.span,
            )
          : _Type.read(at, node);
      if (type.name == 'enum') {
        node.fail(
          '$at: an enum needs its values: '
          '`{type: ${node.text()}, values: [a, b]}`.',
        );
      }
      return DeclaredColumn(key: key.value, span: key.span, shape: type.shape);
    }
    final yaml = node.map(at);
    return yaml.contains('relation')
        ? DeclaredColumn._relation(at, key, yaml)
        : DeclaredColumn._full(table, at, key, yaml);
  }

  factory DeclaredColumn._relation(String at, SpecText key, SpecMap yaml) {
    yaml.keys(const {
      'relation', 'kind', 'onDelete', 'twoWay', 'description', //
      'renamedFrom',
    });
    String oneOf(SpecNode node, String name, Set<String> known) {
      final value = node.name();
      if (known.contains(value)) return value;
      node.fail(
        '$at: `$name` is one of ${known.join(', ')}, not `$value`.',
        hint: didYouMean(value, known),
      );
    }

    return DeclaredColumn(
      key: key.value,
      span: key.span,
      renamedFrom: yaml['renamedFrom']?.name(),
      shape: ColumnShape(
        type: ColumnShape.relationship,
        description: yaml['description']?.text(),
        relation: RelationShape(
          table: yaml
              .need('relation', '$at: `relation` is the id of a table.')
              .name(),
          kind: oneOf(
            yaml.need(
              'kind',
              '$at needs `kind`: ${RelationShape.kinds.join(', ')}.',
            ),
            'kind',
            RelationShape.kinds,
          ),
          onDelete: switch (yaml['onDelete']) {
            final node? => oneOf(node, 'onDelete', RelationShape.mutations),
            null => 'restrict',
          },
          twoWay: yaml['twoWay']?.name(),
        ),
      ),
    );
  }

  factory DeclaredColumn._full(
    String table,
    String at,
    SpecText key,
    SpecMap yaml,
  ) {
    yaml.keys(
      const {
        'type', 'values', 'min', 'max', 'default', 'encrypt', //
        'description', 'renamedFrom', 'file', 'json', 'convert',
      },
      hints: const {
        'required': 'A column is required unless its type ends with `?`.',
        'array': 'A list is a type with `[]`, such as "varchar(32)[]".',
        'size': 'The length goes with the type, such as `varchar(255)`.',
        'elements': 'It is called `values`.',
        'kind': 'A relationship needs `relation`, the id of a table.',
        'onDelete': 'A relationship needs `relation`, the id of a table.',
        'twoWay': 'A relationship needs `relation`, the id of a table.',
      },
    );
    final typeNode = yaml.need(
      'type',
      '$at needs `type`, such as `varchar(255)`, or `relation`.',
    );
    final type = _Type.read(at, typeNode);
    void onlyFor(String name, bool Function() isAllowed, String what) {
      if (yaml[name] case final node? when !isAllowed()) {
        node.fail('$at: `$name` is for $what, not for `${type.name}`.');
      }
    }

    onlyFor('values', () => type.name == 'enum', 'an enum');
    for (final limit in const ['min', 'max']) {
      onlyFor(
        limit,
        () => ColumnShape.numbers.contains(type.name),
        'a number',
      );
    }
    onlyFor('encrypt', () => ColumnShape.texts.contains(type.name), 'text');
    onlyFor('file', () => ColumnShape.texts.contains(type.name), 'text');
    onlyFor('json', () => ColumnShape.texts.contains(type.name), 'text');
    final elements = [
      if (type.name == 'enum')
        for (final value
            in yaml
                .need('values', '$at: an enum needs `values`.')
                .list()
                .names())
          value.value,
    ];
    if (type.name == 'enum' && elements.isEmpty) {
      yaml['values']!.fail('$at: an enum needs at least one of `values`.');
    }
    if (elements.toSet().length != elements.length) {
      yaml['values']!.fail('$at: `values` lists a value twice.');
    }
    num? limit(String name) => switch (yaml[name]) {
      null => null,
      final node => _number(at, name, type.name, node),
    };
    final min = limit('min');
    final max = limit('max');
    if (min != null && max != null && min > max) {
      yaml['max']!.fail('$at: `max` is less than `min`.');
    }
    Object? defaultValue;
    if (yaml['default'] case final node?) {
      if (!type.isOptional) {
        node.fail(
          '$at: a required column has no default: the server takes none. '
          'Write the type with `?`.',
        );
      }
      if (type.isArray) {
        node.fail('$at: a list has no default: the server takes none.');
      }
      defaultValue = _default(at, type.name, elements, node);
      if (defaultValue case final num value
          when (min != null && value < min) || (max != null && value > max)) {
        node.fail('$at: `default` is outside `min` and `max`.');
      }
    }
    final conversion = switch (yaml['convert']) {
      null => null,
      final node => ConversionSpec.read(table, key, node),
    };
    if (conversion != null) {
      final isUri = conversion.type == 'uri';
      if (!(isUri
              ? const {...ColumnShape.texts, 'url'}
              : const {'integer', 'bigint'})
          .contains(type.name)) {
        yaml['convert']!.fail(
          '$at: `convert` to `${conversion.type}` is for '
          '${isUri ? 'text or a url' : 'a whole number'}, not for '
          '`${type.name}`.',
        );
      }
    }
    final read = [
      for (final name in const ['file', 'json', 'convert'])
        if (yaml[name] case final node?) (name, node),
    ];
    if (read.length > 1) {
      read.last.$2.fail(
        '$at: a column is read one way: `${read.first.$1}` or '
        '`${read.last.$1}`.',
      );
    }
    if (read.firstOrNull case (final name, final node) when name != 'file') {
      if (type.isArray) {
        node.fail('$at: `$name` is for a column that holds one value.');
      }
      if (defaultValue != null && conversion?.type != 'duration') {
        node.fail(
          '$at: a column with `$name` cannot have a default: a value of its '
          'type cannot be written as the constant a default needs.',
        );
      }
    }
    return DeclaredColumn(
      key: key.value,
      span: key.span,
      renamedFrom: yaml['renamedFrom']?.name(),
      file: switch (yaml['file']) {
        null => null,
        final node => SpecText(node.name(), key.span),
      },
      json: switch (yaml['json']) {
        null => null,
        final node => JsonSpec.read(table, key, node),
      },
      conversion: conversion,
      shape: ColumnShape(
        type: type.name,
        size: type.size,
        isArray: type.isArray,
        isRequired: !type.isOptional,
        min: min,
        max: max,
        defaultValue: defaultValue,
        elements: elements,
        encrypt: yaml['encrypt']?.boolean() ?? false,
        description: yaml['description']?.text(),
      ),
    );
  }

  /// A number of a column of [type]. A whole one where it is one.
  static num _number(String at, String name, String type, SpecNode node) =>
      switch (node) {
        SpecScalar(:final int value) => value,
        SpecScalar(:final double value) when type == 'double' => value,
        _ => node.fail(
          '$at: `$name` is a ${type == 'double' ? '' : 'whole '}number.',
        ),
      };

  static Object _default(
    String at,
    String type,
    List<String> elements,
    SpecNode node,
  ) {
    if (ColumnShape.numbers.contains(type)) {
      return _number(at, 'default', type, node);
    }
    if (type == 'boolean') return node.boolean();
    if (ColumnShape.shapes.contains(type)) return _coordinates(at, node);
    final text = type == 'enum' ? node.name() : node.text();
    if (type == 'enum' && !elements.contains(text)) {
      node.fail(
        '$at: `default` is not one of `values`.',
        hint: didYouMean(text, elements),
      );
    }
    if (type == 'datetime' && DateTime.tryParse(text) == null) {
      node.fail(
        '$at: `default` is a moment, such as `"2027-01-31T10:00:00Z"`.',
      );
    }
    return text;
  }

  static List<Object> _coordinates(String at, SpecNode node) => [
    for (final item in node.list().items)
      switch (item) {
        SpecScalar(:final num value) => value,
        SpecList() => _coordinates(at, item),
        _ => item.fail('$at: `default` is a list of coordinates.'),
      },
  ];

  /// The key of the column.
  final String key;

  /// What the column is.
  final ColumnShape shape;

  /// The key the column had before, when `apply` is to rename it.
  final String? renamedFrom;

  /// The bucket of the files the column holds ids of.
  final SpecText? file;

  /// What the JSON the column holds is.
  final JsonSpec? json;

  /// What the packages read the column as.
  final ConversionSpec? conversion;

  /// Where the column is named in the file.
  final SourceSpan? span;
}

/// A type as the schema writes it: `varchar(32)[]?`.
final class _Type {
  const _Type(
    this.name, {
    required this.size,
    required this.isArray,
    required this.isOptional,
  });

  factory _Type.read(String at, SpecNode node) {
    final text = node.text();
    final match = RegExp(
      r'^([A-Za-z]+)(?:\((\d+)\))?(\[\])?(\?)?$',
    ).firstMatch(text);
    if (match == null) {
      node.fail(
        '$at: cannot read the type `$text`. It is a name, a length for '
        '`varchar` and `string`, `[]` for a list and `?` when there may be '
        'no value, in this order: `varchar(32)[]?`.',
      );
    }
    final name = match[1]!;
    if (!ColumnShape.types.contains(name)) {
      node.fail(
        '$at: unknown type `$name`. Known types: '
        '${ColumnShape.types.join(', ')}.',
        hint: switch (name.toLowerCase()) {
          'float' || 'number' => 'A number with a fraction is `double`.',
          'int' => 'It is called `integer`.',
          'bool' => 'It is called `boolean`.',
          'line' => 'It is called `linestring`.',
          'relationship' || 'relation' =>
            'A relationship is `{relation: <table>, kind: manyToOne}`.',
          _ => didYouMean(name, ColumnShape.types),
        },
      );
    }
    final size = match[2] == null ? null : int.tryParse(match[2]!);
    if (ColumnShape.sized.contains(name)) {
      if (size == null || size < 1) {
        node.fail('$at: `$name` needs its length, such as `$name(255)`.');
      }
    } else if (match[2] != null) {
      node.fail('$at: `$name` has no length. Only `varchar` and `string` do.');
    }
    final isArray = match[3] != null;
    if (isArray && ColumnShape.shapes.contains(name)) {
      node.fail('$at: the server has no lists of `$name`.');
    }
    return _Type(
      name,
      size: size,
      isArray: isArray,
      isOptional: match[4] != null,
    );
  }

  final String name;
  final int? size;
  final bool isArray;
  final bool isOptional;

  ColumnShape get shape => ColumnShape(
    type: name,
    size: size,
    isArray: isArray,
    isRequired: !isOptional,
  );
}

/// An index of the schema.
final class DeclaredIndex {
  /// Creates a [DeclaredIndex].
  const DeclaredIndex(
    this.schema, {
    this.lengths = const [],
    this.name,
    this.span,
  });

  /// Reads an index of the table [table] with [columns].
  factory DeclaredIndex.read(
    String table,
    SpecNode node,
    List<(SpecText, DeclaredColumn?)> columns,
  ) {
    final at = '${_ofTable(table)}, an index';
    final SpecNode listed;
    var type = IndexSchema.key;
    var lengths = const <int>[];
    String? name;
    if (node is SpecMap) {
      final short = types
          .where((type) => type != IndexSchema.key)
          .where(node.contains)
          .firstOrNull;
      final yaml = node.map(at)
        ..keys(
          short == null
              ? const {'columns', 'type', 'lengths', 'name'}
              : {short},
          hints: const {
            'key': 'An index of this kind is written as its columns alone.',
            'orders': 'Write the direction at the column: `createdAt desc`.',
          },
        );
      if (short != null) {
        type = short;
        listed = yaml.need(short, '$at: `$short` needs its columns.');
      } else {
        listed = yaml.need(
          'columns',
          '$at needs `columns`, or one of ${types.skip(1).join(', ')} with '
              'its columns.',
        );
        if (yaml['type'] case final node?) {
          type = node.name();
          if (!types.contains(type)) {
            node.fail(
              '$at: `type` is one of ${types.join(', ')}, not `$type`.',
              hint: didYouMean(type, types),
            );
          }
        }
        name = yaml['name']?.name();
        if (yaml['lengths'] case final node?) {
          lengths = [
            for (final item in node.list().items)
              switch (item) {
                SpecScalar(:final int value) when value >= 0 => value,
                _ => item.fail('$at: a length is a whole number.'),
              },
          ];
        }
      }
    } else {
      listed = node;
    }
    final keys = <String>[];
    final descending = <String>{};
    final known = {for (final (key, _) in columns) key.value};
    final items = listed is SpecList ? listed.names() : [listed.located()];
    for (final item in items) {
      final [key, ...rest] = item.value.trim().split(RegExp(r'\s+'));
      final isKnown =
          known.contains(key) ||
          const {r'$id', r'$createdAt', r'$updatedAt'}.contains(key);
      if (!isKnown) {
        throw GenerationException(
          '$at: the table has no column `$key`.',
          span: item.span,
          hint: didYouMean(key, known),
        );
      }
      if (keys.contains(key)) {
        throw GenerationException(
          '$at lists `$key` twice.',
          span: item.span,
        );
      }
      final column = columns
          .where((column) => column.$1.value == key)
          .firstOrNull
          ?.$2;
      if (column?.shape.type == ColumnShape.relationship) {
        throw GenerationException(
          '$at: `$key` is a relationship, and the server makes its index '
          'itself.',
          span: item.span,
        );
      }
      if (rest.length > 1 ||
          (rest.isNotEmpty && !const {'asc', 'desc'}.contains(rest.single))) {
        throw GenerationException(
          '$at: a column is its key, and `desc` after it for the reverse '
          'order: `$key desc`.',
          span: item.span,
        );
      }
      keys.add(key);
      if (rest.firstOrNull == 'desc') {
        if (type != IndexSchema.key && type != IndexSchema.unique) {
          throw GenerationException(
            '$at: a $type index has no order.',
            span: item.span,
          );
        }
        descending.add(key);
      }
    }
    if (keys.isEmpty) listed.fail('$at needs at least one column.');
    if (lengths.isNotEmpty && lengths.length != keys.length) {
      node.fail('$at: `lengths` has one number for each of its columns.');
    }
    return DeclaredIndex(
      IndexSchema(keys, type: type, descending: descending),
      // No length is written as zero.
      lengths: lengths.every((length) => length == 0) ? const [] : lengths,
      name: name,
      span: node.span,
    );
  }

  /// The types of an index.
  static const List<String> types = [
    IndexSchema.key,
    IndexSchema.unique,
    IndexSchema.fulltext,
    'spatial',
    'trigram',
  ];

  /// What the index is.
  final IndexSchema schema;

  /// How much of each column the index holds, when not all.
  final List<int> lengths;

  /// The name to give it, when it matters.
  final String? name;

  /// Where the index is in the file.
  final SourceSpan? span;
}

/// A bucket of the schema.
final class DeclaredBucket {
  /// Creates a [DeclaredBucket].
  const DeclaredBucket({
    required this.id,
    required this.settings,
    this.name,
    this.permissions,
    this.span,
  });

  /// Reads the bucket [id].
  factory DeclaredBucket.read(SpecText id, SpecMap yaml) {
    _checkId(id, 'bucket');
    yaml.keys({'name', 'permissions', ...keys});
    final problems = yaml.problems;
    final settings = <String, Object>{};
    for (final key in keys) {
      problems.guard(() {
        final node = yaml[key];
        if (node == null) return;
        settings[key] = switch (key) {
          'maximumFileSize' => readFileSize('Schema, bucket `$id`', node),
          'allowedFileExtensions' => [
            for (final extension in node.list().names())
              extension.value.toLowerCase(),
          ],
          'description' => node.text(),
          'compression' => switch (node.name()) {
            final value when compressions.contains(value) => value,
            final value => node.fail(
              'Schema, bucket `$id`: `compression` is one of '
              '${compressions.join(', ')}, not `$value`.',
              hint: didYouMean(value, compressions),
            ),
          },
          _ => node.boolean(),
        };
      });
    }
    return DeclaredBucket(
      id: id.value,
      span: id.span,
      name: problems.guard<String?>(() => yaml['name']?.name()),
      permissions: problems.guard<Set<String>?>(
        () => _permissions(yaml, 'permissions'),
      ),
      settings: settings,
    );
  }

  /// The settings of a bucket besides its name and its permissions, as the
  /// server calls them.
  static const keys = [
    'description',
    'fileSecurity',
    'enabled',
    'maximumFileSize',
    'allowedFileExtensions',
    'compression',
    'encryption',
    'antivirus',
    'transformations',
    'stripMetadata',
  ];

  /// How the server can compress the files.
  static const compressions = ['none', 'gzip', 'zstd'];

  /// The id of the bucket.
  final String id;

  /// The name the console shows. Null leaves it as it is; a new bucket is
  /// called by its id.
  final String? name;

  /// The permissions of the bucket the way the server writes them. Null
  /// leaves them as they are.
  final Set<String>? permissions;

  /// The ones of [keys] the schema sets. The others stay as they are.
  final Map<String, Object> settings;

  /// Where the bucket is named in the file.
  final SourceSpan? span;
}

/// A VectorsDB database of the schema.
final class DeclaredVectorDatabase {
  /// Creates a [DeclaredVectorDatabase].
  const DeclaredVectorDatabase({
    required this.id,
    required this.collections,
    this.name,
    this.description,
    this.enabled,
    this.span,
  });

  /// Reads the database [id].
  factory DeclaredVectorDatabase.read(SpecText id, SpecMap yaml) {
    _checkId(id, 'vector database');
    yaml.keys(
      const {'name', 'description', 'enabled', 'collections'},
      hints: const {
        'dimension':
            'A collection goes under `collections` of its database: `vectors: '
            '{<database>: {collections: {<collection>: {dimension: 768}}}}`.',
      },
    );
    final problems = yaml.problems;
    return DeclaredVectorDatabase(
      id: id.value,
      span: id.span,
      name: problems.guard<String?>(() => yaml['name']?.name()),
      description: problems.guard<String?>(() => yaml['description']?.text()),
      enabled: problems.guard<bool?>(() => yaml['enabled']?.boolean()),
      collections: [
        for (final (collection, node) in _entriesOf(yaml, 'collections'))
          ?problems.guard(
            () => DeclaredVectorCollection.read(
              id.value,
              collection,
              node.mapOrEmpty('Schema, vector collection `$id/$collection`'),
            ),
          ),
      ],
    );
  }

  /// The id of the database.
  final String id;

  /// The name the console shows. Null leaves it as it is; a new database is
  /// called by its id.
  final String? name;

  /// What the database is for. Null leaves it as it is.
  final String? description;

  /// Whether the database can be used. Null leaves it as it is.
  final bool? enabled;

  /// The collections, in the order of the file.
  final List<DeclaredVectorCollection> collections;

  /// Where the database is named in the file.
  final SourceSpan? span;
}

/// A vector collection of the schema.
final class DeclaredVectorCollection {
  /// Creates a [DeclaredVectorCollection].
  const DeclaredVectorCollection({
    required this.id,
    required this.dimension,
    this.indexes = const [],
    this.name,
    this.description,
    this.permissions,
    this.documentSecurity,
    this.enabled,
    this.span,
  });

  /// Reads the collection [id] of the database [database].
  factory DeclaredVectorCollection.read(
    String database,
    SpecText id,
    SpecMap yaml,
  ) {
    _checkId(id, 'vector collection');
    yaml.keys(
      const {
        'name', 'description', 'permissions', 'documentSecurity', //
        'enabled', 'dimension', 'indexes',
      },
      hints: const {
        'dimensions': 'It is called `dimension`.',
        'rowSecurity': 'It is called `documentSecurity`.',
        'columns': 'A vector collection has no columns of its own.',
        'metadata':
            'What the metadata holds is said in `vectors` of a package.',
      },
    );
    final problems = yaml.problems;
    final at = 'Schema, vector collection `$database/$id`';
    final node = yaml.need(
      'dimension',
      '$at needs `dimension`: how many numbers a vector has. It is that of '
          'the model that makes the vectors.',
    );
    final dimension = switch (node) {
      SpecScalar(:final int value) when value >= 1 && value <= 16000 => value,
      _ => node.fail('$at: `dimension` is a number from 1 to 16000.'),
    };
    return DeclaredVectorCollection(
      id: id.value,
      span: id.span,
      dimension: dimension,
      name: problems.guard<String?>(() => yaml['name']?.name()),
      description: problems.guard<String?>(() => yaml['description']?.text()),
      permissions: problems.guard<Set<String>?>(
        () => _permissions(yaml, 'permissions'),
      ),
      documentSecurity: problems.guard<bool?>(
        () => yaml['documentSecurity']?.boolean(),
      ),
      enabled: problems.guard<bool?>(() => yaml['enabled']?.boolean()),
      indexes: [
        for (final node
            in problems.guard<List<SpecNode>?>(
                  () => yaml['indexes']?.list().items,
                ) ??
                const <SpecNode>[])
          ?problems.guard(() => _index(at, node, dimension)),
      ],
    );
  }

  static DeclaredIndex _index(String at, SpecNode node, int dimension) {
    if (node case SpecScalar(
      :final String value,
    ) when value.startsWith('hnsw')) {
      if (!measures.contains(value)) {
        node.fail(
          '$at: an index of vectors is one of ${measures.join(', ')}, not '
          '`$value`.',
          hint: didYouMean(value, measures),
        );
      }
      // The server takes it and then fails to build it, without a word.
      if (dimension > maxIndexedDimension) {
        node.fail(
          '$at: the server cannot build an index of vectors with more than '
          '$maxIndexedDimension numbers, and these have $dimension. Without '
          'one a search compares with every document.',
        );
      }
      return DeclaredIndex(
        IndexSchema(const [embeddings], type: value),
        span: node.span,
      );
    }
    var type = IndexSchema.key;
    String? name;
    var listed = node;
    if (node is SpecMap) {
      final yaml = node.map('$at, an index')
        ..keys(const {'type', 'attributes', 'name'});
      listed = yaml.need('attributes', '$at: an index needs `attributes`.');
      name = yaml['name']?.name();
      if (yaml['type'] case final node?) {
        type = node.name();
        if (!types.contains(type)) {
          node.fail(
            '$at: `type` of an index is one of ${types.join(', ')}, not '
            '`$type`.',
            hint: didYouMean(type, types),
          );
        }
        if (measures.contains(type) && dimension > maxIndexedDimension) {
          node.fail(
            '$at: the server cannot build an index of vectors with more than '
            '$maxIndexedDimension numbers, and these have $dimension.',
          );
        }
      }
    }
    final keys = <String>[];
    final descending = <String>{};
    final items = listed is SpecList ? listed.names() : [listed.located()];
    final known = measures.contains(type)
        ? const {embeddings}
        : type == 'object'
        ? const {'metadata'}
        : const {r'$id', r'$createdAt', r'$updatedAt', 'metadata'};
    for (final item in items) {
      final [key, ...rest] = item.value.trim().split(RegExp(r'\s+'));
      if (!known.contains(key)) {
        throw GenerationException(
          key.startsWith('metadata.')
              ? '$at: the server makes no index of a key of the metadata, such '
                    'as `$key`. The one it makes of all of them serves the '
                    'filters.'
              : '$at: an index of the type `$type` takes ${known.join(', ')}, '
                    'not `$key`.',
          span: item.span,
          hint: didYouMean(key, {...known, ...measures}),
        );
      }
      if (keys.contains(key)) {
        throw GenerationException(
          '$at, an index lists `$key` twice.',
          span: item.span,
        );
      }
      if (rest.length > 1 ||
          (rest.isNotEmpty && !const {'asc', 'desc'}.contains(rest.single))) {
        throw GenerationException(
          '$at: the reverse order of an index is `desc` after the key: '
          '`$key desc`.',
          span: item.span,
        );
      }
      keys.add(key);
      if (rest.firstOrNull == 'desc') descending.add(key);
    }
    if (keys.isEmpty) listed.fail('$at: an index needs something to be of.');
    return DeclaredIndex(
      IndexSchema(keys, type: type, descending: descending),
      name: name,
      span: node.span,
    );
  }

  /// What the server calls the vector of a document.
  static const embeddings = 'embeddings';

  /// The name of the index of the metadata every collection is made with.
  static const builtInIndex = '_key_metadata';

  /// The longest vector the server can build an index of.
  static const maxIndexedDimension = 2000;

  /// The types of an index of vectors, one for each measure.
  static const Set<String> measures = {
    'hnsw_cosine',
    'hnsw_dot',
    'hnsw_euclidean',
  };

  /// The types of an index.
  static const Set<String> types = {
    ...measures,
    IndexSchema.key,
    IndexSchema.unique,
    'object',
  };

  /// The id of the collection.
  final String id;

  /// How many numbers a vector has.
  final int dimension;

  /// The name the console shows. Null leaves it as it is; a new collection is
  /// called by its id.
  final String? name;

  /// What the collection is for. Null leaves it as it is.
  final String? description;

  /// The permissions the way the server writes them. Null leaves them as
  /// they are.
  final Set<String>? permissions;

  /// Whether documents have permissions of their own. Null leaves it as it
  /// is.
  final bool? documentSecurity;

  /// Whether the collection can be used. Null leaves it as it is.
  final bool? enabled;

  /// The indexes besides the one of the metadata the server makes.
  final List<DeclaredIndex> indexes;

  /// Where the collection is named in the file.
  final SourceSpan? span;
}

/// How many bytes each unit of a size has.
const Map<String, int> fileSizeUnits = {
  'B': 1,
  'KB': 1000,
  'MB': 1000000,
  'GB': 1000000000,
  'KiB': 1024,
  'MiB': 1024 * 1024,
  'GiB': 1024 * 1024 * 1024,
};

/// A size of a file in bytes: a number, or one with a unit, such as `10MB`.
int readFileSize(String at, SpecNode node) {
  if (node case SpecScalar(:final int value) when value >= 0) return value;
  if (node case SpecScalar(:final String value)) {
    final match = RegExp(r'^(\d+)\s*([A-Za-z]+)$').firstMatch(value.trim());
    if (match != null && fileSizeUnits[match[2]] != null) {
      return int.parse(match[1]!) * fileSizeUnits[match[2]]!;
    }
  }
  node.fail(
    '$at: `maximumFileSize` is a number of bytes, or a number with a unit: '
    '`10MB`. Units: ${fileSizeUnits.keys.join(', ')}.',
  );
}

/// [bytes] as [readFileSize] reads it, with the largest unit that fits.
String writeFileSize(int bytes) {
  for (final unit in const ['GB', 'MB', 'KB']) {
    if (bytes > 0 && bytes % fileSizeUnits[unit]! == 0) {
      return '${bytes ~/ fileSizeUnits[unit]!}$unit';
    }
  }
  return '$bytes';
}

/// The actions the permissions of a table or a bucket give.
const permissionActions = ['read', 'create', 'update', 'delete'];

/// The permissions under [key] of [yaml], as the server writes them.
Set<String>? _permissions(SpecMap yaml, String key) {
  final node = yaml[key];
  // Written with nothing under it, it reads as `{}` would: none.
  if (node == null) return yaml.contains(key) ? const {} : null;
  final map = node.map()
    ..keys(
      const {...permissionActions},
      hints: const {
        'write':
            '`write` gives `create`, `update` and `delete` at once. Name the '
            'ones you mean.',
      },
    );
  final known = RegExp(
    '^(any|guests|users(/(verified|unverified))?|'
    'user:[A-Za-z0-9._-]+(/(verified|unverified))?|'
    'team:[A-Za-z0-9._-]+(/[A-Za-z0-9._-]+)?|'
    r'member:[A-Za-z0-9._-]+|label:[A-Za-z0-9]+)$',
  );
  return {
    for (final action in permissionActions)
      if (map[action] case final roles?)
        for (final role
            in roles is SpecList ? roles.names() : [roles.located()])
          if (known.hasMatch(role.value))
            '$action("$role")'
          else
            throw GenerationException(
              '${map.subject}: cannot read the role `$role`. Known roles: '
              'any, guests, users, users/verified, users/unverified, '
              'user:<id>, team:<id>, team:<id>/<role>, member:<id>, '
              'label:<name>.',
              span: role.span,
              hint: role.value.contains(r'$') || role.value == 'owner'
                  ? 'The schema is of the whole table: a role of one row '
                        'goes to `permissions` of the table of a package.'
                  : null,
            ),
  };
}

void _checkId(SpecText id, String what) {
  if (RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$').hasMatch(id.value)) return;
  throw GenerationException(
    'Schema: `$id` cannot be the id of a $what: it is up to 36 letters, '
    'digits, dots, dashes and underscores, and starts with a letter or a '
    'digit.',
    span: id.span,
  );
}

void _checkKey(String table, SpecText key) {
  if (RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$').hasMatch(key.value)) {
    return;
  }
  throw GenerationException(
    '${_ofTable(table)}: `$key` cannot be the key of a column: it is up to 36 '
    'letters, digits, dots, dashes and underscores, and starts with a letter '
    'or a digit.',
    span: key.span,
  );
}
