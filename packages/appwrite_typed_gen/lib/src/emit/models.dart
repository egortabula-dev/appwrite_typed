import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/own_enum_spec.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

const _core = 'package:appwrite_typed/appwrite_typed.dart';
const _mappable = 'package:dart_mappable/dart_mappable.dart';
const _fpdart = 'package:fpdart/fpdart.dart';

String _model(String package, String file) =>
    'package:$package/src/models/$file.dart';

/// The element of the list `unknownValues` gives for one field, [field],
/// that is `Option` when [optional] and a list when [list]: [one] makes the
/// element of one value of it.
///
/// The names of the variables come from the field, so a variable never
/// hides the field it is read from.
String unknownElement(
  String field, {
  required String Function(String value) one,
  bool optional = false,
  bool list = false,
}) {
  var target = field;
  final steps = <String>[];
  if (optional) {
    steps.add('if ($target case Some(value: final ${field}Value))');
    target = '${field}Value';
  }
  if (list) {
    steps.add('for (final ${field}Item in $target)');
    target = '${field}Item';
  }
  return '${[...steps, one(target)].join(' ')},';
}

/// What [unknownElement] makes of one value of an enum declared at
/// [source]. An [origin] other than `column` is a value nobody checked.
String Function(String value) unknownEnum(
  String source, {
  String origin = 'column',
}) =>
    (value) =>
        'if ($value case UnknownValue(:final raw)) '
        'UnknownEnumValue(source: ${literal(source)}, raw: raw, '
        'origin: EnumOrigin.$origin)';

/// What [unknownElement] makes of one object that reports values itself.
String unknownHolder(String value) => '...$value.unknownValues';

/// The `implements` clause of a model whose list of unknown values has
/// [elements], or nothing when it has none.
String reportsClause(List<String> elements) =>
    elements.isEmpty ? '' : ' implements ReportsUnknownValues';

/// The getter of a model that gives the values of enums in [what] this build
/// does not know, or nothing when the model cannot hold any.
String unknownValuesGetter(List<String> elements, String what) =>
    elements.isEmpty
    ? ''
    : '''

  ${docComment('The values of enums in $what that this build does not know. Empty when it holds none.', indent: 2)}
  @override
  Iterable<UnknownEnumValue> get unknownValues => [
    ${elements.join('\n')}
  ];
''';

/// The element of the unknown values of [column], a column that is not a
/// relationship, or null when it cannot hold a value of an enum.
String? _columnUnknowns(ColumnIR column) {
  if (!column.carriesEnums) return null;
  final optional = !column.isPresent && !column.isArray;
  return switch (column.conversion) {
    JsonConversion(:final isList) => unknownElement(
      column.name,
      optional: optional,
      list: isList,
      one: unknownHolder,
    ),
    _ => unknownElement(
      column.name,
      optional: optional,
      list: column.isArray,
      one: unknownEnum('${column.owner.id}.${column.key}'),
    ),
  };
}

/// The elements of the unknown values of the columns [view] reads.
List<String> _viewUnknowns(ViewIR view, Iterable<ColumnIR> columns) => [
  for (final column in columns)
    if (column.kind != Kind.relation)
      ?_columnUnknowns(column)
    else if (view.carries(column))
      unknownElement(
        column.name,
        optional: !column.isPresent && !column.isArray,
        list: column.isArray,
        one: unknownHolder,
      ),
];

/// `order_id.dart`.
String emitId(TableIR table) =>
    '''
/// The id of a row in the `${table.id}` table.
extension type const ${table.idType}(String value) implements Object {}
''';

/// `order_status.dart`.
String emitEnum(ColumnIR column) => emitServerEnum(
  name: column.enumName,
  doc:
      'The values of the `${column.key}` column of the `${column.owner.id}` '
      'table.',
  values: column.schema.elements,
);

/// `order_status_values.dart`: an enum the application declares, which the
/// package gives on, and what its constants are on the server. The `switch`
/// has every constant, so an enum that lacks one or has one more does not
/// compile.
///
/// It also declares the mapper `dart_mappable` would write for the enum. When
/// the application has `@MappableEnum` on it, the builder makes every model
/// with the enum call `OrderStatusMapper.ensureInitialized()`, and awgen cannot
/// know whether the application has that class, nor whether the library
/// `import` names gives it on. The one here does nothing, because the hook of
/// the field reads and writes the value; the barrel hides it.
String emitOwnEnum(ColumnIR column) {
  final OwnEnumSpec(:type, :holder, :mapper, :import) = column.ownEnum!;
  return '''
import '$import' show $type;

export '$import' show $type;

${docComment('What the constants of [$type] are on the server.\n\nThe values are those of the `${column.key}` column of the `${column.owner.id}` table. When this does not compile, [$type] and the column have parted: give the enum the constant, give the column the value, or name the constant under `enums` of the table in the spec.')}
abstract final class $holder {
  /// The value of [value] on the server.
  static String valueOf($type value) => switch (value) {
    ${column.constants.entries.map((entry) => '$type.${entry.value} => ${literal(entry.key)},').join('\n')}
  };
}

${docComment('What the models of this package call when [$type] has `@MappableEnum`.\n\nIt does nothing: the models read and write [$type] through [$holder], and the mapper of the application stays its own.')}
abstract final class $mapper {
  /// Does nothing.
  static void ensureInitialized() {}
}
''';
}

