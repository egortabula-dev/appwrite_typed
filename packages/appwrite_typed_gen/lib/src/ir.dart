import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// What a column holds, as far as code generation is concerned.
enum Kind {
  /// Any text column.
  string,

  /// `integer` and `bigint`.
  integer,

  /// `double`.
  float,

  /// `boolean`.
  boolean,

  /// `datetime`.
  datetime,

  /// A string column with the `enum` format.
  enumeration,

  /// A relationship holding at most one related row.
  relation,
}

/// A column resolved to Dart names and types.
class ColumnIR {
  /// Creates a [ColumnIR].
  ColumnIR({
    required this.schema,
    required this.kind,
    required this.owner,
    this.related,
  });

  /// The server description of the column.
  final ColumnSchema schema;

  /// The bucket whose file ids the column holds, when the spec says it holds
  /// them.
  BucketSpec? bucket;

  /// What the column holds.
  final Kind kind;

  /// The table the column belongs to.
  final TableIR owner;

  /// The table a relationship points at.
  final TableIR? related;

  /// The column key.
  String get key => schema.key;

  /// The Dart field name.
  String get name => camel(key);

  /// Whether the column holds a list.
  ///
  /// True for an array column and for a relationship to many rows.
  bool get isArray => schema.isArray || schema.isToMany;

  /// The default value usable as a Dart constant, if any.
  Object? get defaultValue =>
      kind == Kind.datetime || isArray ? null : schema.defaultValue;

  /// Whether the server accepts no value for the column.
  bool get isNullableOnServer =>
      !schema.isRequired && schema.defaultValue == null && !isArray;

  /// Whether a row read from the server always has a value.
  bool get isPresent => !isNullableOnServer;

  /// Whether a new row must provide the value.
  bool get isRequiredOnCreate =>
      schema.isRequired && defaultValue == null && !isArray;

  /// The name of the generated enum.
  String get enumName => '${owner.model}${pascal(key)}';

  /// The Dart type of one value when writing or filtering. For a
  /// relationship this is the id of the related row; what a read gives
  /// depends on the view, see [ViewIR.readType].
  String get writeType => switch (kind) {
    Kind.string => bucket?.idType ?? 'String',
    Kind.integer => 'int',
    Kind.float => 'double',
    Kind.boolean => 'bool',
    Kind.datetime => 'DateTime',
    Kind.enumeration => enumName,
    Kind.relation => related!.idType,
  };

  /// The Dart type of one value as a read gives it, for a column that is
  /// not a relationship. A value of an enum is read as an `EnumValue`: the
  /// server may hold a value this package was not generated with.
  String get readType =>
      kind == Kind.enumeration ? 'EnumValue<$enumName>' : writeType;

  /// The Dart constant for [defaultValue] in a model a read fills.
  String get readDefaultLiteral =>
      kind == Kind.enumeration ? 'KnownValue($defaultLiteral)' : defaultLiteral;

  /// The expression that turns the Dart [value] into what the server takes.
  String encode(String value) => switch (kind) {
    Kind.datetime => '$value.toUtc().toIso8601String()',
    Kind.enumeration => '$value.value',
    Kind.relation => '$value.value',
    _ => value,
  };

  /// The Dart constant for [defaultValue].
  String get defaultLiteral => switch (defaultValue) {
    final String value when kind == Kind.enumeration =>
      '$enumName.${enumConstant(value)}',
    final String value => literal(value),
    final num value when kind == Kind.float => '${value.toDouble()}',
    final Object value => '$value',
    null => throw StateError('`$key` has no default'),
  };

  /// A short description of the server type for doc comments.
  String get typeLabel {
    final base = switch (schema.type) {
      'varchar' || 'string' when schema.format == null =>
        schema.size == null ? schema.type : '${schema.type}(${schema.size})',
      'string' => schema.format!,
      'relationship' => 'relationship',
      final type => type,
    };
    return schema.isArray ? '$base array' : base;
  }

  /// The doc line describing the column: type, obligation and bounds.
  String get summary {
    if (kind == Kind.relation) {
      final type = words(schema.relationType!).replaceAll(' ', '-');
      return '`$key` — $type relationship to `${related!.id}`.';
    }
    final parts = [
      typeLabel,
      if (isArray)
        ...<String>[]
      else if (schema.defaultValue != null)
        'default `${schema.defaultValue}`'
      else if (schema.isRequired)
        'required'
      else
        'optional',
      if (_bound(schema.min) case final value?) 'min $value',
      if (_bound(schema.max) case final value?) 'max $value',
    ];
    return '`$key` — ${parts.join(', ')}.';
  }

