import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/own_enum_spec.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:source_span/source_span.dart';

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

  /// `point`, `linestring` and `polygon`.
  geometry,
}

/// A struct of the spec resolved to Dart names: the class of a JSON object.
class StructIR {
  /// Creates a [StructIR].
  StructIR(this.spec);

  /// The struct part of the spec.
  final StructSpec spec;

  /// The fields, in the order the spec lists them.
  late final List<StructFieldIR> fields;

  /// The name of the class.
  String get name => spec.name;

  /// The file name stem of the class.
  String get file => snake(name);

  /// The structs the fields of this one hold.
  Iterable<StructIR> get nested => fields.map((field) => field.struct).nonNulls;

  /// Whether an object of the struct can hold a value of an enum, in a field
  /// of its own or of a struct it holds. A struct cannot hold itself, so this
  /// ends.
  bool get carriesEnums => fields.any(
    (field) => field.isEnum || (field.struct?.carriesEnums ?? false),
  );
}

/// One field of a struct resolved to Dart names and types.
class StructFieldIR {
  /// Creates a [StructFieldIR].
  const StructFieldIR({required this.owner, required this.spec, this.struct});

  /// The struct the field belongs to.
  final StructIR owner;

  /// The field part of the spec.
  final StructFieldSpec spec;

  /// The struct the field holds, or null when it holds a plain value.
  final StructIR? struct;

  /// The key of the JSON object.
  String get key => spec.key;

  /// The Dart field name.
  String get name => spec.name;

  /// Whether the field holds one of a fixed set of values.
  bool get isEnum => spec.type == 'enum';

  /// The name of the generated enum.
  String get enumName => '${owner.name}${pascal(name)}';

  /// The Dart type of one value. A value of an enum is an `EnumValue`, read
  /// and written alike: the JSON is written back whole, so a value this
  /// package was not generated with has to survive the round trip.
  String get valueType =>
      struct?.name ??
      (isEnum ? 'EnumValue<$enumName>' : structScalars[spec.type]!);

  /// Whether an object always gives the field a value.
  bool get isPresent =>
      spec.isList || spec.isRequired || spec.defaultValue != null;

  /// The Dart type of the field.
  String get type => spec.isList
      ? 'List<$valueType>'
      : isPresent
      ? valueType
      : 'Option<$valueType>';

  /// The constructor parameter of the field.
  String get parameter => spec.isRequired
      ? 'required this.$name,'
      : spec.isList
      ? 'this.$name = const [],'
      : 'this.$name = ${defaultLiteral ?? 'const Option.none()'},';

  /// The Dart constant for the default of the field, or null when it has
  /// none.
  String? get defaultLiteral => switch (spec.defaultValue) {
    null => null,
    final String value when isEnum =>
      'const KnownValue($enumName.${enumConstants(spec.values)[value]})',
    final String value => literal(value),
    final num value when spec.type == 'double' => '${value.toDouble()}',
    final value => '$value',
  };
}

/// What a column is read as in place of the Dart type its server type
/// gives.
sealed class ConversionIR {
  const ConversionIR();

  /// The Dart type of one value.
  String get type;

  /// The hook the field of the column needs, as a constant expression, or
  /// null when its mapper is enough.
  String? get hook => null;

  /// The mapper the class of the field has to list, as a constant
  /// expression, or null when the field needs none.
  String? get mapper => null;

  /// How the doc comment of the column names it.
  String get label;
}

/// A text column read as a `Uri`.
final class UriConversion extends ConversionIR {
  /// Creates a [UriConversion].
  const UriConversion();

  @override
  String get type => 'Uri';

  @override
  String get mapper => 'UriMapper()';

  @override
  String get label => 'read as a `Uri`';
}

/// A whole-number column read as a `Duration`.
final class DurationConversion extends ConversionIR {
  /// Creates a [DurationConversion] for a column that counts in [unit].
  const DurationConversion(this.unit);

  /// What one unit of the column stands for: a constant of `DurationUnit`.
  final String unit;

  @override
  String get type => 'Duration';

  @override
  String get hook => 'DurationHook(DurationUnit.$unit)';

  @override
  String get mapper => 'DurationMapper()';

  @override
  String get label => 'a `Duration` counted in $unit';
}

/// A text column that holds JSON.
final class JsonConversion extends ConversionIR {
  /// Creates a [JsonConversion].
  const JsonConversion({
    required this.element,
    required this.isList,
    this.struct,
  });

  /// The Dart type of the object, or of one element of the list.
  final String element;

  /// Whether the column holds a list.
  final bool isList;

  /// The struct of the object, or of the elements of the list, or null for a
  /// list of plain values.
  final StructIR? struct;

  @override
  String get type => isList ? 'List<$element>' : element;

  @override
  String get hook => 'JsonTextHook()';

  @override
  String get label =>
      isList ? 'JSON, a list of `$element`' : 'JSON, `$element`';
}

