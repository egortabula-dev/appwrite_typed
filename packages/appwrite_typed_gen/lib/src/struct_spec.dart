import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:source_span/source_span.dart';

/// The plain types a value inside JSON can have, spec name to Dart type.
const structScalars = {
  'string': 'String',
  'int': 'int',
  'double': 'double',
  'bool': 'bool',
};

final _structName = RegExp(r'^[A-Z][A-Za-z0-9]*$');

/// Whether [name] is written as the name of a struct: in UpperCamelCase.
bool isStructName(String name) => _structName.hasMatch(name);

/// The name of the field every class of a struct has for the keys of the
/// object the spec does not list.
const unknownKeysField = 'unknownKeys';

/// What a class of a struct has besides the fields of the spec.
const Set<String> _classMembers = {
  ...objectMembers,
  unknownKeysField,
  'unknownValues',
  'copyWith', 'fromMap', 'fromJson', 'toMap', 'toJson', //
};

/// One field of a struct: a key of the JSON object and what it holds.
class StructFieldSpec {
  /// Creates a [StructFieldSpec].
  const StructFieldSpec({
    required this.key,
    required this.name,
    required this.type,
    this.isList = false,
    this.values = const [],
    this.defaultValue,
    this.isRequired = false,
    this.span,
  });

  /// Reads the field [key] of the struct [struct].
  factory StructFieldSpec.read(String struct, SpecText key, SpecNode node) {
    final at = 'Struct `$struct`, field `$key`';
    final settings = switch (node) {
      SpecScalar(value: String()) => null,
      SpecMap() =>
        node.map(at)..keys(const {
          'type', 'list', 'values', 'default', 'required', 'name', //
        }),
      _ => node.fail(
        '$at must be a type, the name of a struct, or a mapping with `type` '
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
    final written = named.name();
    // `string!` is short for `{type: string, required: true}`.
    final isMarked = written.endsWith('!');
    if (isMarked && settings != null) {
      named.fail(
        isList
            ? '$at: a list takes no `!`. The key is marked by '
                  '`required: true` next to `list`.'
            : '$at: `!` goes with a type written alone. In a mapping the key '
                  'is marked by `required: true`.',
      );
    }
    final type = isMarked ? written.substring(0, written.length - 1) : written;
    final known = [...structScalars.keys, if (!isList) 'enum'];
    if (!known.contains(type) && !isStructName(type)) {
      named.fail(
        '$at: unknown type `$type`. Known types: ${known.join(', ')}, or '
        'the name of a struct, in UpperCamelCase.',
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
    final isRequired = isMarked || (settings?['required']?.boolean() ?? false);
    final defaultNode = settings?['default'];
    final defaultValue = switch (defaultNode) {
      null => null,
      // A value of an enum is text, however YAML reads what was written.
      SpecScalar() when type == 'enum' => defaultNode.name(),
      SpecScalar(:final value?) => value,
      _ => defaultNode.fail('$at: the default must be a single value.'),
    };
    if (isList && defaultNode != null) {
      node.fail(
        '$at: a list takes no `default`: a key that is not there reads as an '
        'empty list, or does not read with `required: true`.',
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
    return StructFieldSpec(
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

  /// A key of [structScalars], `enum`, or the name of a struct.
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

  /// The struct the field holds, or null when it holds a plain value.
  String? get struct => isStructName(type) ? type : null;
}

/// A named structure of JSON kept in a text column: an object with the keys
/// the spec lists.
class StructSpec {
  /// Creates a [StructSpec].
  const StructSpec({required this.name, required this.fields, this.span});

  /// Reads the struct [name] of the `structs` section.
  factory StructSpec.read(SpecText name, SpecNode node) {
    final at = 'Struct `$name`';
    if (!isStructName(name.value)) {
      throw GenerationException(
        '$at: a struct is named in UpperCamelCase, for example '
        '`LeadContact`: it is the name of the generated class.',
        span: name.span,
      );
    }
    final yaml = node.map(at);
    if (yaml.isEmpty) yaml.fail('$at lists no fields.');
    final fields = [
      for (final (key, field) in yaml.entries())
        StructFieldSpec.read(name.value, key, field),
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
    return StructSpec(name: name.value, fields: fields, span: name.span);
  }

  /// The name of the struct, which is the name of the generated class.
  final String name;

  /// The fields, in the order the spec lists them.
  final List<StructFieldSpec> fields;

  /// Where the struct is declared in the spec file.
  final SourceSpan? span;
}

/// What a text column that holds JSON holds: an object of a struct, or a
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
        '$at must be the name of a struct, or `{list: ...}` for a list.',
      ),
      _ => node.fail(
        '$at must be the name of a struct, or `{list: ...}` for a list.',
      ),
    };
    final named = listNode ?? node;
    final type = named.name();
    final isList = listNode != null;
    if (!isStructName(type) && !(isList && structScalars.containsKey(type))) {
      named.fail(
        isList
            ? '$at: a list holds ${structScalars.keys.join(', ')} or objects '
                  'of a struct, named in UpperCamelCase. `$type` is neither.'
            : '$at: `$type` is not the name of a struct. A column holds an '
                  'object of a struct, or a list: `{list: $type}`.',
      );
    }
    return JsonSpec(type: type, isList: isList, span: column.span);
  }

  /// A key of [structScalars] or the name of a struct.
  final String type;

  /// Whether the column holds a list of [type].
  final bool isList;

  /// Where the column is listed in the spec file.
  final SourceSpan? span;

  /// The struct the column holds, or null for a list of plain values.
  String? get struct => isStructName(type) ? type : null;
}

/// A Dart type a column is read as in place of the one its server type
/// gives: the `convert` key of a table.
class ConversionSpec {
  /// Creates a [ConversionSpec].
  const ConversionSpec({required this.type, this.unit, this.span});

  /// Reads what the column [column] of the table [table] is read as.
  factory ConversionSpec.read(String table, SpecText column, SpecNode node) {
    final at = 'Table `$table`, `convert`, column `$column`';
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

/// Reads the `structs` section and checks that the structs fit each other:
/// every name a field refers to exists, and no struct holds itself.
List<StructSpec> readStructs(SpecNode? node, Problems problems) {
  if (node == null) return const [];
  final structs = <StructSpec>[
    for (final (name, struct)
        in problems.guard(() => node.map('`structs`').entries()) ??
            const <(SpecText, SpecNode)>[])
      ?problems.guard(() => StructSpec.read(name, struct)),
  ];
  final byName = {for (final struct in structs) struct.name: struct};
  for (final struct in structs) {
    for (final field in struct.fields) {
      final name = field.struct;
      if (name == null || byName.containsKey(name)) continue;
      problems.add(
        Problem(
          'Struct `${struct.name}`, field `${field.key}`: there is no struct '
          '`$name`.',
          span: field.span,
          hint: didYouMean(name, byName.keys),
        ),
      );
    }
  }
  bool reaches(StructSpec from, String target, Set<String> seen) =>
      from.fields.any(
        (field) => switch (field.struct) {
          null => false,
          final name when name == target => true,
          final name =>
            seen.add(name) &&
                byName.containsKey(name) &&
                reaches(byName[name]!, target, seen),
        },
      );
  for (final struct in structs) {
    if (!reaches(struct, struct.name, {})) continue;
    problems.add(
      Problem(
        'Struct `${struct.name}` holds itself, directly or through another '
        'struct. A struct cannot be nested in itself.',
        span: struct.span,
      ),
    );
  }
  return structs;
}

/// The names of the structs reachable from [roots] through the fields of
/// [structs].
Set<String> reachableStructs(Iterable<String> roots, List<StructSpec> structs) {
  final byName = {for (final struct in structs) struct.name: struct};
  final reached = <String>{};
  void visit(String name) {
    if (!reached.add(name)) return;
    for (final field in byName[name]?.fields ?? const <StructFieldSpec>[]) {
      if (field.struct case final nested?) visit(nested);
    }
  }

  roots.forEach(visit);
  return reached;
}