/// An enum of the [values] the server allows somewhere, which [doc] names.
///
/// Its constants are the values the package was generated with. A read gives
/// an `EnumValue` of it, because the server may have been given more since;
/// a write and a filter take the enum itself.
String emitServerEnum({
  required String name,
  required String doc,
  required List<String> values,
}) {
  final constants = [
    for (final MapEntry(key: value, value: constant) in enumConstants(
      values,
    ).entries)
      '/// `$value`\n$constant(${literal(value)})',
  ].join(',\n\n');
  return '''
import '$_core';

${docComment(doc)}
enum $name implements ServerEnum {
$constants;

  const $name(this.value);

  @override
  final String value;
}
''';
}

/// The arguments of `@MappableClass` for a model a read fills: what teaches
/// `dart_mappable` its `Option` fields and the enums named in [enums].
///
/// [mappers] are the mappers of the columns read as another type than their
/// server type gives. [hasOwnEnum] says that the model reads an enum of the
/// application, which has no mapper: a hook of its field stands for one.
/// [hooks] run around the class next to the one of
/// `Option`.
String modelAnnotation({
  required bool hasOption,
  Iterable<String> enums = const [],
  Iterable<String> mappers = const [],
  List<String> hooks = const [],
  bool hasOwnEnum = false,
}) {
  final names = enums.toSet().toList()..sort();
  final all = [
    if (hasOption) 'OptionMapper()',
    if (names.isNotEmpty || hasOwnEnum) 'EnumValueMapper()',
    for (final name in names) 'ServerEnumMapper<$name>($name.values)',
    ...mappers.toSet().toList()..sort(),
  ];
  final classHooks = [if (hasOption) 'OptionHook()', ...hooks];
  return [
    if (classHooks.length == 1) 'hook: ${classHooks.single}',
    if (classHooks.length > 1) 'hook: ChainedHook([${classHooks.join(', ')}])',
    if (all.isNotEmpty) 'includeCustomMappers: [${all.join(', ')}]',
  ].join(', ');
}

/// The mappers the columns among [columns] that are read as another type
/// need.
Iterable<String> convertedMappers(Iterable<ColumnIR> columns) =>
    columns.map((column) => column.mapper).nonNulls;

/// The `@MappableField` of [column]: its key, when it is not the name of
/// the field, and the hook of its type, when it has one. Empty when the
/// field needs neither.
String fieldAnnotation(ColumnIR column, {String? hook}) {
  final arguments = [
    if (column.key != column.name) 'key: ${literal(column.key)}',
    if (hook ?? column.hook case final hook?) 'hook: $hook',
  ];
  return arguments.isEmpty ? '' : '@MappableField(${arguments.join(', ')})\n';
}

/// The imports the type of a converted [column] needs.
Iterable<String> _convertedUris(ColumnIR column, String package) =>
    switch (column.conversion) {
      null when column.kind == Kind.geometry => const [_core],
      null => const [],
      JsonConversion(:final struct?) => [_core, _model(package, struct.file)],
      _ => const [_core],
    };

Iterable<String> _enumsOf(Iterable<ColumnIR> columns) => [
  for (final column in columns)
    if (column.kind == Kind.enumeration && column.ownEnum == null)
      column.enumName,
];

bool _hasOwnEnum(Iterable<ColumnIR> columns) =>
    columns.any((column) => column.ownEnum != null);

String _readTypeOf(ViewIR view, ColumnIR column) => column.isArray
    ? 'List<${view.readType(column)}>'
    : column.isPresent
    ? view.readType(column)
    : 'Option<${view.readType(column)}>';

String _readParameter(ColumnIR column) => column.isArray
    ? 'this.${column.name} = const [],'
    : !column.isPresent
    ? 'this.${column.name} = const Option.none(),'
    : column.defaultValue != null
    ? 'this.${column.name} = ${column.readDefaultLiteral},'
    : 'required this.${column.name},';

List<ColumnIR> _readOrder(Iterable<ColumnIR> columns) => [
  ...columns.where((c) => _readParameter(c).startsWith('required')),
  ...columns.where((c) => !_readParameter(c).startsWith('required')),
];

RelationLoadMode? _loadMode(ViewIR view, ColumnIR column) =>
    column.kind == Kind.relation ? view.loadOf(column).mode : null;

