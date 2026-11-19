import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:source_span/source_span.dart';

/// The plain types a value inside JSON can have, spec name to Dart type.
const shapeScalars = {
  'string': 'String',
  'int': 'int',
  'double': 'double',
  'bool': 'bool',
};

final _shapeName = RegExp(r'^[A-Z][A-Za-z0-9]*$');

/// Whether [name] is written as the name of a shape: in UpperCamelCase.
bool isShapeName(String name) => _shapeName.hasMatch(name);

/// The name of the field every class of a shape has for the keys of the
/// object the spec does not list.
const unknownKeysField = 'unknownKeys';

/// What a class of a shape has besides the fields of the spec.
const Set<String> _classMembers = {
  ...objectMembers,
  unknownKeysField,
  'copyWith', 'fromMap', 'fromJson', 'toMap', 'toJson', //
};

/// One field of a shape: a key of the JSON object and what it holds.
class ShapeFieldSpec {
  /// Creates a [ShapeFieldSpec].
  const ShapeFieldSpec({
    required this.key,
    required this.name,
    required this.type,
    this.isList = false,
    this.values = const [],
    this.defaultValue,
    this.isRequired = false,
    this.span,
  });

  /// Reads the field [key] of the shape [shape].
  factory ShapeFieldSpec.read(String shape, SpecText key, SpecNode node) {
    final at = 'Shape `$shape`, field `$key`';
    final settings = switch (node) {
      SpecScalar(value: String()) => null,
      SpecMap() =>
        node.map(at)..keys(const {
          'type', 'list', 'values', 'default', 'required', 'name', //
        }),
      _ => node.fail(
        '$at must be a type, the name of a shape, or a mapping with `type` '
        'or `list`.',
      ),
    };
    final nameNode = settings?['name'];
    final name = nameNode?.name() ?? camel(key.value);
    final problem = !RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name)
        ? 'is not a name a Dart field can have'
        : dartKeywords.contains(name)
        ? 'is a word of Dart'
        : _classMembers.contains(name)
        ? 'is what every generated class already has'
        : null;
    if (problem != null) {
      throw GenerationException(
        nameNode == null
            ? '$at: the field of the key would be named `$name`, which '
                  '$problem. Give the field a name of its own: '
                  '`{type: ..., name: ...}`. The key of the JSON stays as it '
                  'is.'
            : '$at: `name: $name` $problem. A field is named in '
                  'lowerCamelCase.',
        span: nameNode?.span ?? key.span,
      );
    }
    final listNode = settings?['list'];
    final typeNode = settings == null ? node : settings['type'];
    if (settings != null && (listNode == null) == (typeNode == null)) {
      node.fail(
        '$at needs either `type`, for one value, or `list`, for a list of '
        'them.',
      );
    }
    final isList = listNode != null;
    final named = (listNode ?? typeNode)!;
    final type = named.name();
    final known = [...shapeScalars.keys, if (!isList) 'enum'];
    if (!known.contains(type) && !isShapeName(type)) {
      named.fail(
        '$at: unknown type `$type`. Known types: ${known.join(', ')}, or '
        'the name of a shape, in UpperCamelCase.',
        hint: didYouMean(type, known),
      );
    }
    final values = [
      for (final value in settings?['values']?.list().names() ?? <SpecText>[])
        value.value,
    ];
    if ((type == 'enum') != values.isNotEmpty) {
      node.fail(
        '$at: `values` lists the values of an `enum` and goes with no other '
        'type.',
      );
    }
    if (values.toSet().length != values.length) {
      settings!['values']!.fail('$at: a value of the enum is listed twice.');
    }
    final isRequired = settings?['required']?.boolean() ?? false;
    final defaultNode = settings?['default'];
    final defaultValue = switch (defaultNode) {
      null => null,
      // A value of an enum is text, however YAML reads what was written.
      SpecScalar() when type == 'enum' => defaultNode.name(),
      SpecScalar(:final value?) => value,
      _ => defaultNode.fail('$at: the default must be a single value.'),
    };
    if (isList && (isRequired || defaultNode != null)) {
      node.fail(
        '$at: a list takes neither `required` nor `default`: a key that is '
        'not there reads as an empty list.',
      );
    }
    if (isRequired && defaultNode != null) {
      node.fail(
        '$at: `required` and `default` exclude each other: a required key '
        'is always there.',
      );
    }
    final fits = switch (type) {
      _ when defaultValue == null => true,
      'string' => defaultValue is String,
      'int' => defaultValue is int,
      'double' => defaultValue is num,
      'bool' => defaultValue is bool,
      'enum' => values.contains(defaultValue),
      // An object has no value the spec could spell.
      _ => false,
    };
    if (!fits) {
      defaultNode!.fail(
        '$at: the default `$defaultValue` is not a value of the type '
        '`$type`.',
      );
    }
    return ShapeFieldSpec(
      key: key.value,
      name: name,
      type: type,
      isList: isList,
      values: values,
      defaultValue: defaultValue,
      isRequired: isRequired,
      span: key.span,
    );
  }

  /// The key of the JSON object.
  final String key;

  /// The name of the Dart field: the key in lowerCamelCase, unless the spec
  /// names the field itself.
  final String name;

  /// A key of [shapeScalars], `enum`, or the name of a shape.
  final String type;

  /// Whether the key holds a list of [type].
  final bool isList;

  /// The values of an `enum` field.
  final List<String> values;

  /// What the field reads as when the key is not there, or null when there
  /// is no such value.
  final Object? defaultValue;

  /// Whether an object without the key cannot be read.
  final bool isRequired;

  /// Where the field is declared in the spec file.
  final SourceSpan? span;

  /// The shape the field holds, or null when it holds a plain value.
  String? get shape => isShapeName(type) ? type : null;
}

