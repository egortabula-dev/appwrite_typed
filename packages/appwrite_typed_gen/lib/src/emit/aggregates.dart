import 'package:appwrite_typed_gen/src/emit/exceptions.dart';
import 'package:appwrite_typed_gen/src/emit/models.dart';
import 'package:appwrite_typed_gen/src/emit/queries.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// The aggregate functions a spec can use, with the result they give.
enum _Function {
  count,
  countDistinct,
  sum,
  avg,
  min,
  max,
  stddev,
  stddevPop,
  stddevSamp,
  variance,
  varPop,
  varSamp,
  bitAnd,
  bitOr,
  bitXor;

  /// Whether the function gives a number of rows, which is never missing.
  bool get counts => this == count || this == countDistinct;

  /// Whether the function gives a spread of the values, a double.
  bool get spreads => const {
    stddev, stddevPop, stddevSamp, variance, varPop, varSamp, //
  }.contains(this);

  /// Whether the function works on the bits of integers.
  bool get isBitwise => this == bitAnd || this == bitOr || this == bitXor;

  /// Whether the function only works on numbers.
  bool get needsNumber => this == sum || this == avg || spreads;
}

/// A column an aggregate uses: of the table itself, or of a joined one.
class _Column {
  const _Column(this.column, {this.join});

  final ColumnIR column;

  /// The join the column comes through, or null for one of the table.
  final JoinIR? join;

  /// The key the server knows it by: `age`, or `author.age`.
  String get key => join == null ? column.key : '${join!.alias}.${column.key}';

  /// The name of the field of the result: `age`, or `authorAge`.
  String get name =>
      join == null ? column.name : '${join!.alias}${pascal(column.name)}';

  /// The table the column is of.
  String get tableId => column.owner.id;

  /// Whether every row has a value: a column of a row a left join may not
  /// find has none.
  bool get isPresent =>
      column.isPresent && join?.spec.kind != JoinSpecKind.left;
}

/// One value an aggregate query computes: `averageAge: avg(age)`.
class _Value {
  const _Value({
    required this.alias,
    required this.function,
    required this.column,
    required this.type,
    this.enumColumn,
    this.tableId = '',
  });

  final String alias;
  final _Function function;

  /// The table the column is of.
  final String tableId;

  /// The column key the function is applied to, or `*`.
  final String column;

  /// The Dart type of the value when it is present.
  final String type;

  /// The column of an enum [type] is a value of, when it is one.
  final ColumnIR? enumColumn;

  /// Whether the value is missing when no row matched.
  bool get isOptional => !function.counts;

  String get fieldType => isOptional ? 'Option<$type>' : type;

  String get query =>
      'Query.${function.name}(${literal(column)}, ${literal(alias)})';

  String get doc => switch (function) {
    _Function.count when column == '*' => 'How many rows matched.',
    _Function.count => 'How many rows have a value in `$column`.',
    _Function.countDistinct => 'How many different values `$column` has.',
    _Function.sum => 'The sum of `$column`.',
    _Function.avg => 'The average of `$column`.',
    _Function.min => 'The smallest `$column`.',
    _Function.max => 'The largest `$column`.',
    _Function.stddev => 'The standard deviation of `$column`.',
    _Function.stddevPop =>
      'The standard deviation of `$column` over all the rows.',
    _Function.stddevSamp =>
      'The standard deviation of `$column`, the rows taken as a sample.',
    _Function.variance => 'The variance of `$column`.',
    _Function.varPop => 'The variance of `$column` over all the rows.',
    _Function.varSamp =>
      'The variance of `$column`, the rows taken as a sample.',
    _Function.bitAnd => 'The bitwise AND of `$column`.',
    _Function.bitOr => 'The bitwise OR of `$column`.',
    _Function.bitXor => 'The bitwise XOR of `$column`.',
  };
}