String _readDoc(ViewIR view, ColumnIR column) {
  if (column.kind != Kind.relation) return column.doc();
  final empty = column.isArray
      ? 'Empty when no rows are related.'
      : '`None` when no row is related.';
  final what = switch (_loadMode(view, column)) {
    RelationLoadMode.id =>
      column.isArray
          ? 'Holds the ids of the related rows.'
          : 'Holds the id of the related row.',
    RelationLoadMode.columns => 'Loaded with the columns chosen in the spec.',
    _ => 'Loaded by the read methods.',
  };
  return '${column.doc()}\n\n$what $empty';
}

String? _relatedIdHook(ViewIR view, ColumnIR column) =>
    _loadMode(view, column) == RelationLoadMode.id ? 'RelatedIdHook()' : null;

String _readField(ViewIR view, ColumnIR column) =>
    '${docComment(_readDoc(view, column), indent: 2)}\n'
    '${fieldAnnotation(column, hook: _relatedIdHook(view, column))}'
    'final ${_readTypeOf(view, column)} ${column.name};';

/// The import a model needs for the type of [column].
Iterable<String> _readUris(ViewIR view, ColumnIR column, String package) =>
    switch ((column.kind, _loadMode(view, column))) {
      (Kind.enumeration, _) => [
        _core,
        _model(package, column.enumFile),
      ],
      (Kind.relation, RelationLoadMode.all) => [
        _model(package, '${column.related!.file}_document'),
      ],
      (Kind.relation, RelationLoadMode.columns) => [
        _model(package, snake(view.projection(column))),
      ],
      (Kind.relation, _) => [
        _core,
        _model(package, '${column.related!.file}_id'),
      ],
      _ => [
        if (column.bucket case final bucket?) _model(package, bucket.idFile),
        ..._convertedUris(column, package),
      ],
    };

/// The value of the update payload for [column]: what differs between the
/// row itself and the one named [edited].
String _change(ViewIR view, ColumnIR column, String edited) {
  final name = column.name;
  final load = _loadMode(view, column);
  final isWhole =
      load == RelationLoadMode.all || load == RelationLoadMode.columns;
  String ids(String rows) => isWhole ? '$rows.map((row) => row.id)' : rows;
  final helper = switch (column.kind) {
    Kind.enumeration when column.isArray => 'ofEnumList',
    Kind.enumeration when !column.isPresent => 'ofOptionalEnum',
    Kind.enumeration => 'ofEnum',
    Kind.relation when column.isArray => 'ofRelatedIds',
    _ => 'of',
  };
  final (
    saved,
    changed,
  ) = column.kind == Kind.relation && column.isPresent && !column.isArray
      ? (
          isWhole ? '$name.id' : name,
          isWhole ? '$edited.$name.id' : '$edited.$name',
        )
      : column.kind == Kind.relation
      ? (ids(name), ids('$edited.$name'))
      : (name, '$edited.$name');
  return '$name: ColumnChanges.$helper($saved, $changed),';
}

/// The method `changesTo` of the model of [view], or nothing when it has no
/// column to compare.
String _changesTo(ViewIR view) {
  final columns = view.changeColumns;
  if (columns.isEmpty) return '';
  final edited = view.editedName;
  final payload = view.table.updatePayload;
  final holdsIds = columns.any((column) => column.kind == Kind.relation);
  return '''

  ${docComment('What an update has to write to turn this row into [$edited]: the columns whose values differ. The others are left as they are, so what others changed in them stays.\n\n'
  'The payload is empty when nothing differs: see [$payload.isEmpty].'
  '${holdsIds ? ' Related rows are compared by their ids, not by what is in them.' : ''}', indent: 2)}
  $payload changesTo(${view.name} $edited) => $payload(
    ${columns.map((column) => _change(view, column, edited)).join('\n')}
  );
''';
}

/// `order_document.dart`, or the model of a shape a named query declares.
String emitDocument(ViewIR view, String package) {
  final table = view.table;
  final columns = _readOrder(view.readColumns);
  final hasOption = columns.any((column) => !column.isPresent);
  final uris = {
    _mappable,
    if (hasOption) ...{_core, _fpdart},
    _model(package, '${table.file}_id'),
    for (final column in columns) ..._readUris(view, column, package),
  };
  final name = view.name;
  final unknowns = _viewUnknowns(view, columns);
  if (unknowns.isNotEmpty) uris.add(_core);
  final changes = _changesTo(view);
  if (changes.isNotEmpty) {
    uris.addAll({_core, _model(package, '${table.file}_update_payload')});
  }
  final intro = view == table.view
      ? 'A row of the `${table.id}` table.'
      : view == table.eventView
      ? 'A row of the `${table.id}` table as '
            '${table.watches ? 'a realtime event' : 'an event of the server'} '
            'carries it: '
            'without its relationships, which the server does not send '
            'with an event.'
      : 'A row of the `${table.id}` table in the shape the named queries '
            'that declare this model read it in.\n\n'
            'The spec chooses its columns and what it loads through '
            'relationships.';
  return '''
${imports(uris)}

part '${view.file}.mapper.dart';

${docComment(intro)}
@MappableClass(${modelAnnotation(hasOption: hasOption, enums: _enumsOf(columns), hasOwnEnum: _hasOwnEnum(columns), mappers: convertedMappers(columns))})
class $name with ${name}Mappable${reportsClause(unknowns)} {
  /// Creates ${article(name)} [$name].
  const $name({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    ${columns.map(_readParameter).join('\n')}
  });

  /// Deserialization factory from [Map].
  static const $name Function(Map<String, dynamic>) fromMap =
      ${name}Mapper.fromMap;

  /// Deserialization factory from JSON [String].
  static const $name Function(String) fromJson = ${name}Mapper.fromJson;

  /// The row id.
  @MappableField(key: r'\$id')
  final ${table.idType} id;

  /// When the row was created.
  @MappableField(key: r'\$createdAt')
  final DateTime createdAt;

  /// When the row was last updated.
  @MappableField(key: r'\$updatedAt')
  final DateTime updatedAt;

  ${columns.map((c) => _readField(view, c)).join('\n\n')}
$changes${unknownValuesGetter(unknowns, 'this row and the rows it loads')}}
''';
}