  /// The description from the console, followed by [summary].
  String doc([String? summaryOverride]) => [
    if (schema.description.isNotEmpty) ...[schema.description, ''],
    summaryOverride ?? summary,
  ].join('\n');

  static String? _bound(num? value) {
    if (value == null || value.abs() >= 9e18) return null;
    return value == value.roundToDouble() ? '${value.round()}' : '$value';
  }
}

/// How one view loads one relationship.
class RelationLoadIR {
  /// Creates a [RelationLoadIR].
  const RelationLoadIR(this.mode, [this.columns = const []]);

  /// How much of the related row is loaded.
  final RelationLoadMode mode;

  /// The columns of the related row to load, for [RelationLoadMode.columns].
  final List<ColumnIR> columns;
}

/// One shape in which rows of a table are read: which columns it holds and
/// how much it loads through each relationship.
///
/// A table has the shape its client reads by default, and named queries can
/// declare shapes of their own.
class ViewIR {
  /// Creates a [ViewIR].
  ViewIR({
    required this.table,
    required this.name,
    required this.chosen,
    required this.loads,
  });

  /// The table whose rows are read.
  final TableIR table;

  /// The name of the model class, such as `PostDocument`.
  final String name;

  /// The keys of the columns the shape holds, or null for every column.
  final Set<String>? chosen;

  /// How each relationship of the table is loaded, by column key.
  final Map<String, RelationLoadIR> loads;

  /// The file name stem of the model.
  String get file => snake(name);

  /// Whether the shape holds only some of the columns.
  bool get hasChosenColumns => chosen != null;

  /// Whether the shape works with [column].
  bool isChosen(ColumnIR column) => chosen?.contains(column.key) ?? true;

  /// How [relation] is loaded.
  RelationLoadIR loadOf(ColumnIR relation) => loads[relation.key]!;

  /// The columns the model has a field for.
  Iterable<ColumnIR> get readColumns => table.columns.where(
    (column) =>
        isChosen(column) &&
        (column.kind != Kind.relation ||
            loadOf(column).mode != RelationLoadMode.none),
  );

  /// The name of the class holding the chosen columns of the row
  /// [relation] points at, such as `PostUserDocument`.
  String projection(ColumnIR relation) =>
      '${name.substring(0, name.length - 'Document'.length)}'
      '${pascal(relation.key)}Document';

  /// The Dart type of one value of [column] in the model.
  String readType(ColumnIR column) => column.kind != Kind.relation
      ? column.readType
      : switch (loadOf(column).mode) {
          RelationLoadMode.all => column.related!.document,
          RelationLoadMode.columns => projection(column),
          RelationLoadMode.id ||
          RelationLoadMode.none => column.related!.idType,
        };

  /// The `select` list of a read: the own columns, plus what each
  /// relationship loads.
  List<String> get select => [
    if (hasChosenColumns)
      // The system fields come with any selection, so a shape whose chosen
      // columns are all relationships still asks for something of its own.
      ...switch ([
        for (final column in readColumns)
          if (column.kind != Kind.relation) column.key,
      ]) {
        [] => const [r'$id'],
        final keys => keys,
      }
    else
      '*',
    for (final relation in table.relations)
      ...switch (loadOf(relation)) {
        RelationLoadIR(mode: RelationLoadMode.none) => const <String>[],
        // One related row: with `*` the server sends its id without being
        // asked. With chosen columns it has to be asked for.
        RelationLoadIR(mode: RelationLoadMode.id) =>
          relation.isArray || hasChosenColumns
              ? ['${relation.key}.\$id']
              : const <String>[],
        RelationLoadIR(mode: RelationLoadMode.all) => ['${relation.key}.*'],
        RelationLoadIR(:final columns) => [
          for (final column in columns) '${relation.key}.${column.key}',
        ],
      },
  ];

  /// What makes two shapes the same: used to let queries share a model.
  String get signature => [
    chosen?.join(',') ?? '*',
    for (final MapEntry(:key, :value) in loads.entries)
      '$key=${value.mode.name}:${value.columns.map((c) => c.key).join(',')}',
  ].join(';');
}

/// A table resolved to Dart names.
class TableIR {
  /// Creates a [TableIR].
  TableIR({required this.spec, required this.schema})
    : model = spec.model ?? pascal(singular(spec.id)),
      plural = spec.plural ?? pascal(spec.id);

  /// The table part of the spec.
  final TableSpec spec;

  /// The table schema.
  final TableSchema schema;

  /// The singular name, such as `Order`.
  final String model;

  /// The plural name, such as `Orders`.
  final String plural;