/// An aggregate query of the spec translated to Dart.
class AggregateIR {
  /// Translates [spec] for [table].
  AggregateIR(this.spec, this.table) {
    final at = At('Aggregate `${table.id}.${spec.name}`', spec.span);
    if (spec.select.isEmpty) {
      throw GenerationException(
        '$at computes nothing: list what to compute under `select`.',
        span: at.span,
      );
    }
    final filters = QueryIR(
      QuerySpec(
        name: spec.name,
        doc: '',
        where: spec.where,
        orderBy: const [],
        joins: spec.joins,
        span: spec.span,
      ),
      table,
    );
    joins = filters.joins;
    _groups = [
      for (final key in spec.groupBy) _groupColumn(key.value, at.at(key.span)),
    ];
    _values = [
      for (final MapEntry(key: alias, value: expression) in spec.select.entries)
        _value(alias, expression.value, at.at(expression.span)),
    ];
    _where = filters.where;
    parameters.addAll(filters.parameters);
    optional.addAll(filters.optional);
    _having = [
      for (final e in spec.having) _havingExpression(e.value, at.at(e.span)),
    ];
    _orderBy = [for (final e in spec.orderBy) _order(e.value, at.at(e.span))];
  }

  /// The declaration in the spec.
  final AggregateSpec spec;

  /// The table the query runs on.
  final TableIR table;

  /// The parameters of the method, name to Dart type, in order of use.
  final Map<String, String> parameters = {};

  /// The parameters the filters take as optional, `$?name`.
  final Set<String> optional = {};

  /// The tables joined to the rows computed over, in order.
  late final List<JoinIR> joins;

  late final List<_Column> _groups;
  late final List<_Value> _values;
  late final List<String> _where;
  late final List<String> _having;
  late final List<String> _orderBy;

  /// The name of the class holding one result.
  String get model => spec.model;

  /// Whether the query returns one result per group, not one in total.
  bool get isGrouped => _groups.isNotEmpty;

  /// The column [key] names: `age` of the table, or `author.age` of the
  /// table joined as `author`. Null when there is none.
  _Column? _find(String key, At at) {
    final dot = key.indexOf('.');
    if (dot < 0) {
      final column = table.columns.where((c) => c.key == key).firstOrNull;
      return column == null ? null : _Column(column);
    }
    final join = joins
        .where((j) => j.alias == key.substring(0, dot))
        .firstOrNull;
    if (join == null) {
      throw GenerationException(
        '$at: `${key.substring(0, dot)}` is not a join of this aggregate. '
        'Join a table under `joins` to use its columns.',
        span: at.span,
      );
    }
    final rest = key.substring(dot + 1);
    final column = join.joined.columns.where((c) => c.key == rest).firstOrNull;
    if (column == null) {
      throw GenerationException(
        '$at: table `${join.joined.id}`, joined as `${join.alias}`, has no '
        'column `$rest`.',
        span: at.span,
      );
    }
    return _Column(column, join: join);
  }

  _Column _groupColumn(String key, At at) {
    final found = _find(key, at);
    if (found == null) {
      throw GenerationException(
        '$at: table `${table.id}` has no column `$key` to group by.',
        span: at.span,
      );
    }
    final column = found.column;
    if (column.kind == Kind.relation ||
        column.kind == Kind.geometry ||
        column.isArray) {
      throw GenerationException(
        '$at: cannot group by `$key`: it is a relationship, a geometry or an '
        'array.',
        span: at.span,
      );
    }
    _refuseConverted(column, at);
    return found;
  }