/// The structs the columns of [tables] hold and [roots], with the structs
/// those hold, in the order of their names.
List<StructIR> structsOf(
  Iterable<TableIR> tables, {
  Iterable<StructIR> roots = const [],
}) {
  final found = <String, StructIR>{};
  void visit(StructIR struct) {
    if (found.containsKey(struct.name)) return;
    found[struct.name] = struct;
    struct.nested.forEach(visit);
  }

  for (final table in tables) {
    for (final column in table.columns) {
      if (column.conversion case JsonConversion(:final struct?)) visit(struct);
    }
  }
  roots.forEach(visit);
  return found.values.toList()..sort((a, b) => a.name.compareTo(b.name));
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

  /// What the column is read as, when the spec gives it another type than
  /// its server type does.
  ConversionIR? conversion;

  /// The enum of the application the column is read as, when the spec names
  /// one in place of the generated.
  OwnEnumSpec? ownEnum;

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

  /// The field of the create payload with the new rows of the relationship:
  /// `newComments` for `comments`.
  String get newRowsName => 'new${pascal(key)}';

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

  /// The name of the enum: the one of the application, when the spec names
  /// it, or the generated one.
  ///
  /// A constant is one element, so the enum of an array is named in the
  /// singular: `OrderService` for `services`. It keeps the name of the column
  /// when the singular is the name of another class of the table.
  String get enumName {
    if (ownEnum case final ownEnum?) return ownEnum.type;
    final own = pascal(key);
    if (!isArray) return '${owner.model}$own';
    final one = pascal(singular(key));
    final isTaken =
        const {'Id', 'Document'}.contains(one) ||
        owner.enums.any((other) => other != this && pascal(other.key) == one);
    return '${owner.model}${isTaken ? own : one}';
  }

  /// The file under `models` that brings the enum, without `.dart`.
  String get enumFile => snake(ownEnum?.holder ?? enumName);

  /// The expression for the value on the server of the constant [constant].
  String enumValueOf(String constant) => switch (ownEnum) {
    final ownEnum? => '${ownEnum.holder}.valueOf($constant)',
    null => '$constant.value',
  };

  /// The constant of the enum of each value the server allows.
  Map<String, String> get constants {
    final own = ownEnum?.constants ?? const {};
    final named = enumConstants(
      schema.elements.where((value) => !own.containsKey(value)),
    );
    return {
      for (final value in schema.elements)
        value: own[value]?.value ?? named[value]!,
    };
  }

  /// The hook of the field of the column in a model or a payload, when its
  /// type needs one.
  String? get hook => switch (ownEnum) {
    final own? => 'OwnEnumHook(${own.type}.values, ${own.holder}.valueOf)',
    null => conversion?.hook,
  };

  /// Whether a value read from the column can hold a value of an enum: the
  /// column is one, or holds JSON of a struct that has one.
  bool get carriesEnums =>
      kind == Kind.enumeration ||
      switch (conversion) {
        JsonConversion(:final struct?) => struct.carriesEnums,
        _ => false,
      };

  /// Whether the column holds a list of values of an enum.
  bool get isEnumArray => kind == Kind.enumeration && isArray;

  /// The Dart type of one value in a filter, and in a write unless
  /// [payloadType] says otherwise. For a
  /// relationship this is the id of the related row; what a read gives
  /// depends on the view, see [ViewIR.readType].
  String get writeType =>
      conversion?.type ??
      switch (kind) {
        Kind.string => bucket?.idType ?? 'String',
        Kind.integer => 'int',
        Kind.float => 'double',
        Kind.boolean => 'bool',
        Kind.datetime => 'DateTime',
        Kind.enumeration => enumName,
        Kind.relation => related!.idType,
        Kind.geometry => geometryType,
      };

  /// The class of a value of a geometry column.
  String get geometryType => switch (schema.type) {
    'point' => 'GeoPoint',
    'linestring' => 'GeoLine',
    _ => 'GeoPolygon',
  };

  /// The mapper the model of the row needs for the value of the column,
  /// when `dart_mappable` does not know its type by itself.
  String? get mapper =>
      conversion?.mapper ??
      (kind == Kind.geometry ? '${geometryType}Mapper()' : null);

  /// The Dart type of one value in a write payload.
  ///
  /// An array is written whole, so one of an enum takes what a read gives:
  /// changing the list does not erase the values this package was not
  /// generated with.
  String get payloadType => isEnumArray ? readType : writeType;

  /// The Dart type of one value as a read gives it, for a column that is
  /// not a relationship. A value of an enum is read as an `EnumValue`: the
  /// server may hold a value this package was not generated with.
  String get readType =>
      kind == Kind.enumeration ? 'EnumValue<$enumName>' : writeType;

  /// The Dart expression for [defaultValue] in a model a read fills.
  String get readDefaultLiteral => kind == Kind.enumeration
      ? 'const KnownValue($defaultLiteral)'
      : defaultLiteral;

  /// The constant of the enum that holds [value].
  String enumConstantOf(String value) =>
      constants[value] ?? enumConstant(value);

  /// The Dart constant for [defaultValue].
  String get defaultLiteral => switch (defaultValue) {
    final String value when kind == Kind.enumeration =>
      '$enumName.${enumConstantOf(value)}',
    final String value => literal(value),
    0 when conversion is DurationConversion => 'Duration.zero',
    final int value when conversion is DurationConversion =>
      'const Duration(${(conversion! as DurationConversion).unit}: $value)',
    final num value when kind == Kind.float => '${value.toDouble()}',
    final List<Object?> value when kind == Kind.geometry =>
      'const ${_geometryLiteral(value)}',
    final Object value => '$value',
    null => throw StateError('`$key` has no default'),
  };

  /// [value], as the server sends a geometry, as a Dart expression of its
  /// class, without `const`.
  static String _geometryLiteral(List<Object?> value) {
    String point(Object? pair) => switch (pair) {
      [final num longitude, final num latitude] =>
        'GeoPoint(longitude: ${longitude.toDouble()}, '
            'latitude: ${latitude.toDouble()})',
      _ => throw StateError('not a point: $pair'),
    };
    String points(Object? list) =>
        '[${(list! as List<Object?>).map(point).join(', ')}]';
    return switch (value) {
      [num(), num()] => point(value),
      [List(first: List()), ...] =>
        'GeoPolygon([${value.map(points).join(', ')}])',
      _ => 'GeoLine(${points(value)})',
    };
  }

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
      if (conversion case final conversion?) conversion.label,
    ];
    return '`$key` — ${parts.join(', ')}.';
  }

  /// The description from the console, followed by [summary].
  String doc([String? summaryOverride]) => [
    if (schema.description.isNotEmpty) ...[schema.description, ''],
    summaryOverride ?? summary,
  ].join('\n');

  /// The operators of the column for its operators class, or null when it
  /// takes none: a relationship, a converted column, and an enum or a text
  /// with a format or a file id, whose result the server would not check.
  String? get operatorsRef {
    if (!takesOperators) return null;
    final row = owner.rowType;
    final key = literal(this.key);
    if (isArray) {
      return kind == Kind.datetime
          ? 'ArrayOperators<$row, DateTime>($key)'
          : 'ListOperators<$row, $writeType>($key'
                '${ownEnum == null ? '' : ', ${ownEnum!.holder}.valueOf'})';
    }
    final bounds = [
      if (_bound(schema.min) case final min?) 'min: Option.of($min)',
      if (_bound(schema.max) case final max?) 'max: Option.of($max)',
    ].map((bound) => ', $bound').join();

    return switch (kind) {
      Kind.integer => 'NumOperators<$row, int>($key$bounds)',
      Kind.float => 'NumOperators<$row, double>($key$bounds)',
      Kind.boolean => 'BoolOperators<$row>($key)',
      Kind.datetime => 'DateTimeOperators<$row>($key)',
      Kind.string => 'StringOperators<$row>($key)',
      Kind.enumeration || Kind.relation || Kind.geometry => null,
    };
  }

  /// The `ColumnRule` of the column as a Dart constant, or null when its
  /// values are not checked before a request.
  ///
  /// The server keeps the text of an encrypted column longer than it was
  /// written and measures that, so its size says nothing exact about the
  /// text. The limits of `text` and the larger types are in bytes and far
  /// off: they are left to the server.
  String? get rule {
    if (schema.raw['encrypt'] == true) return null;
    switch (kind) {
      case Kind.string:
        if (schema.format case 'email' || 'url' || 'ip') {
          return 'FormatRule(ColumnFormat.${schema.format})';
        }
        final size = schema.size;
        return size == null || size <= 0 ? null : 'LengthRule($size)';
      case Kind.integer || Kind.float:
        final bounds = [
          if (_ruleBound(schema.min) case final min?) 'min: Some($min)',
          if (_ruleBound(schema.max) case final max?) 'max: Some($max)',
        ];
        return bounds.isEmpty ? null : 'RangeRule(${bounds.join(', ')})';
      case Kind.boolean ||
          Kind.datetime ||
          Kind.enumeration ||
          Kind.relation ||
          Kind.geometry:
        return null;
    }
  }

  /// [value] as a bound of [rule]. Null for the limit of the type itself and
  /// for a whole number the web cannot hold exactly: it does not compile
  /// there.
  String? _ruleBound(num? value) {
    if (value == null || value >= 9e18 || value <= -9e18) return null;
    if (kind == Kind.float) return '${value.toDouble()}';
    final whole = value.toInt();
    return whole.toDouble().toInt() == whole ? '$whole' : null;
  }

  /// Whether the column has operators: see [operatorsRef].
  bool get takesOperators {
    if (kind == Kind.relation || conversion != null) return false;
    // An array of a format other than an enum takes text the server does not
    // check either: `append(['not a url'])` would be written.
    if (isArray) return kind != Kind.string || schema.format == null;
    return switch (kind) {
      Kind.integer || Kind.float || Kind.boolean || Kind.datetime => true,
      Kind.string => schema.format == null && bucket == null,
      Kind.enumeration || Kind.relation || Kind.geometry => false,
    };
  }

  static String? _bound(num? value) {
    if (value == null || value >= 9e18 || value <= -9e18) return null;
    return value == value.roundToDouble() ? '${value.round()}' : '$value';
  }
}