  /// The columns, in server order.
  late final List<ColumnIR> columns;

  /// The table id.
  String get id => schema.id;

  /// `OrderDocument`.
  String get document => '${model}Document';

  /// Whether the package needs the model of a whole row: the table has a
  /// client, or a relationship loads its rows whole.
  late final bool hasDocument;

  /// The type that stands for the table in the types of filters and sort
  /// orders: the row model when the package has one, the columns class
  /// otherwise. It is never instantiated through those types.
  String get rowType => hasDocument ? document : fields;

  /// `OrderId`.
  String get idType => '${model}Id';

  /// `OrderFields`.
  String get fields => '${model}Fields';

  /// `OrdersClient`.
  String get client => '${plural}Client';

  /// `OrderCreatePayload`.
  String get createPayload => '${model}CreatePayload';

  /// `OrderUpdatePayload`.
  String get updatePayload => '${model}UpdatePayload';

  /// `order`.
  String get noun => words(model);

  /// `orders`.
  String get nouns => words(plural);

  /// `order`, the file name stem.
  String get file => snake(model);

  /// The enum columns.
  Iterable<ColumnIR> get enums =>
      columns.where((column) => column.kind == Kind.enumeration);

  /// The relationship columns.
  Iterable<ColumnIR> get relations =>
      columns.where((column) => column.kind == Kind.relation);

  /// The shape in which the read methods of the client return a row.
  late final ViewIR view;

  /// The shapes of their own that named queries return, by class name. Two
  /// queries that declare the same model share one entry.
  late final Map<String, ViewIR> slices;

  /// The shape the named query [query] returns.
  ViewIR viewOf(QuerySpec query) => switch (query.model) {
    final String model => slices['${model}Document']!,
    null => view,
  };

  /// Whether the client offers realtime streams of row events.
  bool get watches => spec.operations.contains('watch');

  /// The shape realtime events carry a row in, or null when the client does
  /// not watch rows.
  ///
  /// The server sends an event without the relationships of the row, so when
  /// the row model has fields for relationships the events get a model of
  /// their own, without them.
  ViewIR? eventView;

  /// Every shape rows of this table are read in.
  Iterable<ViewIR> get views => [
    view,
    ...slices.values,
    if (eventView case final events? when events != view) events,
  ];

  /// The columns the write payloads can set.
  Iterable<ColumnIR> get writeColumns => columns.where(view.isChosen);
}

/// Fails when [snapshot] was pulled from another Appwrite release line than
/// the one [spec] is written for.
void checkLineOfSnapshot(Spec spec, Snapshot snapshot) {
  if (spec.appwrite == snapshot.appwrite) return;
  throw GenerationException(
    'The spec targets Appwrite ${spec.appwrite}, but the schema snapshot '
    'was pulled from Appwrite ${snapshot.appwrite}.',
    span: spec.appwriteSpan,
  );
}