  _Value _value(String alias, String expression, At at) {
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(alias)) {
      throw GenerationException(
        '$at: `$alias` is not a name for a result. Use lowerCamelCase, for '
        'example averageAge.',
        span: at.span,
      );
    }
    if (alias == 'unknownValues') {
      throw GenerationException(
        '$at: `unknownValues` is what the model of a result has for the '
        'values of enums this build does not know. Choose another name.',
        span: at.span,
      );
    }
    if (_groups.any((column) => column.name == alias)) {
      throw GenerationException(
        '$at: the result `$alias` has the name of a column the query groups '
        'by. Choose another name.',
        span: at.span,
      );
    }
    final match = RegExp(r'^(\w+)\((.+)\)$').firstMatch(expression.trim());
    final function = _Function.values
        .where((f) => f.name == match?.group(1))
        .firstOrNull;
    if (match == null || function == null) {
      throw GenerationException(
        '$at: cannot read `$alias: $expression`. Write a function of a '
        'column, for example `avg(age)` or `count(*)`. Known functions: '
        '${_Function.values.map((f) => f.name).join(', ')}.',
        span: at.span,
      );
    }
    final key = match.group(2)!.trim();
    if (key == '*') {
      if (function != _Function.count) {
        throw GenerationException(
          '$at: `*` only goes with count: `count(*)`.',
          span: at.span,
        );
      }
      return _Value(
        alias: alias,
        function: function,
        column: key,
        type: 'int',
      );
    }
    final system = {r'$createdAt': 'DateTime', r'$updatedAt': 'DateTime'};
    final found = _find(key, at);
    final column = found?.column;
    if (column == null && !system.containsKey(key)) {
      throw GenerationException(
        '$at: table `${table.id}` has no column `$key`.',
        span: at.span,
      );
    }
    if (column != null && (column.kind == Kind.relation || column.isArray)) {
      throw GenerationException(
        '$at: `${function.name}` cannot be applied to `$key`: it is a '
        'relationship or an array.',
        span: at.span,
      );
    }
    if (column?.kind == Kind.geometry && function != _Function.count) {
      throw GenerationException(
        '$at: `${function.name}` cannot be applied to the geometry `$key`: '
        'only `count` counts its values.',
        span: at.span,
      );
    }
    if (column != null) _refuseConverted(column, at);
    final numeric = column?.kind == Kind.integer || column?.kind == Kind.float;
    if (function.needsNumber && !numeric) {
      throw GenerationException(
        '$at: `${function.name}` needs a numeric column, and `$key` is not '
        'one.',
        span: at.span,
      );
    }
    if (function.isBitwise && column?.kind != Kind.integer) {
      throw GenerationException(
        '$at: `${function.name}` works on the bits of integers, and `$key` '
        'is not an integer column.',
        span: at.span,
      );
    }
    if ((function == _Function.min || function == _Function.max) &&
        column?.kind == Kind.boolean) {
      throw GenerationException(
        '$at: `${function.name}` cannot be applied to the boolean `$key`.',
        span: at.span,
      );
    }
    return _Value(
      alias: alias,
      function: function,
      column: key,
      tableId: found?.tableId ?? table.id,
      type: switch (function) {
        _Function.count || _Function.countDistinct => 'int',
        _Function.avg ||
        _Function.stddev ||
        _Function.stddevPop ||
        _Function.stddevSamp ||
        _Function.variance ||
        _Function.varPop ||
        _Function.varSamp => 'double',
        _Function.bitAnd || _Function.bitOr || _Function.bitXor => 'int',
        _Function.sum => column!.writeType,
        _Function.min || _Function.max => column?.readType ?? system[key]!,
      },
      enumColumn: switch (function) {
        _Function.min ||
        _Function.max when column?.kind == Kind.enumeration => column,
        _ => null,
      },
    );
  }

  String _havingExpression(String expression, At at) {
    const operators = {
      '==': 'equal',
      '!=': 'notEqual',
      '>': 'greaterThan',
      '>=': 'greaterThanEqual',
      '<': 'lessThan',
      '<=': 'lessThanEqual',
    };
    final tokens = expression.trim().split(RegExp(r'\s+'));
    final value = tokens.length == 3
        ? _values.where((v) => v.alias == tokens[0]).firstOrNull
        : null;
    final method = tokens.length == 3 ? operators[tokens[1]] : null;
    if (value == null || method == null) {
      throw GenerationException(
        '$at: cannot read the `having` condition `$expression`. Write '
        '`<result> <operator> <number>`, where the result is one of '
        '${_values.map((v) => v.alias).join(', ')} and the operator one of '
        '${operators.keys.join(', ')}.',
        span: at.span,
      );
    }
    if (value.type != 'int' && value.type != 'double') {
      throw GenerationException(
        '$at: `having` compares numbers, and `${value.alias}` is not one.',
        span: at.span,
      );
    }
    final raw = tokens[2];
    final String operand;
    if (raw.startsWith(r'$')) {
      operand = raw.substring(1);
      final type = value.type == 'int' ? 'int' : 'num';
      final known = parameters[operand];
      if (optional.contains(operand)) {
        throw GenerationException(
          '$at: parameter `$operand` is optional in `where`, and `having` '
          'needs a value. Give it another name.',
          span: at.span,
        );
      }
      if (known != null && known != type) {
        throw GenerationException(
          '$at: parameter `$operand` is used as both $known and $type.',
          span: at.span,
        );
      }
      parameters[operand] = type;
    } else {
      if (num.tryParse(raw) == null) {
        throw GenerationException(
          '$at: `$raw` is not a number.',
          span: at.span,
        );
      }
      operand = raw;
    }
    return 'Query.$method(${literal(value.alias)}, $operand)';
  }

  String _order(String expression, At at) {
    final tokens = expression.trim().split(RegExp(r'\s+'));
    final names = {
      ..._values.map((v) => v.alias),
      ..._groups.map((c) => c.key),
    };
    final direction = tokens.length == 2 ? tokens[1] : '';
    if (!names.contains(tokens.first) ||
        (direction != 'asc' && direction != 'desc')) {
      throw GenerationException(
        '$at: cannot sort by `${tokens.first}`. Sort by one of '
        '${names.join(', ')}.',
        span: at.span,
      );
    }
    final method = direction == 'asc' ? 'orderAsc' : 'orderDesc';
    return 'Query.$method(${literal(tokens.first)})';
  }

  String _groupType(_Column group) => group.isPresent
      ? group.column.readType
      : 'Option<${group.column.readType}>';

  /// `user_stats.dart`: the model of one result.
  String emitModel(String package) {
    final hasOption =
        _values.any((v) => v.isOptional) || _groups.any((c) => !c.isPresent);
    // The enums the result reads: the columns it is grouped by, and the
    // columns it takes the smallest or the largest value of.
    final enums = {
      for (final group in _groups)
        if (group.column.kind == Kind.enumeration) group.column,
      for (final value in _values) ?value.enumColumn,
    };
    final unknowns = [
      for (final group in _groups)
        if (group.column.kind == Kind.enumeration)
          unknownElement(
            group.name,
            optional: !group.isPresent,
            one: unknownEnum('${group.tableId}.${group.column.key}'),
          ),
      for (final value in _values)
        if (value.enumColumn != null)
          unknownElement(
            value.alias,
            optional: value.isOptional,
            one: unknownEnum(
              '${value.tableId}.${value.column.split('.').last}',
            ),
          ),
    ];
    final uris = {
      'package:dart_mappable/dart_mappable.dart',
      if (hasOption || enums.isNotEmpty)
        'package:appwrite_typed/appwrite_typed.dart',
      if (hasOption) 'package:fpdart/fpdart.dart',
      for (final column in enums)
        'package:$package/src/models/${column.enumFile}.dart',
    };
    final what = isGrouped
        ? 'for one group of rows of the `${table.id}` table, grouped by '
              '${_groups.map((c) => '`${c.key}`').join(' and ')}'
        : 'over the rows of the `${table.id}` table';
    return '''
${imports(uris)}

part '${snake(model)}.mapper.dart';

${docComment('What `${spec.name}` computes $what.\n\nA value other than a count is `None` when no row with a value matched.')}
@MappableClass(${modelAnnotation(hasOption: hasOption, enums: enums.where((c) => c.ownEnum == null).map((c) => c.enumName), hasOwnEnum: enums.any((c) => c.ownEnum != null))})
class $model with ${model}Mappable${reportsClause(unknowns)} {
  /// Creates ${article(model)} [$model].
  const $model({
    ${_groups.map((c) => c.isPresent ? 'required this.${c.name},' : 'this.${c.name} = const Option.none(),').join('\n')}
    ${_values.map((v) => v.isOptional ? 'this.${v.alias} = const Option.none(),' : 'required this.${v.alias},').join('\n')}
  });

  /// Deserialization factory from [Map].
  static const $model Function(Map<String, dynamic>) fromMap =
      ${model}Mapper.fromMap;

  ${_groups.map((c) => '/// The `${c.key}` the rows of the group share.\n${_annotation(c.key == c.name ? null : c.key, c.column)}final ${_groupType(c)} ${c.name};').join('\n\n')}

  ${_values.map((v) => '/// ${v.doc}\n${_annotation(null, v.enumColumn)}final ${v.fieldType} ${v.alias};').join('\n\n')}
${unknownValuesGetter(unknowns, 'this result')}}
''';
  }

  /// The annotation of a field: the [key] it is read from, when it is not
  /// its name, and the hook of an enum of the application [column] has.
  String _annotation(String? key, ColumnIR? column) {
    final arguments = [
      if (key != null) 'key: ${literal(key)}',
      if (column?.ownEnum != null) 'hook: ${column!.hook}',
    ];
    return arguments.isEmpty ? '' : '@MappableField(${arguments.join(', ')})\n';
  }

  /// The method of the client that runs the query.
  String emitMethod(String tableId) {
    final failure = Operation.aggregate.prefix(table);
    final doc = spec.doc.isEmpty
        ? isGrouped
              ? 'Computes `${spec.name}` for each group of ${table.nouns}.'
              : 'Computes `${spec.name}` over the ${table.nouns}.'
        : spec.doc;
    final filters = [
      if (table.spec.where.isNotEmpty) '..._where,',
      for (final filter in _where) '$filter,',
    ].join();
    final queries = [
      for (final join in joins) '${join.field}.toQuery(),',
      if (_where.isEmpty && table.spec.where.isNotEmpty)
        '...filterQueries(_where),'
      else if (filters.isNotEmpty)
        '...filterQueries<${table.rowType}>([$filters]),',
      if (isGrouped)
        'Query.groupBy([${_groups.map((c) => literal(c.key)).join(', ')}]),',
      for (final value in _values) '${value.query},',
      if (_having.isNotEmpty) 'Query.having([${_having.join(', ')}]),',
      for (final order in _orderBy) '$order,',
      if (isGrouped) 'Query.limit(limit),',
    ].join('\n');
    final decode = isGrouped
        ? '''
        (rowList) => rowList.rows
            .traverseEither(_to$model)
            .mapLeft(${failure}MalformedRow.new),'''
        : '''
        (rowList) => rowList.rows.head
            .toEither(
              () => MappingFailure(
                itemId: ${literal(spec.name)},
                error: StateError('The server returned no row.'),
                stackTrace: StackTrace.current,
              ),
            )
            .flatMap(_to$model)
            .mapLeft(${failure}MalformedRow.new),''';
    final named = [
      for (final MapEntry(key: name, value: type) in parameters.entries)
        if (optional.contains(name))
          'Option<$type> $name = const Option.none(),'
        else
          'required $type $name,',
      if (isGrouped) 'int limit = 25,',
    ];
    // A method without parameters has no braces at all: `{}` is not valid.
    final signature = named.isEmpty ? '' : '{${named.join('\n')}}';
    final declarations = [
      for (final join in joins) '${join.declaration(table)}\n',
    ].join();
    return '''
$declarations  ${docComment(doc, indent: 2)}
  TaskEither<${failure}Exception, ${isGrouped ? 'List<$model>' : model}>
  ${spec.name}($signature) =>
      TaskEither.tryCatch(
        () => _tablesDB.createQuery(
          databaseId: _databaseId,
          tableId: $tableId,
          queries: [
            $queries
          ],
        ),
        ${failure}Exception.fromError,
      ).chainEither($decode
      );
''';
  }

  /// The function that decodes one result row.
  String emitMapper() =>
      '''
Either<MappingFailure, $model> _to$model(Row row) => Either.tryCatch(
  () => $model.fromMap(row.data),
  (error, stackTrace) => MappingFailure(
    itemId: ${literal(spec.name)},
    error: error,
    stackTrace: stackTrace,
  ),
);
''';
}

/// Fails when [column] is read as another type than its server type gives:
/// the server computes over what it keeps, and what it would answer is not
/// a value of that type.
void _refuseConverted(ColumnIR column, At at) {
  if (column.conversion == null) return;
  throw GenerationException(
    '$at: `${column.key}` is read as another type, under `json` or `convert` '
    'of the table, and an aggregate cannot use such a column.',
    span: at.span,
  );
}