/// How one view loads one relationship.
class RelationLoadIR {
  /// Creates a [RelationLoadIR].
  const RelationLoadIR(this.mode, {this.view, this.spec});

  /// How much of the related row is loaded.
  final RelationLoadMode mode;

  /// The shape the related row is read in, for [RelationLoadMode.columns]:
  /// its chosen columns, and what it loads through relationships of its
  /// own.
  final ViewIR? view;

  /// The declaration in the spec, or null for a relationship the spec does
  /// not list.
  final RelationLoad? spec;

  /// The columns of the related row to load that are not relationships,
  /// for [RelationLoadMode.columns].
  List<ColumnIR> get columns => [
    ...?view?.readColumns.where((column) => column.kind != Kind.relation),
  ];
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
    this.path,
    this.parent,
    this.dates = const [],
  });

  /// The table whose rows are read.
  final TableIR table;

  /// The name of the model class, such as `PostDocument`.
  final String name;

  /// The keys of the columns the shape holds, or null for every column.
  final Set<String>? chosen;

  /// How each relationship of the table is loaded, by column key.
  final Map<String, RelationLoadIR> loads;

  /// For the part of a related row a relationship loads, the relationship,
  /// such as `posts.author.company`; null for a row read itself.
  final String? path;

  /// For the part of a related row a relationship loads, the name of the
  /// model it is loaded into.
  final String? parent;

  /// For the part of a related row a relationship loads, which of
  /// [systemDates] the spec asks for. A row read itself has both.
  final List<String> dates;

  /// Whether this is the part of a related row a relationship loads.
  bool get isProjection => path != null;

  /// The file name stem of the model.
  String get file => snake(name);

  /// Whether the shape holds only some of the columns.
  bool get hasChosenColumns => chosen != null;

  /// Whether the shape works with [column].
  bool isChosen(ColumnIR column) => chosen?.contains(column.key) ?? true;

  /// How [relation] is loaded.
  RelationLoadIR loadOf(ColumnIR relation) => loads[relation.key]!;

  /// The columns the model has a field for: in the order of the table, or
  /// for the part of a related row, in the order the spec lists them.
  Iterable<ColumnIR> get readColumns =>
      [
        if (isProjection)
          for (final key in chosen!)
            table.columns.firstWhere((c) => c.key == key)
        else
          ...table.columns.where(isChosen),
      ].where(
        (column) =>
            column.kind != Kind.relation ||
            loadOf(column).mode != RelationLoadMode.none,
      );

  /// The columns `changesTo` of the model compares: the ones an update can
  /// write that the model holds whole. A relationship read with a filter or
  /// a limit is not one of them: writing the rows it gave would drop the
  /// others.
  ///
  /// Empty when the model has no such method: the client does not update
  /// rows, or a column takes its name.
  Iterable<ColumnIR> get changeColumns =>
      isProjection ||
          !table.hasUpdatePayload ||
          readColumns.any((column) => column.name == 'changesTo')
      ? const []
      : readColumns.where(
          (column) =>
              table.writeColumns.contains(column) &&
              (column.kind != Kind.relation ||
                  !(loadOf(column).spec?.hasOptions ?? false)),
        );

  /// The name of the parameter of `changesTo`: `edited`, unless a column is
  /// named so.
  String get editedName {
    final names = {for (final column in readColumns) column.name};
    return ['edited', 'editedRow'].firstWhere(
      (name) => !names.contains(name),
      orElse: () => 'otherEditedRow',
    );
  }

  /// Whether the model of the shape can hold a value of an enum: in a
  /// column of its own or in what a relationship loads.
  bool get carriesEnums => _reaches({});

  /// Whether an enum can be reached from this shape. [seen] holds the
  /// shapes already looked at, so tables that load each other whole, or a
  /// table that loads itself, come to an end; each shape is looked at once.
  bool _reaches(Set<ViewIR> seen) =>
      seen.add(this) && readColumns.any((column) => _carries(column, seen));

  /// Whether the field of [column] can hold a value of an enum. A
  /// relationship can, through the columns it loads.
  bool carries(ColumnIR column) => _carries(column, {});

  bool _carries(ColumnIR column, Set<ViewIR> seen) =>
      column.kind != Kind.relation
      ? column.carriesEnums
      : switch (loadOf(column)) {
          RelationLoadIR(mode: RelationLoadMode.columns, :final view?) =>
            view._reaches(seen),
          RelationLoadIR(mode: RelationLoadMode.all) =>
            column.related!.view._reaches(seen),
          _ => false,
        };

  /// The name of the class holding the chosen columns of the row
  /// [relation] points at, such as `PostUserDocument`.
  String projection(ColumnIR relation) => loadOf(relation).view!.name;

  /// The shapes of the related rows this one loads with chosen columns, and
  /// the ones those load, deepest last.
  Iterable<ViewIR> get projections sync* {
    for (final relation in table.relations) {
      if (loadOf(relation).view case final view?) {
        yield view;
        yield* view.projections;
      }
    }
  }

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
  List<String> get select => _select('');

  /// The `select` entries of this shape read under [prefix]: the path of
  /// the relationship it is loaded through, such as `author.`.
  List<String> _select(String prefix) => [
    if (hasChosenColumns)
      // The system fields come with any selection, so a shape whose chosen
      // columns are all relationships still asks for something of its own.
      ...switch ([
        for (final column in readColumns)
          if (column.kind != Kind.relation) '$prefix${column.key}',
        for (final date in dates) '$prefix$date',
      ]) {
        [] => ['$prefix\$id'],
        final keys => keys,
      }
    else
      '$prefix*',
    ..._relationSelect(prefix, isWhole: !hasChosenColumns),
  ];

  /// The `select` entries of what the relationships of this shape load,
  /// under [prefix]; [isWhole] when the row itself is read with `*`.
  List<String> _relationSelect(String prefix, {required bool isWhole}) => [
    for (final relation in table.relations)
      ...switch (loadOf(relation)) {
        RelationLoadIR(mode: RelationLoadMode.none) => const <String>[],
        // One related row: with `*` the server sends its id without being
        // asked. With chosen columns it has to be asked for.
        RelationLoadIR(mode: RelationLoadMode.id) =>
          relation.isArray || !isWhole
              ? ['$prefix${relation.key}.\$id']
              : const <String>[],
        // The row model of the related table, with what it loads itself.
        RelationLoadIR(mode: RelationLoadMode.all) => [
          '$prefix${relation.key}.*',
          ...relation.related!.view._relationSelect(
            '$prefix${relation.key}.',
            isWhole: true,
          ),
        ],
        RelationLoadIR(:final view) => view!._select(
          '$prefix${relation.key}.',
        ),
      },
  ];

  /// What makes two shapes the same: used to let queries share a model.
  String get signature => [
    [
      ...chosen ?? const {'*'},
      ...dates,
    ].join(','),
    for (final MapEntry(:key, :value) in loads.entries)
      '$key=${value.mode.name}(${value.view?.signature ?? ''})',
  ].join(';');
}