/// `post_user_document.dart`: the part of a related row a relationship
/// loads, [view], with the columns the spec chooses and what it loads
/// through relationships of its own.
String emitProjection(ViewIR view, String package) {
  final related = view.table;
  final columns = _readOrder(view.readColumns);
  final hasOption = columns.any((column) => !column.isPresent);
  final uris = {
    _mappable,
    if (hasOption) ...{_core, _fpdart},
    _model(package, '${related.file}_id'),
    for (final column in columns) ..._readUris(view, column, package),
  };
  final unknowns = _viewUnknowns(view, columns);
  if (unknowns.isNotEmpty) uris.add(_core);
  final name = view.name;
  return '''
${imports(uris)}

part '${snake(name)}.mapper.dart';

${docComment('The columns of a row of the `${related.id}` table that `${view.path}` loads into `${view.parent}`.')}
///
/// The spec lists them under `relations`. The other columns of the related
/// row are not requested from the server.
@MappableClass(${modelAnnotation(hasOption: hasOption, enums: _enumsOf(columns), hasOwnEnum: _hasOwnEnum(columns), mappers: convertedMappers(columns))})
class $name with ${name}Mappable${reportsClause(unknowns)} {
  /// Creates ${article(name)} [$name].
  const $name({
    required this.id,
    ${[for (final date in view.dates) 'required this.${date.substring(1)},', ...columns.map(_readParameter)].join('\n')}
  });

  /// Deserialization factory from [Map].
  static const $name Function(Map<String, dynamic>) fromMap =
      ${name}Mapper.fromMap;

  /// Deserialization factory from JSON [String].
  static const $name Function(String) fromJson = ${name}Mapper.fromJson;

  /// The id of the related row.
  @MappableField(key: r'\$id')
  final ${related.idType} id;
${[
    if (view.dates.contains(r'$createdAt')) _dateField('createdAt', 'created'),
    if (view.dates.contains(r'$updatedAt')) _dateField('updatedAt', 'last updated'),
  ].join()}
  ${columns.map((c) => _readField(view, c)).join('\n\n')}
${unknownValuesGetter(unknowns, view.projections.isEmpty ? 'this related row' : 'this related row and the rows it loads')}}
''';
}

/// The field of a projection for the date [name] the server keeps.
String _dateField(String name, String what) =>
    '''

  /// When the related row was $what.
  @MappableField(key: r'\$$name')
  final DateTime $name;
''';

/// The column reference expression for [column] in its fields class.
String _columnRef(ColumnIR column) {
  final row = column.owner.rowType;
  final key = literal(column.key);
  final rule = switch (column.rule) {
    final rule? => ', rule: $rule',
    null => '',
  };
  if (column.kind == Kind.relation) {
    return 'RelationColumn<$row, ${column.related!.rowType}>($key)';
  }
  if (column.isArray) {
    final own = column.ownEnum;
    if (column.rule case final rule?) {
      return 'ListColumn<$row, ${column.writeType}>.ruled($key, $rule)';
    }
    return 'ListColumn<$row, ${column.writeType}>('
        '$key${own == null ? '' : ', ${own.holder}.valueOf'})';
  }
  switch (column.conversion) {
    case UriConversion():
      return 'UriColumn<$row>($key$rule)';
    case DurationConversion(:final unit):
      return 'DurationColumn<$row>($key, DurationUnit.$unit$rule)';
    case JsonConversion():
      return 'JsonColumn<$row>($key$rule)';
    case null:
  }
  return switch (column.kind) {
    Kind.string when column.bucket != null =>
      'Column<$row, ${column.writeType}>($key$rule)',
    Kind.string => 'StringColumn<$row>($key$rule)',
    Kind.integer => 'NumColumn<$row, int>($key$rule)',
    Kind.float => 'NumColumn<$row, double>($key$rule)',
    Kind.boolean => 'BoolColumn<$row>($key)',
    Kind.datetime => 'DateTimeColumn<$row>($key)',
    Kind.enumeration =>
      'EnumColumn<$row, ${column.enumName}>($key, ${switch (column.ownEnum) {
        final own? => '${own.holder}.valueOf',
        null => '_${column.name}ToValue',
      }})',
    Kind.geometry => 'GeometryColumn<$row, ${column.writeType}>($key)',
    Kind.relation => throw StateError('unreachable'),
  };
}

