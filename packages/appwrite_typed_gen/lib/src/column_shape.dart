import 'package:appwrite_typed_gen/src/schema.dart';

/// What a column is, whoever says it: the server in its answer, or the
/// `schema` of the spec.
///
/// The two write the same column in different words: the server calls an
/// enum a string with a format, and gives a number without limits the limits
/// of its type. Here they are one.
final class ColumnShape {
  /// Creates a [ColumnShape].
  const ColumnShape({
    required this.type,
    this.size,
    this.isArray = false,
    this.isRequired = false,
    this.min,
    this.max,
    this.defaultValue,
    this.elements = const [],
    this.encrypt = false,
    this.description,
    this.relation,
  });

  /// Reads a [column] as the server describes it.
  factory ColumnShape.of(ColumnSchema column) {
    final type = switch (column.format) {
      final String format when formats.contains(format) => format,
      _ => column.type,
    };
    return ColumnShape(
      type: type,
      size: sized.contains(type) ? column.size : null,
      isArray: column.isArray,
      isRequired: column.isRequired,
      min: switch (column.min) {
        final min? when min > lowest(type) => min,
        _ => null,
      },
      max: switch (column.max) {
        final max? when max < highest(type) => max,
        _ => null,
      },
      defaultValue: column.defaultValue,
      elements: column.elements,
      encrypt: column.raw['encrypt'] == true,
      description: switch (column.description) {
        '' => null,
        final text => text,
      },
      relation: type != relationship
          ? null
          : RelationShape(
              table: column.relatedTable ?? '',
              kind: column.relationType ?? '',
              onDelete: column.raw['onDelete'] as String? ?? 'restrict',
              twoWay: column.isTwoWay ? column.twoWayKey : null,
              isChild: column.side == 'child',
            ),
    );
  }

  /// The type of a column that holds a related row.
  static const relationship = 'relationship';

  /// The types the server calls a string with a format.
  static const formats = {'email', 'url', 'ip', 'enum'};

  /// The types that hold text of any kind a person writes.
  static const texts = {'varchar', 'text', 'mediumtext', 'longtext', 'string'};

  /// The types written with a length.
  static const sized = {'varchar', 'string'};

  /// The types with limits.
  static const numbers = {'integer', 'bigint', 'double'};

  /// The types of a place on the map.
  static const shapes = {'point', 'linestring', 'polygon'};

  /// Every type a column can have but a relationship.
  static const Set<String> types = {
    ...texts,
    ...numbers,
    'boolean',
    'datetime',
    ...formats,
    ...shapes,
  };

  /// The least value a column of [type] can hold: the limit the server gives
  /// a column that has none.
  static num lowest(String type) =>
      type == 'double' ? -double.maxFinite : -0x8000000000000000;

  /// The greatest value a column of [type] can hold.
  static num highest(String type) =>
      type == 'double' ? double.maxFinite : 0x7fffffffffffffff;

  /// One of [types], or [relationship].
  final String type;

  /// The greatest length of the text, for one of [sized].
  final int? size;

  /// Whether the column holds a list.
  final bool isArray;

  /// Whether every row has a value.
  final bool isRequired;

  /// The least value, when it is limited.
  final num? min;

  /// The greatest value, when it is limited.
  final num? max;

  /// What a row made without a value gets.
  final Object? defaultValue;

  /// The values of an enum.
  final List<String> elements;

  /// Whether the server keeps the values encrypted.
  final bool encrypt;

  /// What the column is for. Null when it is not said.
  final String? description;

  /// What the column is related to, for a [relationship].
  final RelationShape? relation;

  /// The type as the schema of the spec writes it: `varchar(255)[]?`.
  String get notation => switch (relation) {
    final relation? => '${relation.kind} relation to ${relation.table}',
    null => [
      type,
      if (size != null) '($size)',
      if (isArray) '[]',
      if (!isRequired) '?',
    ].join(),
  };

  /// The same column with another value of some of its properties.
  ColumnShape copyWith({
    int? size,
    bool? isRequired,
    num? Function()? min,
    num? Function()? max,
    Object? Function()? defaultValue,
    List<String>? elements,
    String? description,
    RelationShape? relation,
  }) => ColumnShape(
    type: type,
    size: size ?? this.size,
    isArray: isArray,
    isRequired: isRequired ?? this.isRequired,
    min: min == null ? this.min : min(),
    max: max == null ? this.max : max(),
    defaultValue: defaultValue == null ? this.defaultValue : defaultValue(),
    elements: elements ?? this.elements,
    encrypt: encrypt,
    description: description ?? this.description,
    relation: relation ?? this.relation,
  );

  /// The column [key] as the server would describe it.
  ColumnSchema toSchema(String key) => ColumnSchema({
    'key': key,
    'description': description ?? '',
    'type': formats.contains(type) ? 'string' : type,
    'required': isRequired,
    'array': isArray,
    if (formats.contains(type)) 'format': type,
    'size': ?size,
    if (type == 'enum') 'elements': elements,
    if (numbers.contains(type)) ...{
      'min': min ?? lowest(type),
      'max': max ?? highest(type),
    },
    if (texts.contains(type)) 'encrypt': encrypt,
    if (relation case final relation?) ...{
      'relatedTable': relation.table,
      'relationType': relation.kind,
      'twoWay': relation.twoWay != null,
      'twoWayKey': relation.twoWay ?? key,
      'onDelete': relation.onDelete,
      'side': relation.isChild ? 'child' : 'parent',
    } else
      'default': defaultValue,
  });
}

/// What a column of a relationship is related to, and how.
final class RelationShape {
  /// Creates a [RelationShape].
  const RelationShape({
    required this.table,
    required this.kind,
    required this.onDelete,
    this.twoWay,
    this.isChild = false,
  });

  /// The kinds of a relationship, named from the side that holds it.
  static const kinds = {'oneToOne', 'oneToMany', 'manyToOne', 'manyToMany'};

  /// What can happen to the related rows when a row is deleted.
  static const mutations = {'restrict', 'cascade', 'setNull'};

  /// The id of the related table.
  final String table;

  /// One of [kinds].
  final String kind;

  /// One of [mutations].
  final String onDelete;

  /// The key of the column of the related table that is the other side of
  /// the relationship, when there is one.
  final String? twoWay;

  /// Whether this is that other side: the relationship is described in the
  /// related table.
  final bool isChild;
}

/// Whether two default values of a column of [type] are the same: a moment
/// can be written in several ways, and so can a number.
bool isSameDefault(String type, Object? a, Object? b) {
  if (a is String && b is String && type == 'datetime') {
    final (one, other) = (DateTime.tryParse(a), DateTime.tryParse(b));
    return one != null && other != null ? one.isAtSameMomentAs(other) : a == b;
  }
  if (a is List && b is List) {
    return a.length == b.length &&
        a.indexed.every((item) => isSameDefault(type, item.$2, b[item.$1]));
  }
  return a == b;
}