/// Resolves the spec against the schema snapshot.
List<TableIR> resolve(Spec spec, Snapshot snapshot) {
  checkLineOfSnapshot(spec, snapshot);
  // The tables are resolved one step at a time, every table at each step: a
  // step reports what is wrong in each table, and the next one starts only
  // when nothing was, because it builds on all of them.
  final problems = Problems();
  final tables = <String, TableIR>{};
  for (final table in spec.tables) {
    problems.guard(
      () => tables[table.id] = TableIR(
        spec: table,
        schema: snapshot.table(table.id, at: table.span),
      ),
    );
  }
  problems.throwIfAny();
  for (final table in tables.values) {
    final chosen = table.spec.columns?.map((column) => column.value).toSet();
    problems.guard(
      () => table.columns = [
        for (final column in table.schema.columns)
          // A column of a type the generator does not know stops the table
          // only when the table uses it.
          if (_isSupported(column) || (chosen?.contains(column.key) ?? true))
            _column(column, table, tables)
          else if (column.isRequired &&
              column.defaultValue == null &&
              !column.isArray &&
              table.spec.operations.contains('create'))
            throw GenerationException(
              'Table `${table.id}`: a row cannot be created without the '
              'required column `${column.key}`, and its type `${column.type}` '
              'is not supported. Leave `create` out of `operations`.',
              span: table.spec.span,
            ),
      ],
    );
  }
  problems.throwIfAny();
  for (final table in tables.values) {
    for (final MapEntry(:key, value: bucketId) in table.spec.files.entries) {
      problems.guard(() {
        final at = At('Table `${table.id}`, `files`', bucketId.span);
        final column = table.columns.where((c) => c.key == key).firstOrNull;
        if (column == null) {
          throw GenerationException(
            '$at: the table has no column `$key`.',
            span: at.span,
          );
        }
        if (column.kind != Kind.string) {
          throw GenerationException(
            '$at: `$key` cannot hold file ids: it is not a text column.',
            span: at.span,
          );
        }
        final bucket = spec.buckets
            .where((b) => b.id == bucketId.value)
            .firstOrNull;
        if (bucket == null) {
          throw GenerationException(
            '$at: `$key` points at bucket `$bucketId`, which is not under '
            '`buckets` of this package. Add it there.',
            span: at.span,
          );
        }
        column.bucket = bucket;
      });
    }
  }
  problems.throwIfAny();
  for (final table in tables.values) {
    problems.guard(() {
      table.view = _view(
        table,
        name: table.document,
        at: At('Table `${table.id}`', table.spec.span),
        columns: table.spec.columns,
        relations: table.spec.relations,
      );
      if (table.spec.operations.contains('create')) {
        final left = table.columns
            .where((c) => c.isRequiredOnCreate && !table.view.isChosen(c))
            .map((c) => c.key);
        if (left.isNotEmpty) {
          throw GenerationException(
            'Table `${table.id}`: a row cannot be created without the required '
            'columns ${left.join(', ')}. Add them to `columns`, or leave '
            '`create` out of `operations`.',
            span: table.spec.span,
          );
        }
      }
    });
  }
  problems.throwIfAny();
  final taken = {for (final table in tables.values) table.document};
  for (final table in tables.values) {
    table.slices = {};
    for (final query in table.spec.queries) {
      final model = query.model;
      if (model == null) continue;
      problems.guard(() {
        final at = At('Query `${table.id}.${query.name}`', query.span);
        final view = _view(
          table,
          name: '${model}Document',
          at: at,
          columns: query.columns,
          relations: query.relations,
        );
        if (taken.contains(view.name)) {
          throw GenerationException(
            '$at: the model `$model` would be named `${view.name}`, which is '
            'the row model of a table. Choose another name.',
            span: at.span,
          );
        }
        final known = table.slices[view.name];
        if (known != null && known.signature != view.signature) {
          throw GenerationException(
            '$at: another query of the table declares the model `$model` with '
            'other columns or relations. Queries that share a model must '
            'declare it the same way; give this one another name otherwise.',
            span: at.span,
          );
        }
        table.slices[view.name] = known ?? view;
      });
    }
  }
  problems.throwIfAny();
  for (final table in tables.values) {
    if (!table.watches) continue;
    final own = table.view.readColumns.where((c) => c.kind != Kind.relation);
    if (own.length == table.view.readColumns.length) {
      table.eventView = table.view;
      continue;
    }
    final name = '${table.model}EventDocument';
    if (taken.contains(name) ||
        tables.values.any((other) => other.slices.containsKey(name))) {
      throw GenerationException(
        'Table `${table.id}`: the model of its realtime events would be '
        'named `$name`, which another model already is. Rename that model.',
        span: table.spec.span,
      );
    }
    table.eventView = ViewIR(
      table: table,
      name: name,
      chosen: {for (final column in own) column.key},
      loads: {
        for (final relation in table.relations)
          relation.key: const RelationLoadIR(RelationLoadMode.none),
      },
    );
  }
  final sliceOwners = <String, String>{};
  for (final table in tables.values) {
    for (final name in table.slices.keys) {
      final owner = sliceOwners[name];
      if (owner != null) {
        throw GenerationException(
          'The model `$name` is declared by queries of two tables, `$owner` '
          'and `${table.id}`. A model belongs to one table.',
        );
      }
      sliceOwners[name] = table.id;
    }
  }
  for (final table in tables.values) {
    table.hasDocument =
        table.spec.hasClient ||
        tables.values.any(
          (other) => other.views.any(
            (view) => other.relations.any(
              (relation) =>
                  relation.related == table &&
                  view.loadOf(relation).mode == RelationLoadMode.all,
            ),
          ),
        );
  }
  return tables.values.toList();
}