/// The file that declares the type standing for [table] in filters.
String _rowTypeUri(TableIR table, String package) => _model(
  package,
  table.hasDocument ? '${table.file}_document' : '${table.file}_fields',
);

/// `order_fields.dart`.
String emitFields(TableIR table, String package) {
  final self = _model(package, '${table.file}_fields');
  final uris = {
    _core,
    _rowTypeUri(table, package),
    _model(package, '${table.file}_id'),
    for (final column in table.enums) _model(package, column.enumFile),
    for (final column in table.relations) _rowTypeUri(column.related!, package),
    for (final column in table.columns)
      if (column.bucket case final bucket?) _model(package, bucket.idFile),
  }..remove(self);
  final row = table.rowType;
  // A column named so keeps its name.
  final hasByKey = table.columns.every(
    (column) => column.name != 'byKey' && column.name != '_byKey',
  );
  final hasBounds = table.columns.any(
    (column) => column.rule?.contains('Some(') ?? false,
  );
  if (hasByKey || hasBounds) uris.add(_fpdart);
  return '''
${imports(uris)}

/// Typed references to the columns of the `${table.id}` table.
///
/// Used to build filters and sort orders for the client methods.
abstract final class ${table.fields} {
  /// `\$id`
  static const id = IdColumn<$row, ${table.idType}>();

  /// `\$createdAt`
  static const createdAt = DateTimeColumn<$row>(r'\$createdAt');

  /// `\$updatedAt`
  static const updatedAt = DateTimeColumn<$row>(r'\$updatedAt');

  ${table.columns.map((c) => '/// `${c.key}`\nstatic const ${c.name} = ${_columnRef(c)};').join('\n\n')}

  ${hasByKey ? _byKey(table) : ''}

  ${table.enums.where((c) => !c.isArray && c.ownEnum == null).map((c) => 'static String _${c.name}ToValue(${c.enumName} value) => value.value;').join('\n\n')}
}
''';
}

/// The lookup of a column of [table] by its key.
String _byKey(TableIR table) {
  final text = table.columns
      .where((column) => _columnRef(column).startsWith('StringColumn<'))
      .firstOrNull;
  final example = text == null
      ? '`DateTimeColumn<${table.rowType}>`'
      : '`StringColumn<${table.rowType}>`';
  return '''
  ${docComment('The column with the [key] the server knows it by, when it is a [C], such as $example. `None` when the table has no such column, or it is of another kind.\n\nFor a filter whose column comes from data. Name the column itself wherever it is known.', indent: 2)}
  static Option<C> byKey<C extends Object>(String key) => switch (_byKey[key]) {
    final C column => Option.of(column),
    _ => const Option.none(),
  };

  static const _byKey = <String, Object>{
    r'\$id': id,
    r'\$createdAt': createdAt,
    r'\$updatedAt': updatedAt,
    ${table.columns.map((column) => '${literal(column.key)}: ${column.name},').join('\n')}
  };''';
}

/// `order_operators.dart`: the operators of the columns that take them,
/// for `update` and `upsert`.
String emitOperators(TableIR table, String package) {
  final columns = table.operatorColumns.toList();
  final uris = {
    _core,
    if (columns.any((c) => c.operatorsRef!.contains('Option.of'))) _fpdart,
    _rowTypeUri(table, package),
    for (final column in columns)
      if (column.kind == Kind.enumeration)
        _model(package, column.enumFile)
      else if (column.bucket case final bucket?)
        _model(package, bucket.idFile),
  };
  return '''
${imports(uris)}

/// The changes the server makes to the columns of the `${table.id}` table
/// itself, from the values a row has at that moment, for `update` and
/// `upsert`.
///
/// Only the columns that take one are here: a column of an enum, a text with
/// a format, a file id, a relationship and a converted column are written
/// with a value.
abstract final class ${table.operatorsClass} {
  ${columns.map((c) => '${docComment(c.doc(), indent: 2)}\nstatic const ${c.name} = ${c.operatorsRef};').join('\n\n')}
}
''';
}

Set<String> _payloadUris(TableIR table, String package, {required bool o}) => {
  _core,
  _mappable,
  if (o) _fpdart,
  for (final column in table.writeColumns)
    if (column.kind == Kind.enumeration)
      _model(package, column.enumFile)
    else if (column.kind == Kind.relation)
      _model(package, '${column.related!.file}_id')
    else if (column.bucket case final bucket?)
      _model(package, bucket.idFile)
    else
      ..._convertedUris(column, package),
};