/// A table resolved to Dart names.
class TableIR {
  /// Creates a [TableIR].
  TableIR({required this.spec, required this.schema})
    : model =
          spec.model ??
          // A table of one row is named as that row: `app_settings`.
          (spec.row != null ? pascal(spec.id) : pascal(singular(spec.id))),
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

  /// Every table of the package, by id: what a join of a query can reach.
  late final Map<String, TableIR> peers;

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

  /// `getOrdersByValues`.
  String get byValuesMethod => 'get${plural}ByValues';

  /// Whether the client has [byValuesMethod]: not when a method the spec
  /// names has taken the name.
  bool get hasByValues => ![
    for (final query in spec.queries) query.name,
    for (final aggregate in spec.aggregates) aggregate.name,
    for (final stream in spec.streams) stream.name,
    for (final query in spec.liveQueries) query.name,
  ].contains(byValuesMethod);

  /// `OrderCreatePayload`.
  String get createPayload => '${model}CreatePayload';

  /// `OrderUpdatePayload`.
  String get updatePayload => '${model}UpdatePayload';

  /// `OrderOperators`.
  String get operatorsClass => '${model}Operators';

  /// `OrderDraft`: a row of the operations on many rows.
  String get draft => '${model}Draft';

  /// Whether the rows of the table are created together with a row of
  /// another: a table of the package names a relationship to it in
  /// `createWith`.
  late final bool isCreatedWith;

