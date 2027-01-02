import 'package:appwrite_typed_gen/src/emit/auth.dart';
import 'package:appwrite_typed_gen/src/emit/buckets.dart';
import 'package:appwrite_typed_gen/src/emit/teams.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';

/// One parameter of a fake: the field it fills, and what with when the test
/// does not say.
class _Field {
  /// A field whose [value] is a constant: the default of the parameter.
  const _Field(this.name, this.type, this.value) : isConstant = true;

  /// A field whose [value] is made anew: the parameter is nullable, and null
  /// stands for it.
  const _Field.made(this.name, this.type, this.value) : isConstant = false;

  final String name;
  final String type;
  final String value;
  final bool isConstant;

  String get parameter => isConstant ? '$type $name = $value' : '$type? $name';

  String get argument => isConstant ? '$name: $name' : '$name: $name ?? $value';
}

/// When everything happened in the models of a test.
const _moment = '_moment';

/// `testing.dart`: a function for each model a test of the application may
/// need, which fills in every field the test does not care about, and the one
/// that gives `any` of `mocktail` its values. [emitted] has the files of the
/// package so far.
String emitTesting({
  required Set<String> emitted,
  required String package,
  required List<TableIR> tables,
  required List<StructIR> structs,
  required List<BucketIR> buckets,
  required AuthIR? auth,
  TeamsIR? teams,
}) {
  final views = [
    for (final table in tables) ...[
      if (table.hasDocument) table.view,
      ...table.slices.values,
      if (table.eventView case final events? when events != table.view) events,
    ],
  ];
  // The classes a fake is named after as they are. A row is named without
  // `Document`, unless that is one of them.
  final plain = {
    for (final struct in structs) struct.name,
    for (final bucket in buckets) bucket.fileType,
    if (auth != null) 'AuthUser',
    if (teams != null) ...['Team', 'TeamMember', 'TeamMembership'],
  };
  String ofRow(String document) {
    final short = document.substring(0, document.length - 'Document'.length);
    return plain.contains(short) ? 'fake$document' : 'fake$short';
  }

  final fakes = [
    for (final view in views) ...[
      _fake(ofRow(view.name), view.name, [
        _id(view.table.idType, view.table),
        ..._dates,
        for (final column in view.readColumns) _column(column, view),
      ]),
      for (final projection in view.projections)
        _fake(ofRow(projection.name), projection.name, [
          _id(projection.table.idType, projection.table),
          for (final date in _dates)
            if (projection.dates.contains('\$${date.name}')) date,
          for (final column in projection.readColumns)
            _column(column, projection),
        ]),
    ],
    for (final struct in structs)
      _fake('fake${struct.name}', struct.name, struct.fields.map(_structField)),
    for (final bucket in buckets)
      _fake('fake${bucket.fileType}', bucket.fileType, [
        _Field(
          'id',
          bucket.idType,
          'const ${bucket.idType}(${literal(bucket.file)})',
        ),
        const _Field('name', 'String', "'file.txt'"),
        const _Field('mimeType', 'String', "'text/plain'"),
        const _Field('size', 'int', '1'),
        const _Field(
          'signature',
          'String',
          // The MD5 of nothing.
          "'d41d8cd98f00b204e9800998ecf8427e'",
        ),
        ..._dates,
        const _Field('permissions', 'List<String>', 'const []'),
      ]),
    if (auth != null)
      _fake('fakeAuthUser', 'AuthUser', [
        const _Field('id', 'AuthUserId', "const AuthUserId('user')"),
        for (final name in ['name', 'email', 'phone'])
          _Field(name, 'Option<String>', 'const Option.none()'),
        const _Field('isEmailVerified', 'bool', 'false'),
        const _Field('isPhoneVerified', 'bool', 'false'),
        const _Field('hasMfa', 'bool', 'false'),
        const _Field('isActive', 'bool', 'true'),
        _Field('labels', 'Set<${auth.labelType}>', 'const {}'),
        const _Field('unknownLabels', 'Set<String>', 'const {}'),
        _Field(
          'prefs',
          auth.prefsType,
          auth.hasPrefs ? 'const AuthPrefs()' : 'unit',
        ),
        const _Field('targets', 'List<AuthTarget<AuthUserId>>', 'const []'),
        const _Field.made('registeredAt', 'DateTime', _moment),
      ]),
    if (teams != null) ...[
      _fake('fakeTeam', 'Team', [
        const _Field('id', 'TeamId', "const TeamId('team')"),
        const _Field('name', 'String', "'Team'"),
        const _Field('memberCount', 'int', '1'),
        _Field(
          'prefs',
          teams.prefs.type,
          teams.prefs.isNotEmpty ? 'const TeamPrefs()' : 'unit',
        ),
        ..._dates,
      ]),
      _fake('fakeTeamMember', 'TeamMember', [
        const _Field('id', 'MembershipId', "const MembershipId('membership')"),
        const _Field('teamId', 'TeamId', "const TeamId('team')"),
        const _Field('userId', 'Option<AuthUserId>', 'const Option.none()'),
        for (final name in ['name', 'email', 'phone'])
          _Field(name, 'Option<String>', 'const Option.none()'),
        ..._membership,
      ]),
      _fake('fakeTeamMembership', 'TeamMembership', [
        const _Field('id', 'MembershipId', "const MembershipId('membership')"),
        const _Field('userId', 'AuthUserId', "const AuthUserId('user')"),
        const _Field('teamId', 'TeamId', "const TeamId('team')"),
        const _Field('teamName', 'String', "'Team'"),
        ..._membership,
      ]),
    ],
  ].join('\n\n');
  final fallbacks = _fallbacks(
    package: package,
    emitted: emitted,
    tables: tables,
    structs: structs,
  );
  final source = '$fakes\n$fallbacks';
  return '''
/// Models of `$package` for the tests of the application.
///
/// Each function makes one with every field filled in, so a test names only
/// the fields it is about. What is filled in is always the same: two calls
/// without arguments give equal rows. Give them an `id` each when a test
/// needs two.
library;

${imports({'package:$package/$package.dart', if (RegExp(r'\b(Option|Unit)\b').hasMatch(source)) 'package:fpdart/fpdart.dart'})}

${source.contains(_moment) ? 'final $_moment = DateTime.utc(2026);\n' : ''}
$fakes

$fallbacks
''';
}