/// The annotation of a write payload of [table]: only what a payload needs
/// is generated, and its map is built by the mapper, with `OptionHook`
/// leaving out the columns the payload does not touch. A payload writes the
/// enums themselves, so it lists their mappers, and the one of `EnumValue`
/// only for an array of an enum.
String _payloadAnnotation(TableIR table) {
  final mappers = [
    'OptionMapper()',
    if (table.writeColumns.any((column) => column.isEnumArray))
      'EnumValueMapper()',
    for (final name in _enumsOf(table.writeColumns).toSet().toList()..sort())
      'ServerEnumMapper<$name>($name.values)',
    ...convertedMappers(table.writeColumns).toSet().toList()..sort(),
  ];
  return '''
@MappableClass(
  hook: OptionHook(),
  includeCustomMappers: [${mappers.join(', ')}],
  generateMethods:
      GenerateMethods.encode |
      GenerateMethods.equals |
      GenerateMethods.stringify |
      GenerateMethods.copy,
)''';
}

String _payloadSummary(ColumnIR column) => column.kind != Kind.relation
    ? column.summary
    : column.isArray
    ? '`${column.key}` — the ids of the related rows of '
          '`${column.related!.id}`.'
    : '`${column.key}` — the id of the related row of '
          '`${column.related!.id}`.';

/// The getter of a write payload of [table] with the values of its own
/// columns, and of [newRows] created with the row, the server would refuse.
String _invalidValuesGetter(
  TableIR table, {
  Iterable<ColumnIR> newRows = const [],
}) {
  final columns = [
    for (final column in table.ruledColumns) '${table.fields}.${column.name},',
  ];
  final own = columns.isEmpty
      ? ''
      : 'InvalidValue.of(toMap(), const [${columns.join(' ')}])';
  final nested = [
    for (final column in newRows)
      if (column.related!.checksCreate)
        [
          if (column.isArray)
            'for (final row in ${column.newRowsName})'
          else
            'if (${column.newRowsName} case Some(value: final row))',
          'for (final value in row.payload.invalidValues)',
          'value.under(${literal(column.key)}),',
        ].join(' '),
  ];
  final body = nested.isEmpty
      ? own
      : '[${own.isEmpty ? '' : '...$own,'} ${nested.join('\n')}]';
  return '''

  ${docComment('The values the server would refuse, at most one for a column: too long, out of range or malformed. Empty when nothing speaks against the payload.\n\nThe client looks at them before it sends anything, and fails with the first one. A form can show them all.', indent: 2)}
  List<InvalidValue> get invalidValues => $body;
''';
}

/// `order_create_payload.dart`.
String emitCreatePayload(TableIR table, String package) {
  final name = table.createPayload;
  final hasOption = table.writeColumns.any(
    (column) => column.isNullableOnServer,
  );
  String type(ColumnIR column) => column.isArray
      ? 'List<${column.payloadType}>'
      : column.isNullableOnServer
      ? 'Option<${column.writeType}>'
      : column.writeType;
  String parameter(ColumnIR column) => column.isRequiredOnCreate
      ? 'required this.${column.name},'
      : column.isArray
      ? 'this.${column.name} = const [],'
      : column.defaultValue != null
      ? 'this.${column.name} = ${column.defaultLiteral},'
      : 'this.${column.name} = const Option.none(),';
  String field(ColumnIR column) =>
      '${docComment(column.doc(_payloadSummary(column)), indent: 2)}\n'
      '${fieldAnnotation(column)}'
      'final ${type(column)} ${column.name};';

  final ordered = [
    ...table.writeColumns.where((c) => c.isRequiredOnCreate),
    ...table.writeColumns.where((c) => !c.isRequiredOnCreate),
  ];
  final newRows = table.newRowColumns.toList();
  final one = newRows.where((column) => !column.isArray);
  String newRowsField(ColumnIR column) {
    final related = column.related!;
    final what = column.isArray
        ? 'New rows of `${related.id}` to create with this one, next to the '
              'ones [${column.name}] names.'
        : 'A new row of `${related.id}` to create with this one, in place of '
              'the one [${column.name}] names.';
    final doc =
        '$what\n\n'
        '${column.isArray ? 'They are' : 'It is'} written with this row, all '
        'or nothing. The server sends no event for '
        '${column.isArray ? 'them' : 'it'}, so the streams of `${related.id}` '
        'do not see ${column.isArray ? 'them' : 'it'}. An id that is taken is '
        'not refused: the row that has it is overwritten, when the caller may '
        'change it.';
    final type = column.isArray
        ? 'List<${related.draft}>'
        : 'Option<${related.draft}>';
    return '${docComment(doc, indent: 2)}\n'
        '@MappableField(hook: NotAColumnHook())\n'
        'final $type ${column.newRowsName};';
  }

  String newRowsParameter(ColumnIR column) {
    final none = column.isArray ? 'const []' : 'const Option.none()';
    return 'this.${column.newRowsName} = $none,';
  }

  String notBoth(ColumnIR column) {
    final message =
        'Set `${column.name}` or `${column.newRowsName}`, not both.';
    return 'assert(${column.name} is None || ${column.newRowsName} is None, '
        '${literal(message)},)';
  }

  final parameters = [
    ...ordered.map(parameter),
    ...newRows.map(newRowsParameter),
  ];
  final asserts = one.map(notBoth);
  final data = newRows.isEmpty
      ? '=> toMap();'
      : '''
=> {
    ...toMap(),
    ${newRows.map((column) => column.isArray ? '''
if (${column.newRowsName}.isNotEmpty)
      ${literal(column.key)}: [
        for (final id in ${column.name}) id.value,
        for (final row in ${column.newRowsName}) newRelatedRow(row.toRow()),
      ],''' : '''
if (${column.newRowsName} case Some(:final value))
      ${literal(column.key)}: newRelatedRow(value.toRow()),''').join('\n')}
  };''';
  return '''
${imports({
    ..._payloadUris(table, package, o: hasOption || one.isNotEmpty),
    for (final column in newRows) _model(package, '${column.related!.file}_draft'),
    if (table.checksCreate && table.ruledColumns.isNotEmpty) _model(package, '${table.file}_fields'),
  })}

part '${table.file}_create_payload.mapper.dart';

/// The columns of a new row of the `${table.id}` table.
${_payloadAnnotation(table)}
class $name with ${name}Mappable {
  /// Creates ${article(name)} [$name].
  const $name({
    ${parameters.join('\n')}
  })${asserts.isEmpty ? '' : ' : ${asserts.join(', ')}'};

  ${[...ordered.map(field), ...newRows.map(newRowsField)].join('\n\n')}

  /// The `data` argument of the SDK call.
  Map<String, dynamic> toData() $data
${table.checksCreate ? _invalidValuesGetter(table, newRows: newRows) : ''}}
''';
}