  /// Whether the package has the create payload of the table.
  bool get hasCreatePayload =>
      const ['create', 'upsert'].any(spec.operations.contains) || hasDraft;

  /// Whether the package has the draft of a row of the table.
  bool get hasDraft => writesDrafts || isCreatedWith;

  /// The relationships of the create payload that take new rows.
  Iterable<ColumnIR> get newRowColumns => writeColumns.where(
    (column) => spec.createWith.any((name) => name.value == column.key),
  );

  /// Whether the client creates or replaces many rows in one request, and
  /// so takes them as drafts.
  bool get writesDrafts =>
      spec.operations.contains('createRows') ||
      spec.operations.contains('upsertRows');

  /// Whether the package has the update payload of the table: the client
  /// changes one row or many.
  bool get hasUpdatePayload =>
      spec.hasClient &&
      (spec.operations.contains('update') ||
          spec.operations.contains('updateRows'));

  /// Whether `update` and `upsert` take operators that change columns on
  /// the server.
  bool get hasOperators => spec.operations.contains('operators');

  /// Whether the spec has the values of writes checked before they are sent.
  late final bool checksValues;

  /// The columns the client writes whose values can be checked.
  Iterable<ColumnIR> get ruledColumns =>
      writeColumns.where((column) => column.rule != null);

  /// Whether the create payload, when there is one, is checked: it has a
  /// value to check, of its own or in a new row created with it.
  bool get checksCreate => checksValues && _hasRules({});

  /// Whether the update payload, when there is one, is checked.
  bool get checksUpdate => checksValues && ruledColumns.isNotEmpty;

  bool _hasRules(Set<TableIR> seen) =>
      seen.add(this) &&
      (ruledColumns.isNotEmpty ||
          newRowColumns.any((column) => column.related!._hasRules(seen)));

  /// The operations of the client that create rows from the create payload
  /// and so need every required column: `create`, `createRows` and
  /// `upsertRows`.
  List<String> get creates => [
    for (final key in const ['create', 'createRows', 'upsertRows'])
      if (spec.operations.contains(key)) key,
  ];

  /// The columns written by the client that take an operator.
  Iterable<ColumnIR> get operatorColumns =>
      writeColumns.where((column) => column.takesOperators);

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