/// A named structure of JSON kept in a text column: an object with the keys
/// the spec lists.
class ShapeSpec {
  /// Creates a [ShapeSpec].
  const ShapeSpec({required this.name, required this.fields, this.span});

  /// Reads the shape [name] of the `shapes` section.
  factory ShapeSpec.read(SpecText name, SpecNode node) {
    final at = 'Shape `$name`';
    if (!isShapeName(name.value)) {
      throw GenerationException(
        '$at: a shape is named in UpperCamelCase, for example '
        '`LeadContact`: it is the name of the generated class.',
        span: name.span,
      );
    }
    final yaml = node.map(at);
    if (yaml.isEmpty) yaml.fail('$at lists no fields.');
    final fields = [
      for (final (key, field) in yaml.entries())
        ShapeFieldSpec.read(name.value, key, field),
    ];
    final names = <String>{};
    for (final field in fields) {
      if (!names.add(field.name)) {
        throw GenerationException(
          '$at: two keys become the field `${field.name}`.',
          span: field.span,
        );
      }
    }
    return ShapeSpec(name: name.value, fields: fields, span: name.span);
  }

  /// The name of the shape, which is the name of the generated class.
  final String name;

  /// The fields, in the order the spec lists them.
  final List<ShapeFieldSpec> fields;

  /// Where the shape is declared in the spec file.
  final SourceSpan? span;
}

/// What a text column that holds JSON holds: an object of a shape, or a
/// list.
class JsonSpec {
  /// Creates a [JsonSpec].
  const JsonSpec({required this.type, required this.isList, this.span});

  /// Reads what the column [column] of the table [table] holds.
  factory JsonSpec.read(String table, SpecText column, SpecNode node) {
    final at = 'Table `$table`, `json`, column `$column`';
    final listNode = switch (node) {
      SpecScalar(value: String()) => null,
      SpecMap() => (node.map(at)..keys(const {'list'})).need(
        'list',
        '$at must be the name of a shape, or `{list: ...}` for a list.',
      ),
      _ => node.fail(
        '$at must be the name of a shape, or `{list: ...}` for a list.',
      ),
    };
    final named = listNode ?? node;
    final type = named.name();
    final isList = listNode != null;
    if (!isShapeName(type) && !(isList && shapeScalars.containsKey(type))) {
      named.fail(
        isList
            ? '$at: a list holds ${shapeScalars.keys.join(', ')} or objects '
                  'of a shape, named in UpperCamelCase. `$type` is neither.'
            : '$at: `$type` is not the name of a shape. A column holds an '
                  'object of a shape, or a list: `{list: $type}`.',
      );
    }
    return JsonSpec(type: type, isList: isList, span: column.span);
  }

  /// A key of [shapeScalars] or the name of a shape.
  final String type;

  /// Whether the column holds a list of [type].
  final bool isList;