/// `order_update_payload.dart`.
String emitUpdatePayload(TableIR table, String package) {
  final name = table.updatePayload;
  bool clearable(ColumnIR column) => column.isNullableOnServer;
  String type(ColumnIR column) {
    final value = column.isArray
        ? 'List<${column.payloadType}>'
        : column.writeType;
    return clearable(column) ? 'Option<Option<$value>>' : 'Option<$value>';
  }

  String field(ColumnIR column) {
    final summary = clearable(column)
        ? '${_payloadSummary(column)} `Some(None)` clears it.'
        : _payloadSummary(column);
    return '${docComment(column.doc(summary), indent: 2)}\n'
        '${fieldAnnotation(column)}'
        'final ${type(column)} ${column.name};';
  }

  return '''
${imports({
    ..._payloadUris(table, package, o: true),
    if (table.checksUpdate) _model(package, '${table.file}_fields'),
  })}

part '${table.file}_update_payload.mapper.dart';

/// The columns of a row of the `${table.id}` table to change.
///
/// `None` leaves a column untouched, `Some(value)` sets it. For an optional
/// column the value is itself an [Option]: `Some(None)` clears the column.
${_payloadAnnotation(table)}
class $name with ${name}Mappable {
  /// Creates ${article(name)} [$name].
  const $name({
    ${table.writeColumns.map((c) => 'this.${c.name} = const Option.none(),').join('\n')}
  });

  ${table.writeColumns.map(field).join('\n\n')}

  /// The `data` argument of the SDK call.
  Map<String, dynamic> toData() => toMap();

  /// Whether at least one column is set to change.
  bool get isNotEmpty => toData().isNotEmpty;
${table.writeColumns.any((c) => c.name == 'isEmpty') ? '' : '''

  /// Whether no column is set to change, so there is nothing to send.
  bool get isEmpty => !isNotEmpty;
'''}${table.checksUpdate ? _invalidValuesGetter(table) : ''}}
''';
}