  /// Whether the client offers a live list of any rows.
  bool get isLive => spec.operations.contains('live');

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
  final createdWith = {
    for (final table in tables.values)
      for (final column in table.schema.columns)
        if (table.spec.createWith.any((name) => name.value == column.key))
          column.relatedTable: table.id,
  };
  // What to leave out of the spec for it not to create rows of [table].
  String creators(TableIR table) => [
    if (table.creates.isNotEmpty)
      '${_listed(table.creates)} out of `operations`',
    if (createdWith[table.id] case final parent?)
      'the relationship out of `createWith` of `$parent`',
  ].join(' and ');
  for (final table in tables.values) {
    table
      ..peers = tables
      ..checksValues = spec.checksValues
      ..isCreatedWith = createdWith.containsKey(table.id);
    final chosen = table.spec.columns?.map((column) => column.value).toSet();
    problems.guard(
      () => table.columns = [
        for (final column in table.schema.columns)
          // A column of a type the generator does not know stops the table
          // only when the table uses it.
          if (isSupported(column) || (chosen?.contains(column.key) ?? true))
            _column(column, table, tables)
          else if (column.isRequired &&
              column.defaultValue == null &&
              !column.isArray &&
              (table.creates.isNotEmpty || table.isCreatedWith))
            throw GenerationException(
              'Table `${table.id}`: a row cannot be created without the '
              'required column `${column.key}`, and its type `${column.type}` '
              'is not supported. Leave ${creators(table)}.',
              span: table.spec.span,
            ),
      ],
    );
  }
  problems.throwIfAny();
  for (final table in tables.values) {
    for (final MapEntry(:key, value: bucketId) in table.spec.files.entries) {
      if (_isAhead(table, key)) continue;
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
  final structs = resolveStructs(spec.structs);
  for (final table in tables.values) {
    for (final MapEntry(:key, value: json) in table.spec.json.entries) {
      if (_isAhead(table, key)) continue;
      problems.guard(() {
        final at = At('Table `${table.id}`, `json`', json.span);
        final column = _converted(table, key, at);
        if (column.kind != Kind.string) {
          throw GenerationException(
            '$at: `$key` cannot hold JSON: it is not a plain text column.',
            span: at.span,
          );
        }
        column.conversion = JsonConversion(
          element: json.struct ?? structScalars[json.type]!,
          isList: json.isList,
          struct: structs[json.struct],
        );
      });
    }
    for (final MapEntry(:key, value: read) in table.spec.conversions.entries) {
      if (_isAhead(table, key)) continue;
      problems.guard(() {
        final at = At('Table `${table.id}`, `convert`', read.span);
        if (table.spec.json.containsKey(key)) {
          throw GenerationException(
            '$at: `$key` is listed under `json` too. A column is read one '
            'way.',
            span: at.span,
          );
        }
        final column = _converted(
          table,
          key,
          at,
          // A length of time can be spelled as a constant, an address cannot.
          allowsDefault: read.type == 'duration',
        );
        final (needed, what) = read.type == 'uri'
            ? (Kind.string, 'a plain text column')
            : (Kind.integer, 'a whole-number column');
        if (column.kind != needed) {
          throw GenerationException(
            '$at: `$key` cannot be read as `${read.type}`: it is not $what.',
            span: at.span,
          );
        }
        column.conversion = read.type == 'uri'
            ? const UriConversion()
            : DurationConversion(read.unit!);
      });
    }
    for (final MapEntry(:key, value: own) in table.spec.enums.entries) {
      if (_isAhead(table, key)) continue;
      problems.guard(() => _giveEnum(table, key, own));
    }
  }
  problems.throwIfAny();
  _checkOwnEnums(tables.values);
  for (final table in tables.values) {
    problems.guard(() {
      table.view = _view(
        table,
        name: table.document,
        at: At('Table `${table.id}`', table.spec.span),
        columns: table.spec.columns,
        relations: table.spec.relations,
      );
      if (table.creates.isNotEmpty || table.isCreatedWith) {
        final left = table.columns
            .where((c) => c.isRequiredOnCreate && !table.view.isChosen(c))
            .map((c) => c.key);
        if (left.isNotEmpty) {
          throw GenerationException(
            'Table `${table.id}`: a row cannot be created without the required '
            'columns ${left.join(', ')}. Add them to `columns`, or leave '
            '${creators(table)}.',
            span: table.spec.span,
          );
        }
      }
      final bulk = [
        for (final key in TableSpec.bulkOperations)
          if (table.spec.operations.contains(key)) key,
      ];
      final relationship = table.schema.columns
          .where((column) => column.type == 'relationship')
          .map((column) => column.key)
          .firstOrNull;
      if (bulk.isNotEmpty && relationship != null) {
        throw GenerationException(
          'Table `${table.id}`: ${_listed(bulk)} cannot be offered, because '
          'the table has the relationship column `$relationship`: the server '
          'refuses operations on many rows there. Leave them out of '
          '`operations`.',
          span: table.spec.span,
        );
      }
      if (table.hasOperators) {
        final operations = table.spec.operations;
        if (!operations.contains('update') &&
            !operations.contains('upsert') &&
            !operations.contains('updateRows')) {
          throw GenerationException(
            'Table `${table.id}`: `operators` adds changes made on the server '
            'to `update`, `upsert` and `updateRows`. Add one of them to '
            '`operations`, or leave `operators` out.',
            span: table.spec.span,
          );
        }
        if (table.operatorColumns.isEmpty) {
          throw GenerationException(
            'Table `${table.id}`: no column of the client takes an operator. '
            'Numbers, booleans, dates, text without a format and arrays do; '
            'leave `operators` out of `operations`.',
            span: table.spec.span,
          );
        }
      }
    });
  }
  problems.throwIfAny();
  for (final table in tables.values) {
    for (final name in table.spec.createWith) {
      problems.guard(() => _checkCreateWith(table, name));
    }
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
    if (!table.watches && !spec.eventTables.contains(table.id)) continue;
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
    problems.guard(
      () => _checkDepth(table.view, At('Table `${table.id}`', table.spec.span)),
    );
    for (final query in table.spec.queries) {
      if (query.model == null) continue;
      problems.guard(
        () => _checkDepth(
          table.viewOf(query),
          At('Query `${table.id}.${query.name}`', query.span),
        ),
      );
    }
  }
  problems.throwIfAny();
  final owners = <String, String>{};
  void claim(String name, String what, SourceSpan? span) {
    final known = owners[name];
    if (known != null && known != what) {
      throw GenerationException(
        'The model `$name` of $what has the name of the model of $known. '
        'Rename the `model` of the table or of a query.',
        span: span,
      );
    }
    owners[name] = what;
  }

  for (final table in tables.values) {
    claim(table.document, 'table `${table.id}`', table.spec.span);
    for (final view in table.views) {
      if (view != table.view) {
        claim(
          view.name,
          view == table.eventView
              ? 'the events of table `${table.id}`'
              : 'queries of table `${table.id}`',
          table.spec.span,
        );
      }
    }
  }
  for (final table in tables.values) {
    for (final view in table.views) {
      for (final projection in view.projections) {
        claim(
          projection.name,
          'what `${projection.path}` loads',
          table.spec.span,
        );
      }
    }
  }
  final wholes = {
    for (final table in tables.values)
      for (final view in table.views)
        for (final shape in [view, ...view.projections])
          for (final relation in shape.table.relations)
            if (shape.loadOf(relation).mode == RelationLoadMode.all)
              relation.related!,
  };
  for (final table in tables.values) {
    table.hasDocument = table.spec.hasClient || wholes.contains(table);
  }
  return tables.values.toList();
}

/// Fails when the create payload of [table] cannot take new rows of the
/// relationship [name] of `createWith`.
void _checkCreateWith(TableIR table, SpecText name) {
  final at = At('Table `${table.id}`, `createWith`', name.span);
  final column = table.relations
      .where((column) => column.key == name.value)
      .firstOrNull;
  if (column == null) {
    final keys = [for (final column in table.relations) column.key];
    throw GenerationException(
      '$at: `$name` is not a relationship of the table. '
      '${keys.isEmpty ? 'It has none.' : 'Relationships: ${keys.join(', ')}.'}',
      span: at.span,
      hint: didYouMean(name.value, keys),
    );
  }
  if (!table.view.isChosen(column)) {
    throw GenerationException(
      '$at: `$name` is left out of `columns`, so a new row cannot set it. Add '
      'it there.',
      span: at.span,
    );
  }
  if (!table.hasCreatePayload) {
    throw GenerationException(
      '$at: the client creates no rows. Add `create` or `upsert` to '
      '`operations`.',
      span: at.span,
    );
  }
  final field = column.newRowsName;
  if (table.writeColumns.any((column) => column.name == field)) {
    throw GenerationException(
      '$at: the new rows of `$name` would be the field `$field` of '
      '`${table.createPayload}`, which a column of the table already is.',
      span: at.span,
    );
  }
}

/// The structs of the spec with their fields resolved, by name. The spec
/// reader has checked that every struct a field names exists and that none
/// holds itself.
Map<String, StructIR> resolveStructs(List<StructSpec> specs) {
  final structs = {for (final spec in specs) spec.name: StructIR(spec)};
  for (final struct in structs.values) {
    struct.fields = [
      for (final field in struct.spec.fields)
        StructFieldIR(
          owner: struct,
          spec: field,
          struct: structs[field.struct],
        ),
    ];
  }
  return structs;
}

/// Whether the column [key] of [table] is in the `schema` of the spec but not
/// on the server yet: what the schema says of it waits until it is.
bool _isAhead(TableIR table, String key) =>
    table.spec.inherited.contains(key) &&
    table.columns.every((column) => column.key != key);

/// The column [key] of [table] that the spec, at [at], reads as another
/// type than its server type gives, checked for what no such column can be.
ColumnIR _converted(
  TableIR table,
  String key,
  At at, {
  bool allowsDefault = false,
}) {
  final column = table.columns.where((c) => c.key == key).firstOrNull;
  if (column == null) {
    throw GenerationException(
      '$at: the table has no column `$key`.',
      span: at.span,
      hint: didYouMean(key, table.columns.map((c) => c.key)),
    );
  }
  if (column.isArray) {
    throw GenerationException(
      '$at: `$key` is an array or a relationship to many rows, and only a '
      'column that holds one value can be read as another type.',
      span: at.span,
    );
  }
  if (column.bucket != null) {
    throw GenerationException(
      '$at: `$key` is listed under `files` too. A column is read one way.',
      span: at.span,
    );
  }
  if (column.schema.defaultValue != null && !allowsDefault) {
    throw GenerationException(
      '$at: `$key` has a default on the server, and a value of this type '
      'cannot be written as the constant a default needs. Remove the '
      'default of the column, or read the column as it is.',
      span: at.span,
    );
  }
  return column;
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
          final RelationLoad load => _load(
            relation,
            load,
            parent: name,
            path: '${table.id}.${relation.key}',
          ),
          null when chosen != null && !chosen.contains(relation.key) =>
            const RelationLoadIR(RelationLoadMode.none),
          null => RelationLoadIR(
            relation.isArray ? RelationLoadMode.none : RelationLoadMode.id,
          ),
        },
    },
  );
}

