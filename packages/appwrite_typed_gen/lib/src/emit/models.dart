import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

const _core = 'package:appwrite_typed/appwrite_typed.dart';
const _mappable = 'package:dart_mappable/dart_mappable.dart';
const _fpdart = 'package:fpdart/fpdart.dart';

String _model(String package, String file) =>
    'package:$package/src/models/$file.dart';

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
    for (final value in values)
      '/// `$value`\n${enumConstant(value)}(${literal(value)})',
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
String modelAnnotation({
  required bool hasOption,
  Iterable<String> enums = const [],
}) {
  final names = enums.toSet().toList()..sort();
  final mappers = [
    if (hasOption) 'OptionMapper()',
    if (names.isNotEmpty) 'EnumValueMapper()',
    for (final name in names) 'ServerEnumMapper<$name>($name.values)',
  ];
  return [
    if (hasOption) 'hook: OptionHook()',
    if (mappers.isNotEmpty) 'includeCustomMappers: [${mappers.join(', ')}]',
  ].join(', ');
}

Iterable<String> _enumsOf(Iterable<ColumnIR> columns) => [
  for (final column in columns)
    if (column.kind == Kind.enumeration) column.enumName,
];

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
    ? 'this.${column.name} = ${_constant(column.readDefaultLiteral)},'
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

String _readField(ViewIR view, ColumnIR column) {
  final arguments = [
    if (column.key != column.name) 'key: ${literal(column.key)}',
    if (_loadMode(view, column) == RelationLoadMode.id) 'hook: RelatedIdHook()',
  ];
  return '${docComment(_readDoc(view, column), indent: 2)}\n'
      '${arguments.isEmpty ? '' : '@MappableField(${arguments.join(', ')})\n'}'
      'final ${_readTypeOf(view, column)} ${column.name};';
}

/// [literal] as it is written for the default of a parameter: a constant
/// that is built says so.
String _constant(String literal) =>
    literal.contains('(') ? 'const $literal' : literal;

/// The import a model needs for the type of [column].
Iterable<String> _readUris(ViewIR view, ColumnIR column, String package) =>
    switch ((column.kind, _loadMode(view, column))) {
      (Kind.enumeration, _) => [
        _core,
        _model(package, snake(column.enumName)),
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
      ],
    };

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
  final intro = view == table.view
      ? 'A row of the `${table.id}` table.'
      : view == table.eventView
      ? 'A row of the `${table.id}` table as a realtime event carries it: '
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
@MappableClass(${modelAnnotation(hasOption: hasOption, enums: _enumsOf(columns))})
class $name with ${name}Mappable {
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
}
''';
}

/// `post_user_document.dart`: the part of a related row a relationship of
/// [view] loads.
String emitProjection(ViewIR view, ColumnIR relation, String package) {
  final related = relation.related!;
  // A related row is read without relationships of its own, so its columns
  // need no view: none of them is a relationship.
  final columns = _readOrder(view.loadOf(relation).columns);
  final hasOption = columns.any((column) => !column.isPresent);
  final uris = {
    _mappable,
    if (hasOption) ...{_core, _fpdart},
    _model(package, '${related.file}_id'),
    for (final column in columns)
      if (column.kind == Kind.enumeration) ...[
        _core,
        _model(package, snake(column.enumName)),
      ] else if (column.bucket case final bucket?)
        _model(package, bucket.idFile),
  };
  String type(ColumnIR column) => column.isArray
      ? 'List<${column.readType}>'
      : column.isPresent
      ? column.readType
      : 'Option<${column.readType}>';
  String field(ColumnIR column) =>
      '${docComment(column.doc(), indent: 2)}\n'
      '${_keyAnnotation(column)}'
      'final ${type(column)} ${column.name};';
  final name = view.projection(relation);
  final where = '`${relation.owner.id}.${relation.key}`';
  return '''
${imports(uris)}

part '${snake(name)}.mapper.dart';

/// The columns of a row of the `${related.id}` table that $where loads into
/// `${view.name}`.
///
/// The spec lists them under `relations`. The other columns of the related
/// row are not requested from the server.
@MappableClass(${modelAnnotation(hasOption: hasOption, enums: _enumsOf(columns))})
class $name with ${name}Mappable {
  /// Creates ${article(name)} [$name].
  const $name({
    required this.id,
    ${columns.map(_readParameter).join('\n')}
  });

  /// Deserialization factory from [Map].
  static const $name Function(Map<String, dynamic>) fromMap =
      ${name}Mapper.fromMap;

  /// Deserialization factory from JSON [String].
  static const $name Function(String) fromJson = ${name}Mapper.fromJson;

  /// The id of the related row.
  @MappableField(key: r'\$id')
  final ${related.idType} id;