  /// Where the column is listed in the spec file.
  final SourceSpan? span;

  /// The shape the column holds, or null for a list of plain values.
  String? get shape => isShapeName(type) ? type : null;
}

/// A Dart type a column is read as in place of the one its server type
/// gives: the `as` key of a table.
class ConversionSpec {
  /// Creates a [ConversionSpec].
  const ConversionSpec({required this.type, this.unit, this.span});

  /// Reads what the column [column] of the table [table] is read as.
  factory ConversionSpec.read(String table, SpecText column, SpecNode node) {
    final at = 'Table `$table`, `as`, column `$column`';
    final settings = switch (node) {
      SpecScalar(value: String()) => null,
      SpecMap() => node.map(at)..keys(const {'type', 'unit'}),
      _ => node.fail('$at must be a type or a mapping with `type`.'),
    };
    final typeNode = settings == null ? node : settings['type'];
    final type = typeNode?.name();
    if (type == null || !types.contains(type)) {
      (typeNode ?? node).fail(
        '$at: unknown type `$type`. Known types: ${types.join(', ')}.',
        hint: type == null ? null : didYouMean(type, types),
      );
    }
    final unitNode = settings?['unit'];
    final unit = unitNode?.name();
    if (type == 'duration') {
      if (unit == null || !units.contains(unit)) {
        (unitNode ?? node).fail(
          '$at: a duration needs `unit`, what one unit of the column stands '
          'for: ${units.join(', ')}. For example '
          '`{type: duration, unit: seconds}`.',
          hint: unit == null ? null : didYouMean(unit, units),
        );
      }
    } else if (unitNode != null) {
      unitNode.fail('$at: `unit` goes with `duration` and no other type.');
    }
    return ConversionSpec(type: type, unit: unit, span: column.span);
  }

  /// The types a column can be read as.
  static const types = ['uri', 'duration'];

  /// What one unit of a column read as a duration can stand for.
  static const units = ['milliseconds', 'seconds', 'minutes', 'hours', 'days'];

  /// One of [types].
  final String type;

  /// One of [units], for a duration.
  final String? unit;

  /// Where the column is listed in the spec file.
  final SourceSpan? span;
}

/// Reads the `shapes` section and checks that the shapes fit each other:
/// every name a field refers to exists, and no shape holds itself.
List<ShapeSpec> readShapes(SpecNode? node, Problems problems) {
  if (node == null) return const [];
  final shapes = <ShapeSpec>[
    for (final (name, shape)
        in problems.guard(() => node.map('`shapes`').entries()) ??
            const <(SpecText, SpecNode)>[])
      ?problems.guard(() => ShapeSpec.read(name, shape)),
  ];
  final byName = {for (final shape in shapes) shape.name: shape};
  for (final shape in shapes) {
    for (final field in shape.fields) {
      final name = field.shape;
      if (name == null || byName.containsKey(name)) continue;
      problems.add(
        Problem(
          'Shape `${shape.name}`, field `${field.key}`: there is no shape '
          '`$name`.',
          span: field.span,
          hint: didYouMean(name, byName.keys),
        ),
      );
    }
  }
  bool reaches(ShapeSpec from, String target, Set<String> seen) =>
      from.fields.any(
        (field) => switch (field.shape) {
          null => false,
          final name when name == target => true,
          final name =>
            seen.add(name) &&
                byName.containsKey(name) &&
                reaches(byName[name]!, target, seen),
        },
      );
  for (final shape in shapes) {
    if (!reaches(shape, shape.name, {})) continue;
    problems.add(
      Problem(
        'Shape `${shape.name}` holds itself, directly or through another '
        'shape. A shape cannot be nested in itself.',
        span: shape.span,
      ),
    );
  }
  return shapes;
}

/// The names of the shapes reachable from [roots] through the fields of
/// [shapes].
Set<String> reachableShapes(Iterable<String> roots, List<ShapeSpec> shapes) {
  final byName = {for (final shape in shapes) shape.name: shape};
  final reached = <String>{};
  void visit(String name) {
    if (!reached.add(name)) return;
    for (final field in byName[name]?.fields ?? const <ShapeFieldSpec>[]) {
      if (field.shape case final nested?) visit(nested);
    }
  }

  roots.forEach(visit);
  return reached;
}