/// How [relation] is loaded as [load] declares, in a shape named [parent].
/// [path] names the relationship in messages.
RelationLoadIR _load(
  ColumnIR relation,
  RelationLoad load, {
  required String parent,
  required String path,
}) => switch (load.mode) {
  RelationLoadMode.columns => RelationLoadIR(
    load.mode,
    view: _projection(relation, load, parent: parent, path: path),
    spec: load,
  ),
  _ => RelationLoadIR(load.mode, spec: load),
};

/// The shape of the rows [relation] relates, as [load] chooses it: a class
/// of its own, named after [parent] and the relationship.
ViewIR _projection(
  ColumnIR relation,
  RelationLoad load, {
  required String parent,
  required String path,
}) {
  final at = 'Relationship `$path`';
  final related = relation.related!;
  // `$id` comes with any selection. Listed alone, it says that nothing else
  // is wanted.
  final columns = [
    for (final key in load.columns)
      if (!_systemKeys.contains(key.value)) _loadedColumn(relation, key, at),
  ];
  final dates = [
    for (final date in systemDates)
      if (load.columns.any((key) => key.value == date)) date,
  ];
  for (final date in dates) {
    final name = date.substring(1);
    final taken = columns.where((column) => column.name == name).firstOrNull;
    if (taken == null) continue;
    throw GenerationException(
      '$at: `${taken.key}` and `$date` would both be the field `$name` of the '
      'model. Keep one of them.',
      span: load.columns.firstWhere((key) => key.value == date).span,
    );
  }
  for (final key in load.relations.keys) {
    final child = related.relations.where((r) => r.key == key).firstOrNull;
    if (child == null) {
      throw GenerationException(
        '$at: table `${related.id}` has no relationship `$key`.',
        span: load.relations[key]!.span ?? load.span,
        hint: didYouMean(key, related.relations.map((r) => r.key)),
      );
    }
  }
  final name =
      '${parent.substring(0, parent.length - 'Document'.length)}'
      '${pascal(relation.key)}Document';
  return ViewIR(
    table: related,
    name: name,
    path: path,
    parent: parent,
    dates: dates,
    chosen: {
      for (final column in columns) column.key,
      ...load.relations.keys,
    },
    loads: {
      for (final child in related.relations)
        child.key: switch (load.relations[child.key]) {
          null => const RelationLoadIR(RelationLoadMode.none),
          final nested => _load(
            child,
            nested,
            parent: name,
            path: '$path.${child.key}',
          ),
        },
    },
  );
}

/// The dates the server keeps for every row, which a relationship loads when
/// the spec lists them among the columns.
const systemDates = [r'$createdAt', r'$updatedAt'];

const Set<String> _systemKeys = {r'$id', ...systemDates};

ColumnIR _loadedColumn(ColumnIR relation, SpecText key, String at) {
  final column = relation.related!.columns
      .where((column) => column.key == key.value)
      .firstOrNull;
  if (column == null) {
    throw GenerationException(
      '$at: table `${relation.related!.id}` has no column `$key`.',
      span: key.span,
      hint: didYouMean(key.value, [
        for (final column in relation.related!.columns) column.key,
        ..._systemKeys,
      ]),
    );
  }
  if (column.kind == Kind.relation) {
    throw GenerationException(
      '$at: `$key` is itself a relationship. Write the relationship as a '
      'map and put `$key` under its `relations`: '
      '`{columns: [...], relations: {$key: id}}`.',
      span: key.span,
    );
  }
  return column;
}

/// Checks that the server sends everything [view] loads: the related rows
/// of two levels, and nothing further. [at] names the shape in messages.
void _checkDepth(ViewIR view, At at) =>
    _fits(view, at, depth: 1, path: view.table.id);