  ${columns.map(field).join('\n\n')}
}
''';
}

/// The column reference expression for [column] in its fields class.
String _columnRef(ColumnIR column) {
  final row = column.owner.rowType;
  final key = literal(column.key);
  if (column.kind == Kind.relation) {
    return 'RelationColumn<$row, ${column.related!.rowType}>($key)';
  }
  if (column.isArray) return 'ListColumn<$row, ${column.writeType}>($key)';
  return switch (column.kind) {
    Kind.string when column.bucket != null =>
      'Column<$row, ${column.writeType}>($key)',
    Kind.string => 'StringColumn<$row>($key)',
    Kind.integer => 'NumColumn<$row, int>($key)',
    Kind.float => 'NumColumn<$row, double>($key)',
    Kind.boolean => 'BoolColumn<$row>($key)',
    Kind.datetime => 'DateTimeColumn<$row>($key)',
    Kind.enumeration =>
      'EnumColumn<$row, ${column.enumName}>($key, _${column.name}ToValue)',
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
    for (final column in table.enums) _model(package, snake(column.enumName)),
    for (final column in table.relations) _rowTypeUri(column.related!, package),
    for (final column in table.columns)
      if (column.bucket case final bucket?) _model(package, bucket.idFile),
  }..remove(self);
  final row = table.rowType;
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

  ${table.enums.map((c) => 'static String _${c.name}ToValue(${c.enumName} value) => value.value;').join('\n\n')}
}
''';
}

Set<String> _payloadUris(TableIR table, String package, {required bool o}) => {
  _core,
  _mappable,
  if (o) _fpdart,
  for (final column in table.writeColumns)
    if (column.kind == Kind.enumeration)
      _model(package, snake(column.enumName))
    else if (column.kind == Kind.relation)
      _model(package, '${column.related!.file}_id')
    else if (column.bucket case final bucket?)
      _model(package, bucket.idFile),
};

/// The annotation of a payload class: only what a payload needs is generated,
/// and its map is built by the mapper, with `OptionHook` leaving out the
/// columns the payload does not touch.
/// The annotation of a write payload of [table]. A payload writes the enums
/// themselves, so it lists their mappers, and no `EnumValue`.
String _payloadAnnotation(TableIR table) {
  final mappers = [
    'OptionMapper()',
    for (final name in _enumsOf(table.writeColumns).toSet().toList()..sort())
      'ServerEnumMapper<$name>($name.values)',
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

/// The key annotation of a payload field, when the column key is not the
/// field name.
String _keyAnnotation(ColumnIR column) => column.key == column.name
    ? ''
    : '@MappableField(key: ${literal(column.key)})\n';

String _payloadSummary(ColumnIR column) => column.kind != Kind.relation
    ? column.summary
    : column.isArray
    ? '`${column.key}` — the ids of the related rows of '
          '`${column.related!.id}`.'
    : '`${column.key}` — the id of the related row of '
          '`${column.related!.id}`.';

/// `order_create_payload.dart`.
String emitCreatePayload(TableIR table, String package) {
  final name = table.createPayload;
  final hasOption = table.writeColumns.any(
    (column) => column.isNullableOnServer,
  );
  String type(ColumnIR column) => column.isArray
      ? 'List<${column.writeType}>'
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
      '${_keyAnnotation(column)}'
      'final ${type(column)} ${column.name};';

  final ordered = [
    ...table.writeColumns.where((c) => c.isRequiredOnCreate),
    ...table.writeColumns.where((c) => !c.isRequiredOnCreate),
  ];
  return '''
${imports(_payloadUris(table, package, o: hasOption))}

part '${table.file}_create_payload.mapper.dart';

/// The columns of a new row of the `${table.id}` table.
${_payloadAnnotation(table)}
class $name with ${name}Mappable {
  /// Creates ${article(name)} [$name].
  const $name({
    ${ordered.map(parameter).join('\n')}
  });

  ${ordered.map(field).join('\n\n')}

  /// The `data` argument of the SDK call.
  Map<String, dynamic> toData() => toMap();
}
''';
}

/// `order_update_payload.dart`.
String emitUpdatePayload(TableIR table, String package) {
  final name = table.updatePayload;
  bool clearable(ColumnIR column) => column.isNullableOnServer;
  String type(ColumnIR column) {
    final value = column.isArray
        ? 'List<${column.writeType}>'
        : column.writeType;
    return clearable(column) ? 'Option<Option<$value>>' : 'Option<$value>';
  }

  String field(ColumnIR column) {
    final summary = clearable(column)
        ? '${_payloadSummary(column)} `Some(None)` clears it.'
        : _payloadSummary(column);
    return '${docComment(column.doc(summary), indent: 2)}\n'
        '${_keyAnnotation(column)}'
        'final ${type(column)} ${column.name};';
  }

  return '''
${imports(_payloadUris(table, package, o: true))}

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
}
''';
}