/// The function that registers a value of every type of this package a method
/// of its clients takes. An id is a string for `any`, and lists, dates and
/// plain values have one in `mocktail` itself.
String _fallbacks({
  required String package,
  required Set<String> emitted,
  required List<TableIR> tables,
  required List<StructIR> structs,
}) {
  bool has(String file) => emitted.contains('lib/src/models/$file.dart');
  final enums = <String, String>{
    for (final table in tables)
      for (final column in table.enums)
        if (has(snake(column.enumName)))
          column.enumName: column.enumConstantOf(column.schema.elements.first),
  };
  final values = [
    'const Option<Never>.none()',
    for (final table in tables) ...[
      if (has('${table.file}_create_payload')) _createPayload(table),
      if (has('${table.file}_update_payload')) 'const ${table.updatePayload}()',
      // The column of `increment` and `decrement`.
      if ({'increment', 'decrement'}.any(table.spec.operations.contains))
        if (table.columns.where(_isNumber).firstOrNull case final column?)
          '${table.fields}.${column.name}',
    ],
    for (final MapEntry(key: name, value: constant) in enums.entries)
      '$name.$constant',
    for (final struct in structs) 'fake${struct.name}()',
  ];
  return '''
/// Registers a value for `any` and `captureAny` of `mocktail`, for each type
/// the methods of the clients of this package take: optional parameters,
/// payloads, structs, enums. Call it once:
///
/// ```dart
/// setUpAll(() => register${pascal(package)}FallbackValues(registerFallbackValue));
/// ```
void register${pascal(package)}FallbackValues(
  void Function(Object value) register,
) {
  ${values.map((value) => 'register($value);').join('\n')}
}''';
}

bool _isNumber(ColumnIR column) =>
    !column.isArray &&
    column.conversion == null &&
    (column.kind == Kind.integer || column.kind == Kind.float);

/// The smallest new row of [table]: its required columns.
String _createPayload(TableIR table) {
  final fields = [
    for (final column in table.writeColumns)
      if (column.isRequiredOnCreate) _column(column, table.view),
  ];
  final isConstant = fields.every((field) => field.isConstant);
  String value(_Field field) {
    // A payload takes the value of an enum as it is.
    final known = RegExp(r'^const KnownValue\((.*)\)$').firstMatch(field.value);
    if (known != null) return known[1]!;
    if (field.type == 'double') {
      return field.value.replaceFirst(RegExp(r'\.0$'), '');
    }
    return isConstant
        ? field.value.replaceFirst(RegExp('^const '), '')
        : field.value;
  }

  return '${isConstant ? 'const ' : ''}${table.createPayload}('
      '${fields.map((field) => '${field.name}: ${value(field)}').join(', ')}'
      ')';
}

String _fake(String name, String model, Iterable<_Field> fields) =>
    '''
/// ${pascal(article(model))} [$model] for a test.
$model $name({
  ${fields.map((field) => '${field.parameter},').join('\n')}
}) => $model(
  ${fields.map((field) => '${field.argument},').join('\n')}
);''';