void _fits(
  ViewIR view,
  At at, {
  required int depth,
  required String path,
  ColumnIR? via,
  String? whole,
}) {
  for (final relation in view.table.relations) {
    final load = view.loadOf(relation);
    if (load.mode == RelationLoadMode.none) continue;
    final here = '$path.${relation.key}';
    if (via != null &&
        via.schema.isTwoWay &&
        via.schema.twoWayKey == relation.key &&
        relation.related == via.owner) {
      throw GenerationException(
        '$at: `$here` leads back to the row it is read from, which the server '
        'does not send.${whole == null ? '' : _wholeNote(whole, relation)}',
        span: load.spec?.span ?? at.span,
      );
    }
    if (depth > 2) {
      throw GenerationException(
        '$at: `$here` would be the third level of related rows, and the '
        'server loads two: it leaves the third out of the row without a '
        'word.${whole == null ? '' : _wholeNote(whole, relation)}',
        span: load.spec?.span ?? at.span,
      );
    }
    switch (load) {
      case RelationLoadIR(mode: RelationLoadMode.columns, :final view?):
        _fits(view, at, depth: depth + 1, path: here, via: relation);
      case RelationLoadIR(mode: RelationLoadMode.all):
        _fits(
          relation.related!.view,
          at,
          depth: depth + 1,
          path: here,
          via: relation,
          whole: here,
        );
      case _:
        break;
    }
  }
}

String _wholeNote(String whole, ColumnIR relation) =>
    ' `$whole` is read with `all`, as the row model of its table, which has '
    'a field for `${relation.key}`. List the columns of `$whole` instead.';

const _supportedTypes = {
  'varchar',
  'text',
  'mediumtext',
  'longtext',
  'string',
  'integer',
  'bigint',
  'double',
  'boolean',
  'datetime',
  'relationship',
  'point',
  'linestring',
  'polygon',
};

/// Whether the generator has a Dart type for [column].
bool isSupported(ColumnSchema column) => _supportedTypes.contains(column.type);

ColumnIR _column(
  ColumnSchema column,
  TableIR owner,
  Map<String, TableIR> tables,
) {
  final where = 'Column `${owner.id}.${column.key}`';
  if (camel(column.key) == 'unknownValues') {
    throw GenerationException(
      '$where: a model of a row reports the values of enums this build does '
      'not know as `unknownValues`, so no column can be named so. Rename the '
      'column on the server.',
      span: owner.spec.span,
    );
  }
  final kind = switch (column.type) {
    'varchar' || 'text' || 'mediumtext' || 'longtext' => Kind.string,
    'string' when column.format == 'enum' => Kind.enumeration,
    'string' => Kind.string,
    'integer' || 'bigint' => Kind.integer,
    'double' => Kind.float,
    'boolean' => Kind.boolean,
    'datetime' => Kind.datetime,
    'relationship' => Kind.relation,
    'point' || 'linestring' || 'polygon' => Kind.geometry,
    final type => throw GenerationException(
      '$where: type `$type` is not supported.',
      span: owner.spec.span,
    ),
  };
  if (kind != Kind.relation) {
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

/// [keys] in backticks, joined with commas and `and`.
String _listed(List<String> keys) => switch (keys) {
  [final one] => '`$one`',
  [...final most, final last] =>
    '${most.map((key) => '`$key`').join(', ')} and `$last`',
  [] => '',
};

/// Has the column [key] of [table] read as the enum [own] of the
/// application.
void _giveEnum(TableIR table, String key, OwnEnumSpec own) {
  final at = At('Table `${table.id}`, `enums`', own.span);
  final column = table.columns.where((c) => c.key == key).firstOrNull;
  if (column == null) {
    throw GenerationException(
      '$at: the table has no column `$key`.',
      span: at.span,
      hint: didYouMean(key, [for (final column in table.enums) column.key]),
    );
  }
  if (column.kind != Kind.enumeration) {
    throw GenerationException(
      '$at: `$key` is not an enum column.',
      span: at.span,
    );
  }
  for (final MapEntry(key: value, value: constant) in own.constants.entries) {
    if (column.schema.elements.contains(value)) continue;
    throw GenerationException(
      '$at: `constants` of `$key` names the value `$value`, which the column '
      'does not have. Its values are ${column.schema.elements.join(', ')}.',
      span: constant.span ?? at.span,
      hint: didYouMean(value, column.schema.elements),
    );
  }
  column.ownEnum = own;
  final values = <String, String>{};
  for (final MapEntry(key: value, value: constant)
      in column.constants.entries) {
    final other = values[constant];
    values[constant] = value;
    if (other == null) continue;
    throw GenerationException(
      '$at: the values `$other` and `$value` of `$key` would both be '
      '`${own.type}.$constant`. Name the constant of each under `constants`.',
      span: at.span,
    );
  }
}

/// Checks that an enum of the application means the same in every column of
/// [tables] that is read as it: the values of its constants are written once
/// for the package.
void _checkOwnEnums(Iterable<TableIR> tables) {
  final first = <String, ColumnIR>{};
  for (final table in tables) {
    for (final column in table.enums) {
      final own = column.ownEnum;
      if (own == null) continue;
      final other = first.putIfAbsent(own.type, () => column);
      final at = At('Table `${table.id}`, `enums`', own.span);
      final what = '`${other.owner.id}.${other.key}`';
      if (other.ownEnum!.import != own.import) {
        throw GenerationException(
          '$at: `${own.type}` of `${column.key}` is imported from another '
          'library than the one of $what. A package takes one enum of a name.',
          span: at.span,
        );
      }
      final here = column.constants;
      final there = other.constants;
      if (here.length == there.length &&
          here.entries.every((entry) => there[entry.key] == entry.value)) {
        continue;
      }
      throw GenerationException(
        '$at: `${own.type}` cannot be the enum of both `${column.key}` and '
        '$what: their values or `constants` differ, and a constant has one '
        'value on the server. Leave one of the columns with a generated enum.',
        span: at.span,
      );
    }
  }
}