/// Builds one shape of [table] from the columns and relationships the spec
/// lists at [at], checking them against the schema.
ViewIR _view(
  TableIR table, {
  required String name,
  required At at,
  required List<SpecText>? columns,
  required Map<String, RelationLoad> relations,
}) {
  final unknown = relations.keys.where(
    (key) => table.relations.every((relation) => relation.key != key),
  );
  if (unknown.isNotEmpty) {
    throw GenerationException(
      '$at: table `${table.id}` has no relationships ${unknown.join(', ')}, '
      'which the spec lists under `relations`.',
      span: relations[unknown.first]?.span ?? at.span,
      hint: unknown.length == 1
          ? didYouMean(unknown.single, table.relations.map((r) => r.key))
          : null,
    );
  }
  final missing = (columns ?? const <SpecText>[]).where(
    (key) => table.columns.every((column) => column.key != key.value),
  );
  if (missing.isNotEmpty) {
    throw GenerationException(
      '$at: table `${table.id}` has no columns ${missing.join(', ')}, which '
      'the spec lists under `columns`.',
      span: missing.first.span ?? at.span,
      hint: missing.length == 1
          ? didYouMean(missing.single.value, table.columns.map((c) => c.key))
          : null,
    );
  }
  final chosen = columns?.map((column) => column.value).toSet();
  return ViewIR(
    table: table,
    name: name,
    chosen: chosen,
    loads: {
      for (final relation in table.relations)
        relation.key: switch (relations[relation.key]) {
          RelationLoad(:final span)
              when chosen != null && !chosen.contains(relation.key) =>
            throw GenerationException(
              span: span ?? at.span,
              '$at: relationship `${relation.key}` is configured under '
              '`relations`, but is not listed under `columns`.',
            ),
          final RelationLoad load => RelationLoadIR(load.mode, [
            for (final key in load.columns) _loadedColumn(relation, key),
          ]),
          null when chosen != null && !chosen.contains(relation.key) =>
            const RelationLoadIR(RelationLoadMode.none),
          null => RelationLoadIR(
            relation.isArray ? RelationLoadMode.none : RelationLoadMode.id,
          ),
        },
    },
  );
}

ColumnIR _loadedColumn(ColumnIR relation, SpecText key) {
  final where = 'Relationship `${relation.owner.id}.${relation.key}`';
  final column = relation.related!.columns
      .where((column) => column.key == key.value)
      .firstOrNull;
  if (column == null) {
    throw GenerationException(
      '$where: table `${relation.related!.id}` has no column `$key`.',
      span: key.span,
    );
  }
  if (column.kind == Kind.relation) {
    throw GenerationException(
      '$where: `$key` is itself a relationship. Only plain columns of the '
      'related row can be loaded.',
      span: key.span,
    );
  }
  return column;
}

const _supportedTypes = {
  'varchar', 'text', 'mediumtext', 'longtext', 'string', 'integer', 'bigint',
  'double', 'boolean', 'datetime', 'relationship', //
};

/// Whether the generator has a Dart type for [column].
bool _isSupported(ColumnSchema column) =>
    _supportedTypes.contains(column.type) &&
    !(column.isArray && column.type == 'string' && column.format == 'enum');

ColumnIR _column(
  ColumnSchema column,
  TableIR owner,
  Map<String, TableIR> tables,
) {
  final where = 'Column `${owner.id}.${column.key}`';
  final kind = switch (column.type) {
    'varchar' || 'text' || 'mediumtext' || 'longtext' => Kind.string,
    'string' when column.format == 'enum' => Kind.enumeration,
    'string' => Kind.string,
    'integer' || 'bigint' => Kind.integer,
    'double' => Kind.float,
    'boolean' => Kind.boolean,
    'datetime' => Kind.datetime,
    'relationship' => Kind.relation,
    final type => throw GenerationException(
      '$where: type `$type` is not supported.',
      span: owner.spec.span,
    ),
  };
  if (kind == Kind.enumeration) {
    if (sameConstant(column.elements) case (final first, final second)) {
      throw GenerationException(
        '$where: the values `$first` and `$second` would both be the '
        'constant `${enumConstant(first)}` of the generated enum. Rename one '
        'of them on the server, or leave the column out with `columns`.',
        span: owner.spec.span,
      );
    }
  }
  if (kind != Kind.relation) {
    if (column.isArray && kind == Kind.enumeration) {
      throw GenerationException(
        '$where: enum arrays are not supported.',
        span: owner.spec.span,
      );
    }
    return ColumnIR(schema: column, kind: kind, owner: owner);
  }
  const relationTypes = {'oneToOne', 'oneToMany', 'manyToOne', 'manyToMany'};
  if (!relationTypes.contains(column.relationType)) {
    throw GenerationException(
      '$where: `${column.relationType}` relationships are not supported.',
      span: owner.spec.span,
    );
  }
  final related = tables[column.relatedTable];
  if (related == null) {
    throw GenerationException(
      '$where points at table `${column.relatedTable}`, which is not in the '
      'spec. Add it under `tables`, with `client: false` if it needs no '
      'client of its own.',
      span: owner.spec.span,
    );
  }
  return ColumnIR(schema: column, kind: kind, owner: owner, related: related);
}