/// The fields a member of a team and a membership of the account share:
/// a confirmed owner, and an owner whenever the roles have `owner`.
const _membership = [
  _Field('roles', 'Set<TeamRole>', 'const {TeamRole.owner}'),
  _Field('unknownRoles', 'Set<String>', 'const {}'),
  _Field.made('isOwner', 'bool', 'roles.contains(TeamRole.owner)'),
  _Field('isConfirmed', 'bool', 'true'),
  _Field.made('invitedAt', 'DateTime', _moment),
  _Field.made('joinedAt', 'Option<DateTime>', 'Option.of($_moment)'),
];

const _dates = [
  _Field.made('createdAt', 'DateTime', _moment),
  _Field.made('updatedAt', 'DateTime', _moment),
];

_Field _id(String type, TableIR table) =>
    _Field('id', type, 'const $type(${literal(table.file)})');

/// The field of [column] in a model of [view], which may be the part of a
/// related row a relationship loads.
_Field _column(ColumnIR column, ViewIR view) {
  final name = column.name;
  final type = column.kind == Kind.relation
      ? view.readType(column)
      : column.readType;
  if (column.isArray) return _Field(name, 'List<$type>', 'const []');
  if (!column.isPresent) {
    return _Field(name, 'Option<$type>', 'const Option.none()');
  }
  if (column.defaultValue != null) {
    return _Field(name, type, column.readDefaultLiteral);
  }
  return switch (column.conversion) {
    JsonConversion(isList: true) => _Field(name, type, 'const []'),
    JsonConversion(:final struct?) => _Field.made(
      name,
      type,
      'fake${struct.name}()',
    ),
    UriConversion() => _Field.made(
      name,
      type,
      "Uri.parse('https://example.com')",
    ),
    DurationConversion(:final unit) => _Field(name, type, switch (_whole(
      column,
    )) {
      0 => 'Duration.zero',
      final count => 'const Duration($unit: $count)',
    }),
    _ => switch (column.kind) {
      Kind.string when column.bucket != null => _Field(
        name,
        type,
        // The id of the fake of the file.
        'const $type(${literal(snake(column.bucket!.modelName))})',
      ),
      Kind.string => _Field(name, type, literal(_text(column))),
      Kind.integer => _Field(name, type, '${_whole(column)}'),
      Kind.float => _Field(name, type, '${_number(column).toDouble()}'),
      Kind.boolean => _Field(name, type, 'false'),
      Kind.datetime => _Field.made(name, type, _moment),
      Kind.enumeration => _Field(
        name,
        type,
        'const KnownValue(${column.enumName}.'
        '${column.enumConstantOf(column.schema.elements.first)})',
      ),
      Kind.geometry => _Field(name, type, switch (column.geometryType) {
        'GeoPoint' => 'const GeoPoint(longitude: 0, latitude: 0)',
        'GeoLine' =>
          'const GeoLine([GeoPoint(longitude: 0, latitude: 0), '
              'GeoPoint(longitude: 1, latitude: 1)])',
        _ =>
          'const GeoPolygon([[GeoPoint(longitude: 0, latitude: 0), '
              'GeoPoint(longitude: 1, latitude: 0), '
              'GeoPoint(longitude: 1, latitude: 1), '
              'GeoPoint(longitude: 0, latitude: 0)]])',
      }),
      Kind.relation => throw StateError('a relationship is never required'),
    },
  };
}

/// A text the server would take for [column]: its name, or an address when
/// the column holds one.
String _text(ColumnIR column) {
  final text = switch (column.schema.format) {
    'email' => 'user@example.com',
    'url' => 'https://example.com',
    'ip' => '127.0.0.1',
    _ => column.name,
  };
  final size = column.schema.size;
  return size != null && size > 0 && size < text.length
      ? text.substring(0, size)
      : text;
}

/// The number closest to zero the server would take for [column].
num _number(ColumnIR column) =>
    switch ((column.schema.min, column.schema.max)) {
      (final min?, _) when min > 0 => min,
      (_, final max?) when max < 0 => max,
      _ => 0,
    };

int _whole(ColumnIR column) => _number(column).round();

_Field _structField(StructFieldIR field) {
  final StructFieldIR(:name, :type, :spec) = field;
  if (spec.isList) return _Field(name, type, 'const []');
  if (!field.isPresent) return _Field(name, type, 'const Option.none()');
  if (field.defaultLiteral case final value?) return _Field(name, type, value);
  if (field.struct case final struct?) {
    return _Field.made(name, type, 'fake${struct.name}()');
  }
  return _Field(name, type, switch (spec.type) {
    'enum' =>
      'const KnownValue(${field.enumName}.'
          '${enumConstants(spec.values)[spec.values.first]})',
    'int' => '0',
    'double' => '0.0',
    'bool' => 'false',
    _ => literal(name),
  });
}