/// `lead_contact.dart`: the class of the JSON objects of [struct].
String emitStruct(StructIR struct, String package) {
  final name = struct.name;
  final fields = [
    ...struct.fields.where((field) => field.parameter.startsWith('required')),
    ...struct.fields.where((field) => !field.parameter.startsWith('required')),
  ];
  final enums = [
    for (final field in fields)
      if (field.isEnum) field.enumName,
  ];
  final hasOption = fields.any((field) => !field.isPresent);
  final unknowns = [
    for (final field in fields)
      if (field.isEnum)
        unknownElement(
          field.name,
          optional: !field.isPresent,
          list: field.spec.isList,
          one: unknownEnum('$name.${field.key}', origin: 'struct'),
        )
      else if (field.struct?.carriesEnums ?? false)
        unknownElement(
          field.name,
          optional: !field.isPresent,
          list: field.spec.isList,
          one: unknownHolder,
        ),
  ];
  final uris = {
    if (hasOption || enums.isNotEmpty || unknowns.isNotEmpty) _core,
    _mappable,
    if (hasOption) _fpdart,
    for (final nested in struct.nested) _model(package, nested.file),
    for (final name in enums) _model(package, snake(name)),
  }..remove(_model(package, struct.file));
  String field(StructFieldIR field) {
    final what = field.spec.isRequired
        ? 'An object without it does not decode.'
        : field.spec.isList
        ? 'A key that is not there reads as an empty list.'
        : field.spec.defaultValue != null
        ? 'Reads as its default when the key is not there.'
        : '`None` when the key is not there.';
    final key = field.key == field.name
        ? ''
        : '@MappableField(key: ${literal(field.key)})\n';
    return '/// `${field.key}`. $what\n'
        '$key'
        'final ${field.type} ${field.name};';
  }

  return '''
${imports(uris)}

part '${struct.file}.mapper.dart';

${docComment('An object of the struct `$name` of the spec: JSON kept in a text column or passed to a function.\n\n'
  'The server checks nothing in it, so the spec is all that says what is '
  'there. A column is written whole: to change one object, read the row, '
  'change a copy of the object with `copyWith` and write the column back.')}
@MappableClass(${modelAnnotation(hasOption: hasOption, enums: enums, hooks: const ["UnmappedPropertiesHook('$unknownKeysField')"])})
class $name with ${name}Mappable${reportsClause(unknowns)} {
  /// Creates ${article(name)} [$name].
  const $name({
    ${fields.map((field) => field.parameter).join('\n')}
    this.$unknownKeysField = const {},
  });

  /// Deserialization factory from [Map].
  static const $name Function(Map<String, dynamic>) fromMap =
      ${name}Mapper.fromMap;

  ${fields.map(field).join('\n\n')}

  /// The keys of the object the spec does not list, with their values.
  ///
  /// Something else wrote them: another build of the application, a site,
  /// an admin panel. They are kept so that writing the object back does not
  /// erase them. `copyWith` carries them over; an object built anew has
  /// none.
  final Map<String, dynamic> $unknownKeysField;
${unknownValuesGetter(unknowns, 'this object and the objects it holds')}}
''';
}

/// The enum of the field [field] of a struct.
String emitStructEnum(StructFieldIR field) => emitServerEnum(
  name: field.enumName,
  doc:
      'The values of the `${field.key}` key of the struct '
      '`${field.owner.name}`.',
  values: field.spec.values,
);

/// The draft of a row of [table]: what `createRows` and `upsertRows` send
/// for each row.
String emitDraft(TableIR table, String package) {
  final name = table.draft;
  final policy = table.spec.permissions;
  final policyFields = [
    for (final MapEntry(key: parameter, value: type)
        in policy?.types.entries ?? const <MapEntry<String, String>>[])
      (parameter, type),
  ];
  final permissions = policy == null
      ? r"if (permissions case Some(:final value)) r'$permissions': value,"
      : "r'\$permissions': ${policy.expression},";
  // A ready-made set, or the id of a team or a membership.
  final usesCore =
      policy != null &&
      (policy.expression.contains('RowPermissions') ||
          policyFields.any((field) => field.$2 != 'String'));
  final many =
      '/// A row of the `${table.id}` table for the calls that write many rows '
      'at\n/// once';
  final about = !table.isCreatedWith
      ? '$many.'
      : table.writesDrafts
      ? '$many, or to create with a row that has a relationship to it.'
      : docComment(
          'A new row of the `${table.id}` table to create with a row that has '
          'a relationship to it.',
        );
  final permissionsDoc = !table.isCreatedWith
      ? 'The permissions of the row. `None` leaves the row without any.'
      : 'The permissions of the row. `None` gives a row created with another '
            'the permissions of that one'
            '${table.writesDrafts ? ', any other none' : ''}.';
  return '''
${imports({
    'package:appwrite/appwrite.dart',
    if (usesCore) _core,
    _fpdart,
    _model(package, '${table.file}_create_payload'),
    _model(package, '${table.file}_id'),
  })}

$about
final class $name {
  /// Creates ${article(name)} [$name].
  const $name({
    required this.payload,${policyFields.map((f) => '\nrequired this.${f.$1},').join()}
    this.id = const Option.none(),
    ${policy == null ? 'this.permissions = const Option.none(),' : ''}
  });

  /// The columns of the row.
  final ${table.createPayload} payload;

  /// The id of the row. `None` lets the client make a unique one.
  final Option<${table.idType}> id;

  ${policy == null ? '${docComment(permissionsDoc, indent: 2)}\nfinal Option<List<String>> permissions;' : policyFields.map((f) => '/// What the permissions the spec sets for the table are built from.\nfinal ${f.$2} ${f.$1};').join('\n\n')}

  /// The row as the request sends it.
  Map<String, dynamic> toRow() => {
    ...payload.toData(),
    r'\$id': id.map((id) => id.value).getOrElse(ID.unique),
    $permissions
  };
}
''';
}
