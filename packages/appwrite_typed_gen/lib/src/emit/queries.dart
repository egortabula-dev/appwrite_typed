import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

const _binary = {
  '==': 'equal',
  '!=': 'notEqual',
  '>': 'greaterThan',
  '>=': 'greaterThanEqual',
  '<': 'lessThan',
  '<=': 'lessThanEqual',
  'in': 'isIn',
  'notIn': 'isNotIn',
  'startsWith': 'startsWith',
  'notStartsWith': 'notStartsWith',
  'endsWith': 'endsWith',
  'notEndsWith': 'notEndsWith',
  'contains': 'contains',
  'notContains': 'notContains',
  'containsAny': 'containsAny',
  'containsAll': 'containsAll',
  'search': 'search',
  'notSearch': 'notSearch',
  'regex': 'regex',
};

const _unary = {'isNull', 'isNotNull'};

/// Operators that read a column as text, whatever Dart type it has.
const _textual = {
  'startsWith', 'notStartsWith', 'endsWith', 'notEndsWith', 'contains', //
  'notContains', 'search', 'notSearch', 'regex',
};

/// Operators that take two values: the ends of a range.
const _ranges = {'between', 'notBetween'};

/// Operators that compare a column with a value, or look it up in a list.
const _equality = {'==', '!=', 'in', 'notIn'};

/// Operators that need values with an order.
const Set<String> _ordering = {'>', '>=', '<', '<=', ..._ranges};

/// Operators on the elements of an array.
const _elements = {'contains', 'notContains', 'containsAny', 'containsAll'};

/// The operators Realtime takes.
const Set<String> _realtime = {..._equality, '>', '>=', '<', '<=', ..._unary};

/// Operators that compare a geometry with another one.
const _spatial = {
  'intersects', 'notIntersects', 'crosses', 'notCrosses', 'overlaps', //
  'notOverlaps', 'touches', 'notTouches', 'covers', 'notCovers',
  'spatialEquals', 'notSpatialEquals',
};

/// Operators that take a geometry and a distance in meters.
const _distances = {
  'distanceLessThan', 'distanceGreaterThan', 'distanceEqual', //
  'distanceNotEqual',
};

/// Every operator of a filter.
final Set<String> _known = {
  ..._binary.keys,
  ..._ranges,
  ..._unary,
  ..._spatial,
  ..._distances,
};

const _listValued = {'in', 'notIn', 'containsAny', 'containsAll'};

/// What a filter path points at.
class _Target {
  const _Target({
    required this.reference,
    required this.type,
    required this.kind,
    this.column,
  });

  /// `OrderFields.isPaid`.
  final String reference;

  /// The Dart type of one value.
  final String type;

  /// The kind of value, or null for a row id.
  final Kind? kind;

  final ColumnIR? column;

  /// What the column holds, as a message calls it, and the operators that
  /// work on it besides [_unary].
  ///
  /// The operators are the methods the class of the column has in the runtime
  /// package: a filter with any other would not compile.
  (String, Set<String>) get operators => switch (column) {
    ColumnIR(isArray: true) => ('an array', _elements),
    ColumnIR(conversion: UriConversion()) => (
      'a uri',
      {..._equality, ..._textual},
    ),
    ColumnIR(conversion: DurationConversion()) => (
      'a duration',
      {..._equality, ..._ordering},
    ),
    ColumnIR(bucket: _?) => ('the id of a file', _equality),
    _ => switch (kind) {
      null => ('the id of a row', _equality),
      Kind.string => ('text', {..._equality, ..._ordering, ..._textual}),
      Kind.integer => ('an integer', {..._equality, ..._ordering}),
      Kind.float => ('a double', {..._equality, ..._ordering}),
      Kind.datetime => ('a datetime', {..._equality, ..._ordering}),
      Kind.boolean => ('a boolean', _equality),
      Kind.enumeration => ('an enum', _equality),
      Kind.relation => ('a relationship', const {}),
      Kind.geometry => ('a geometry', {..._spatial, ..._distances}),
    },
  };
}

/// What a column holds, as far as `on` of a join compares it: two columns
/// match when they hold the same kind of value. A relationship holds the id
/// of the related row, and the id of a row is text.
String? _joinable(String key, TableIR table) {
  switch (key) {
    case r'$id':
      return 'text';
    case r'$createdAt' || r'$updatedAt':
      return 'date';
  }
  final column = table.columns.where((c) => c.key == key).firstOrNull;
  if (column == null || column.isArray) return null;
  return switch (column.kind) {
    Kind.string || Kind.enumeration || Kind.relation => 'text',
    Kind.integer || Kind.float => 'number',
    Kind.datetime => 'date',
    Kind.boolean => 'boolean',
    Kind.geometry => null,
  };
}

/// A table joined to the rows of a query or an aggregate.
class JoinIR {
  /// Translates [spec], joined to [table] after [before], for the method
  /// [method].
  JoinIR(this.spec, TableIR table, List<JoinIR> before, String method)
    : field = '_$method${pascal(spec.alias)}Join' {
    final at = At(
      'Join `${spec.alias}` of `${table.id}.$method`',
      spec.span,
    );
    if (table.columns.any((c) => c.key == spec.alias)) {
      throw GenerationException(
        '$at: table `${table.id}` has a column `${spec.alias}`, and a filter '
        'by `${spec.alias}.<column>` would mean both. Choose another alias.',
        span: at.span,
      );
    }
    final found = table.peers[spec.table.value];
    if (found == null) {
      throw GenerationException(
        '$at: table `${spec.table.value}` is not in the spec of this '
        'package. Add it under `tables`, with `client: false` if it needs no '
        'client of its own.',
        span: spec.table.span ?? at.span,
      );
    }
    joined = found;
    on = [
      for (final (left, right) in spec.on)
        _pair(left.value, right.value, table, before, at.at(left.span)),
    ];
  }

  /// The declaration in the spec.
  final JoinSpec spec;

  /// The name of the constant of the client that holds the join.
  final String field;

  /// The table joined.
  late final TableIR joined;

  /// The pairs of columns that must be equal.
  late final List<(String, String)> on;

  /// The alias the columns of the joined row go under.
  String get alias => spec.alias;

  (String, String) _pair(
    String left,
    String right,
    TableIR table,
    List<JoinIR> before,
    At at,
  ) {
    final dot = left.indexOf('.');
    final earlier = dot > 0
        ? before.where((j) => j.alias == left.substring(0, dot)).firstOrNull
        : null;
    if (dot > 0 && earlier == null) {
      throw GenerationException(
        '$at: `$left` is not a column of `${table.id}`, nor of a table joined '
        'before this one.',
        span: at.span,
      );
    }
    final leftKey = dot > 0 ? left.substring(dot + 1) : left;
    final leftTable = earlier?.joined ?? table;
    final leftKind = _joinable(leftKey, leftTable);
    if (leftKind == null) {
      throw GenerationException(
        '$at: `$left` cannot match a joined row: table `${leftTable.id}` has '
        'no such column, or it holds an array or a geometry.',
        span: at.span,
        hint: didYouMean(leftKey, leftTable.columns.map((c) => c.key)),
      );
    }
    final rightKind = _joinable(right, joined);
    if (rightKind == null) {
      throw GenerationException(
        '$at: `$right` cannot match: table `${joined.id}` has no such '
        'column, or it holds an array or a geometry.',
        span: at.span,
        hint: didYouMean(right, joined.columns.map((c) => c.key)),
      );
    }
    if (leftKind != rightKind) {
      throw GenerationException(
        '$at: `$left` holds a $leftKind value and `${joined.id}.$right` a '
        '$rightKind one: they never match.',
        span: at.span,
      );
    }
    final relation = leftTable.columns
        .where((c) => c.key == leftKey && c.kind == Kind.relation)
        .firstOrNull;
    if (relation != null && (relation.related != joined || right != r'$id')) {
      throw GenerationException(
        '$at: the relationship `$left` holds the id of a row of '
        '`${relation.related!.id}`: match it with `\$id` of that table.',
        span: at.span,
      );
    }
    return (left, right);
  }

  /// The constant of the client: `static const _x = Join<…>(…);`.
  String declaration(TableIR table) {
    final pairs = [for (final (l, r) in on) '(${literal(l)}, ${literal(r)}),'];
    final kind = spec.kind == JoinSpecKind.left ? 'kind: JoinKind.left,' : '';
    return '''
/// Joins `${joined.id}` as `$alias`.
static const $field = Join<${table.rowType}, ${joined.rowType}>(
  table: ${literal(joined.id)},
  alias: ${literal(alias)},
  on: [${pairs.join()}],
  $kind
);
''';
  }
}

/// A named query translated to Dart.
class QueryIR {
  /// Translates [spec] for [table].
  QueryIR(this.spec, TableIR table)
    : _isOfTable = false,
      _isStream = false,
      _isLive = false {
    final at = At('Query `${table.id}.${spec.name}`', spec.span);
    for (final join in spec.joins) {
      joins.add(JoinIR(join, table, joins, spec.name));
    }
    where = spec.by.isEmpty
        ? [for (final e in spec.where) _condition(e, table, at)]
        : _byUnique(table, at);
    if (spec.orCreate && !table.spec.operations.contains('create')) {
      throw GenerationException(
        '$at: `orCreate` creates rows, and `create` is not in `operations` of '
        'the table.',
        span: at.span,
      );
    }
    orderBy = [
      for (final e in spec.orderBy) _sort(e.value, table, at.at(e.span)),
    ];
    related = [
      for (final MapEntry(:key, value: load) in spec.relations.entries)
        if (load.hasOptions) _related(key, load, table),
    ];
    // The method declares these itself: a parameter of the spec of the same
    // name would be declared twice.
    final own = spec.byId
        ? ['${camel(table.model)}Id']
        : spec.isUnique || spec.isAll || spec.orCreate
        ? const <String>[]
        : const [
            'limit',
            'offset',
            'cursorAfter',
            'cursorBefore',
            'countTotal',
            'cacheFor',
          ];
    for (final name in own) {
      if (parameters.containsKey(name)) {
        throw GenerationException(
          '$at: parameter `\$$name` has the name of a parameter the method '
          'takes anyway. Name it otherwise.',
          span: at.span,
        );
      }
    }
  }

  /// Translates the `where` of [table] itself: the filters every read of its
  /// client keeps to.
  ///
  /// The server applies them to lists. A row read by its id and a row of an
  /// event are checked by the client, so only the filters it checks as the
  /// server does are accepted, and only with values written in the spec.
  QueryIR.ofTable(TableIR table)
    : _isOfTable = true,
      _isStream = false,
      _isLive = false,
      spec = const QuerySpec(name: 'where', doc: '', where: [], orderBy: []) {
    final at = At('Table `${table.id}`, `where`', table.spec.span);
    final problems = Problems();
    where = [
      for (final condition in table.spec.where)
        ?problems.guard(() => _condition(condition, table, at)),
    ];
    problems.throwIfAny();
    orderBy = const [];
  }

  /// Translates the `where` of a named stream: filters the server checks
  /// on a row before it sends its event.
  ///
  /// Realtime takes fewer filters than a read: comparisons with a value and
  /// checks for null over the columns of the row itself.
  QueryIR.ofStream(StreamSpec stream, TableIR table)
    : _isOfTable = false,
      _isStream = true,
      _isLive = false,
      spec = QuerySpec(
        name: stream.name,
        doc: stream.doc,
        where: stream.where,
        orderBy: const [],
        span: stream.span,
      ) {
    final at = At('Stream `${table.id}.${stream.name}`', stream.span);
    where = [for (final e in stream.where) _condition(e, table, at)];
    orderBy = const [];
    related = const [];
  }

  /// Translates a live query: the filters and the order of a list that
  /// follows the events of the table.
  ///
  /// An event tells only of a row of the table itself, so neither goes
  /// through a relationship. What the client cannot check as the database
  /// does is for the runtime to read again.
  QueryIR.ofLive(this.spec, TableIR table)
    : _isOfTable = false,
      _isStream = false,
      _isLive = true {
    final at = At('Live query `${table.id}.${spec.name}`', spec.span);
    where = [for (final e in spec.where) _condition(e, table, at)];
    orderBy = [
      for (final e in spec.orderBy) _sort(e.value, table, at.at(e.span)),
    ];
    for (final name in const ['limit', 'refreshEvery']) {
      if (parameters.containsKey(name)) {
        throw GenerationException(
          '$at: parameter `\$$name` has the name of a parameter the method '
          'takes anyway. Name it otherwise.',
          span: at.span,
        );
      }
    }
  }

  /// The tables joined to the rows read, in order.
  final List<JoinIR> joins = [];

  /// The join under [alias], or null.
  JoinIR? _join(String alias) =>
      joins.where((join) => join.alias == alias).firstOrNull;

  /// Whether these are the filters of the table itself, not of one query.
  final bool _isOfTable;

  /// Whether these are the filters of a named stream.
  final bool _isStream;

  /// Whether this is a live query.
  final bool _isLive;

  /// The keys of the columns the filters use, when they are of the table.
  final Set<String> columns = {};

  /// The declaration in the spec.
  final QuerySpec spec;

  /// The parameters of the method, name to Dart type, in order of use.
  ///
  /// The type of an optional one is the type of its value: the method takes
  /// it as an `Option` of that type.
  final Map<String, String> parameters = {};

  /// The parameters written `$?name`: a filter that uses one is sent only
  /// when it is given.
  final Set<String> optional = {};

  /// The parameters of the method as Dart declarations inside `{}`.
  List<String> get declarations => [
    for (final MapEntry(key: name, value: type) in parameters.entries)
      if (optional.contains(name))
        'Option<$type> $name = const Option.none(),'
      else
        'required $type $name,',
  ];

  /// The optional parameters the filter being read uses, and whether it
  /// uses a required one too.
  final Set<String> _given = {};
  bool _takesRequired = false;

  /// The filter expressions.
  late final List<String> where;

  /// The sort expressions.
  late final List<String> orderBy;

  /// The expressions that narrow which related rows a read loads: one for
  /// each relationship with `where`, `orderBy` or `limit` in the spec.
  List<String> related = const [];

  /// Which of the rows the relationship [key] relates a read loads, as
  /// [load] narrows them: an expression of `RelatedRows`.
  String _related(String key, RelationLoad load, TableIR table) {
    final at = At('Relationship `${table.id}.$key`', load.span);
    final relation = table.relations.firstWhere((r) => r.key == key);
    if (!relation.isArray) {
      throw GenerationException(
        '$at holds one row at most, so it takes no `where`, `orderBy` or '
        '`limit`.',
        span: at.span,
      );
    }
    if (load.mode == RelationLoadMode.none) {
      throw GenerationException(
        '$at: nothing is read through it, so there is nothing to narrow.',
        span: at.span,
      );
    }
    final related = relation.related!;
    void plain(Condition condition) {
      switch (condition) {
        case ConditionGroup(:final conditions):
          conditions.forEach(plain);
        case Comparison(:final expression, :final span):
          final [path, operator, ...] = '$expression x x'.trim().split(
            RegExp(r'\s+'),
          );
          if (operator == 'search' || operator == 'notSearch') {
            throw GenerationException(
              '$at, `where`: `$expression` searches, and the server has no '
              'full-text search inside the related rows of a read.',
              span: span ?? at.span,
            );
          }
          if ('.'.allMatches(path).length > 1) {
            throw GenerationException(
              '$at, `where`: `$expression` filters by a column two '
              'relationships away from `${related.id}`. Here a filter takes '
              'the columns of the related rows and of the rows they link to, '
              'one step away: only these were checked on the server.',
              span: span ?? at.span,
            );
          }
      }
    }

    load.where.forEach(plain);
    final where = [
      for (final condition in load.where) _condition(condition, related, at),
    ];
    final orderBy = [
      for (final sort in load.orderBy)
        if (sort.value == 'random')
          throw GenerationException(
            '$at: related rows cannot be sorted at `random`.',
            span: sort.span ?? at.span,
          )
        else if (sort.value.split(' ').first.contains('.'))
          throw GenerationException(
            '$at: related rows are sorted by their own columns, and '
            '`${sort.value.split(' ').first}` is a column of another row.',
            span: sort.span ?? at.span,
          )
        else
          _sort(sort.value, related, at.at(sort.span)),
    ];
    String list(List<String> items) => '[${items.map((e) => '$e,').join()}]';
    final arguments = [
      if (where.isNotEmpty) 'where: ${list(where)},',
      if (orderBy.isNotEmpty) 'orderBy: ${list(orderBy)},',
      if (load.limit case final limit?) 'limit: const Some($limit),',
    ];
    return '${table.fields}.${relation.name}.rows(${arguments.join()})';
  }

  /// The filters that find the one row with the values of the columns of
  /// `by`: parameters of the method, or what the payload holds when the query
  /// creates the row. That there is only one is up to a unique index, which
  /// the generator looks for.
  List<String> _byUnique(TableIR table, At at) {
    final filters = <String>[];
    for (final key in spec.by) {
      final here = at.at(key.span);
      if (key.value == 'id' && table.columns.every((c) => c.key != 'id')) {
        throw GenerationException(
          '$at: table `${table.id}` has no column `id`.',
          span: here.span,
          hint: r'The id of the row is written `by: $id`.',
        );
      }
      final target = _target(key.value, table, here);
      final column = target.column;
      // The server takes no relationship and no JSON into an index, and an
      // array or a system field does not tell one row from the others.
      if (column == null || !target.operators.$2.contains('==')) {
        throw GenerationException(
          '$at: `by` takes columns that hold one value, and `$key` is '
          '${column == null ? 'a field of the server' : target.operators.$1}.',
          span: here.span,
          hint: key.value == r'$id'
              ? r'The id alone tells one row from the others: `by: $id`.'
              : null,
        );
      }
      if (column.conversion is JsonConversion) {
        throw GenerationException(
          '$at: `$key` holds JSON, which the server keeps as text and cannot '
          'compare.',
          span: here.span,
        );
      }
      if (spec.orCreate &&
          (column.isNullableOnServer || !table.view.isChosen(column))) {
        throw GenerationException(
          column.isNullableOnServer
              ? '$at: with `orCreate` every column of `by` needs a value in a '
                    'new row, and `$key` is optional: a unique index lets in '
                    'any number of rows without one. Make the column required '
                    'on the server.'
              : '$at: with `orCreate` the client has to write `$key`, which '
                    'is not listed under `columns` of the table.',
          span: here.span,
        );
      }
      if (!spec.orCreate) parameters[column.name] = target.type;
      final value = spec.orCreate ? 'payload.${column.name}' : column.name;
      filters.add('${target.reference}.equal($value)');
    }
    return filters;
  }

  _Target _target(String path, TableIR table, At at) {
    switch (path) {
      case r'$id':
        return _Target(
          reference: '${table.fields}.id',
          type: table.idType,
          kind: null,
        );
      case r'$createdAt' || r'$updatedAt':
        return _Target(
          reference: '${table.fields}.${path.substring(1)}',
          type: 'DateTime',
          kind: Kind.datetime,
        );
    }
    final column = table.columns.where((c) => c.key == path).firstOrNull;
    if (column == null) {
      throw GenerationException(
        '$at: table `${table.id}` has no column `$path`.',
        span: at.span,
        hint: didYouMean(path, table.columns.map((c) => c.key)),
      );
    }
    return _Target(
      reference: '${table.fields}.${column.name}',
      type: column.writeType,
      kind: column.kind,
      column: column,
    );
  }

  String _condition(
    Condition condition,
    TableIR table,
    At at, {
    String? group,
  }) => switch (condition) {
    Comparison(:final expression, :final span)
        when group != null &&
            !_isStream &&
            !_isLive &&
            expression.trim().split(' ').first.contains('.') &&
            _join(expression.trim().split(' ').first.split('.').first) ==
                null =>
      throw GenerationException(
        span: span ?? at.span,
        '$at: `$expression` filters by a column of a related row, which the '
        'server does not accept inside `$group`. Move it out of the group, '
        'next to it.',
      ),
    Comparison(:final expression, :final span) => _comparison(
      expression,
      table,
      at.at(span),
    ),
    ConditionGroup(:final isOr, :final conditions) => _group(
      isOr ? 'or' : 'and',
      conditions,
      table,
      at,
    ),
  };

  /// [expression] as an element of a list of filters: when it uses
  /// optional parameters, an `if` that leaves it out unless all are given.
  String _comparison(String expression, TableIR table, At at) {
    _given.clear();
    _takesRequired = false;
    final filter = _filter(expression, table, at);
    if (_given.isEmpty) return filter;
    if (_takesRequired) {
      throw GenerationException(
        '$at: `$expression` takes both a required and an optional parameter. '
        r'Make both optional (`$?name`) or both required (`$name`).',
        span: at.span,
      );
    }
    final names = _given.toList();
    final condition = names.length == 1
        ? '${names.single} case Some(value: final ${names.single})'
        : '(${names.join(', ')}) case '
              '(${names.map((n) => 'Some(value: final $n)').join(', ')})';
    return 'if ($condition) $filter';
  }

  String _group(
    String kind,
    List<Condition> conditions,
    TableIR table,
    At at,
  ) {
    final filters = [
      for (final condition in conditions)
        '${_condition(condition, table, at, group: kind)},',
    ];
    return _isOfTable || _isStream
        ? 'EventFilter.$kind([${filters.join()}])'
        : 'Filter.$kind<${table.rowType}>([${filters.join()}])';
  }

  /// Fails when [tokens] are a filter the client cannot check on a row as
  /// the server does.
  void _checkOfTable(List<String> tokens, TableIR table, At at) {
    final [path, operator, ...values] = tokens;
    if (path.contains('.')) {
      throw GenerationException(
        '$at: `${tokens.join(' ')}` filters by a column of a related row, and '
        'the `where` of a table takes only columns of the row itself.',
        span: at.span,
      );
    }
    final target = _target(path, table, at);
    if (target.kind == Kind.relation || (target.column?.isArray ?? false)) {
      throw GenerationException(
        '$at: `$path` is ${target.operators.$1}, and the `where` of a table '
        'takes only columns that hold one value.',
        span: at.span,
      );
    }
    columns.add(path);
    // What the server cannot compare at all has a message of its own.
    if (target.column?.conversion is JsonConversion) return;
    final (what, operators) = target.operators;
    // A value of a converted column cannot be written in the spec.
    final isConverted = target.column?.conversion != null;
    final checked = {
      if (!isConverted) ...operators.intersection(_equality),
      // The order of text is that of the database, which the client does not
      // know.
      if (!isConverted && target.kind != Kind.string)
        ...operators.intersection(_ordering).difference(_ranges),
    };
    if (operators.contains(operator) && !checked.contains(operator)) {
      throw GenerationException(
        '$at: `$operator` does not work on `$path`, which is $what, in the '
        '`where` of a table. Use one of '
        '${[...checked, ..._unary].join(', ')}.',
        span: at.span,
        hint: _ranges.contains(operator)
            ? 'Write the ends of the range as two filters.'
            : null,
      );
    }
    if (values.any((value) => value.startsWith(RegExp(r'\[?\$')))) {
      throw GenerationException(
        '$at: `${tokens.join(' ')}` takes a parameter, and the `where` of a '
        'table has only values written in the spec: every read keeps to it. '
        'Put the filter into a named query.',
        span: at.span,
      );
    }
  }

  /// Fails when [path] is a column of a related row: a live query follows
  /// the rows of the table alone.
  void _checkOfLive(String path, TableIR table, At at) {
    if (!path.contains('.')) return;
    throw GenerationException(
      '$at: `$path` is a column of another row. A change there sends no '
      'event of `${table.id}`, so the list would not follow it. Filter and '
      'sort by the columns of the row itself.',
      span: at.span,
    );
  }

  /// Fails when [tokens] are a filter Realtime does not take.
  void _checkOfStream(List<String> tokens, TableIR table, At at) {
    final [path, operator, ...] = tokens;
    if (path.contains('.')) {
      throw GenerationException(
        '$at: `${tokens.join(' ')}` filters by a column of a related row. '
        'The server takes such a subscription, but an event carries only '
        'the columns of the row itself, so it never matches.',
        span: at.span,
      );
    }
    final target = _target(path, table, at);
    if (target.kind == Kind.relation || (target.column?.isArray ?? false)) {
      throw GenerationException(
        '$at: `$path` is ${target.operators.$1}, and a stream filters by '
        'columns that hold one value: an event carries no related rows, and '
        'filters over arrays were not checked with Realtime.',
        span: at.span,
      );
    }
    if (target.kind == Kind.string && _ordering.contains(operator)) {
      throw GenerationException(
        '$at: `$operator` compares `$path` as text, and Realtime orders text '
        'byte by byte (`B` before `a`), unlike the database. A stream '
        'compares text with `==`, `!=`, `in` and `notIn`.',
        span: at.span,
      );
    }
    if (!_realtime.contains(operator) && _known.contains(operator)) {
      throw GenerationException(
        '$at: Realtime does not take `$operator`: the server refuses the '
        'subscription. A stream takes '
        '${[..._realtime].map((o) => '`$o`').join(', ')}.',
        span: at.span,
        hint: _ranges.contains(operator)
            ? 'Write the ends of the range as two filters.'
            : null,
      );
    }
  }

  String _filter(String expression, TableIR table, At at) {
    final tokens = expression.trim().split(RegExp(r'\s+'));
    if (tokens.length < 2) {
      throw GenerationException(
        '$at: cannot read filter `$expression`.',
        span: at.span,
      );
    }
    if (_isOfTable) _checkOfTable(tokens, table, at);
    if (_isStream) _checkOfStream(tokens, table, at);
    if (_isLive) _checkOfLive(tokens.first, table, at);
    final path = tokens.first;
    final dot = path.indexOf('.');
    final join = dot > 0 ? _join(path.substring(0, dot)) : null;
    if (join != null) {
      final rest = path.substring(dot + 1);
      if (rest.contains('.')) {
        throw GenerationException(
          '$at: `$path` goes through a relationship of the joined row. A '
          'filter takes the columns of the joined row itself.',
          span: at.span,
        );
      }
      if (tokens[1] case 'search' || 'notSearch') {
        throw GenerationException(
          '$at: `${tokens[1]}` does not work on `$path`: the server searches '
          'only in columns of the table itself.',
          span: at.span,
        );
      }
      final joins = [...this.joins];
      this.joins.clear();
      try {
        final inner = _filter(
          [rest, ...tokens.skip(1)].join(' '),
          join.joined,
          at,
        );
        return '${join.field}.where($inner)';
      } finally {
        this.joins.addAll(joins);
      }
    }
    if (dot > 0) {
      final relation = _target(path.substring(0, dot), table, at).column;
      if (relation?.kind != Kind.relation) {
        throw GenerationException(
          '$at: `${path.substring(0, dot)}` is not a relationship.',
          span: at.span,
        );
      }
      if (tokens[1] case 'search' || 'notSearch') {
        throw GenerationException(
          '$at: `${tokens[1]}` does not work on `$path`: the server searches '
          'only in columns of the table itself, whatever indexes the related '
          'one has.',
          span: at.span,
        );
      }
      final inner = _filter(
        [path.substring(dot + 1), ...tokens.skip(1)].join(' '),
        relation!.related!,
        at,
      );
      return '${table.fields}.${relation.name}.where($inner)';
    }
    final found = _target(path, table, at);
    final operator = tokens[1];
    if (_unary.contains(operator)) return '${found.reference}.$operator()';
    if (found.column?.conversion is JsonConversion) {
      throw GenerationException(
        '$at: `$path` holds JSON, which the server keeps as text and cannot '
        'compare. Only `isNull` and `isNotNull` work on it.',
        span: at.span,
      );
    }
    // A column read as a `Uri` is searched as the text it is kept as.
    final target =
        found.column?.conversion is UriConversion && _textual.contains(operator)
        ? _Target(reference: found.reference, type: 'String', kind: Kind.string)
        : found;
    if (_spatial.contains(operator) || _distances.contains(operator)) {
      return _geometryFilter(tokens, found, at);
    }
    final method = _binary[operator];
    final isRange = _ranges.contains(operator);
    if ((method == null && !isRange) || tokens.length < 3) {
      throw GenerationException(
        '$at: cannot read filter `$expression`. Known operators: '
        '${[..._binary.keys, ..._ranges, ..._unary].join(', ')}.',
        span: at.span,
      );
    }
    final (what, operators) = found.operators;
    if (found.kind != Kind.relation && !operators.contains(operator)) {
      throw GenerationException(
        '$at: `$operator` does not work on `$path`, which is $what. Use one '
        'of ${[...operators, ..._unary].join(', ')}.',
        span: at.span,
      );
    }
    if (isRange && tokens.length != 4) {
      throw GenerationException(
        '$at: `$operator` takes two values, the ends of the range: '
        '`$path $operator <from> <to>`.',
        span: at.span,
      );
    }
    if (isRange && target.kind != Kind.relation) {
      final from = _value(tokens[2], target, at, isList: false);
      final to = _value(tokens[3], target, at, isList: false);
      return '${target.reference}.$operator($from, $to)';
    }
    if (target.kind == Kind.relation) {
      throw GenerationException(
        '$at: compare a column of the related row, for example '
        '`$path.\$id $operator ...`, not the relationship itself.',
        span: at.span,
      );
    }
    final value = _value(
      tokens.skip(2).join(' '),
      target,
      at,
      isList: _listValued.contains(operator),
    );
    final filter = '${target.reference}.$method($value)';
    // Databases disagree on whether a column without a value differs from
    // one: PostgreSQL leaves such a row out, MongoDB does not.
    final isNegative = operator == '!=' || operator == 'notIn';
    // Realtime takes a column without a value for one below any value, and
    // for one unequal to it; the database does not.
    final isBelow = operator == '<' || operator == '<=';
    return ((_isOfTable || _isLive) && isNegative ||
                _isStream && (isNegative || isBelow)) &&
            !(target.column?.schema.isRequired ?? true)
        ? 'EventFilter.and([$filter, ${target.reference}.isNotNull(),])'
        : filter;
  }

  String _value(String raw, _Target target, At at, {required bool isList}) {
    if (raw.startsWith(r'$')) {
      final isOptional = raw.startsWith(r'$?');
      final name = raw.substring(isOptional ? 2 : 1);
      if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name)) {
        throw GenerationException(
          '$at: `$raw` is not a parameter. Use lowerCamelCase: '
          r'`$name` for a required one, `$?name` for an optional one.',
          span: at.span,
        );
      }
      final type = isList ? 'List<${target.type}>' : target.type;
      final known = parameters[name];
      if (known != null && known != type) {
        throw GenerationException(
          '$at: parameter `$name` is used as both $known and $type.',
          span: at.span,
        );
      }
      if (known != null && optional.contains(name) != isOptional) {
        throw GenerationException(
          '$at: parameter `$name` is written both as `\$$name` and as '
          '`\$?$name`: it is either required or optional.',
          span: at.span,
        );
      }
      parameters[name] = type;
      if (isOptional) {
        optional.add(name);
        _given.add(name);
      } else {
        _takesRequired = true;
      }
      return name;
    }
    if (isList) {
      if (!raw.startsWith('[') || !raw.endsWith(']')) {
        throw GenerationException(
          '$at: `$raw` must be a list like [a, b].',
          span: at.span,
        );
      }
      final items = raw
          .substring(1, raw.length - 1)
          .split(',')
          .map((item) => _literal(item.trim(), target, at));
      return '[${items.join(', ')}]';
    }
    return _literal(raw, target, at);
  }

  String _literal(String raw, _Target target, At at) {
    final quoted = RegExp(r'''^(['"])(.*)\1$''').firstMatch(raw)?.group(2);
    GenerationException bad(String expected) =>
        GenerationException('$at: `$raw` is not $expected.', span: at.span);
    if (target.column?.conversion case final conversion?) {
      throw GenerationException(
        '$at: a value of `${conversion.type}` cannot be written in the '
        'spec, use a parameter.',
        span: at.span,
      );
    }
    switch (target.kind) {
      case null:
        if (quoted == null) throw bad('a quoted row id');
        return 'const ${target.type}(${literal(quoted)})';
      case Kind.boolean:
        if (raw != 'true' && raw != 'false') throw bad('true or false');
        return raw;
      case Kind.integer:
        if (int.tryParse(raw) == null) throw bad('an integer');
        return raw;
      case Kind.float:
        if (num.tryParse(raw) == null) throw bad('a number');
        return raw;
      case Kind.string:
        if (quoted == null) throw bad('a quoted string');
        return target.type == 'String'
            ? literal(quoted)
            : 'const ${target.type}(${literal(quoted)})';
      case Kind.enumeration:
        final column = target.column!;
        if (!column.schema.elements.contains(raw)) {
          throw bad('one of ${column.schema.elements.join(', ')}');
        }
        return '${column.enumName}.${column.enumConstantOf(raw)}';
      case Kind.datetime:
        final date = quoted == null ? null : _date(quoted);
        if (date == null) {
          throw bad(
            "a date in quotes, such as '2026-01-31' or "
            "'2026-01-31T10:00:00Z'",
          );
        }
        return date;
      case Kind.geometry:
        throw GenerationException(
          '$at: a geometry cannot be written in the spec, use a parameter: '
          '`${target.column!.key} isNull`, or a filter such as '
          '`${target.column!.key} covers \$point`.',
          span: at.span,
        );
      case Kind.relation:
        throw StateError('unreachable');
    }
  }

  /// A spatial filter, `<column> covers $area`, or a distance filter,
  /// `<column> distanceLessThan $point $meters`. The geometry is a
  /// parameter of any shape, the distance a parameter or a number of
  /// meters.
  String _geometryFilter(List<String> tokens, _Target target, At at) {
    final [path, operator, ...values] = tokens;
    final (what, operators) = target.operators;
    if (!operators.contains(operator)) {
      throw GenerationException(
        '$at: `$operator` compares geometries, and `$path` is $what.',
        span: at.span,
      );
    }
    final isDistance = _distances.contains(operator);
    final shape = isDistance
        ? '`$path $operator \$point \$meters`'
        : '`$path $operator \$shape`';
    if (values.length != (isDistance ? 2 : 1)) {
      throw GenerationException(
        '$at: `$operator` is written $shape.',
        span: at.span,
      );
    }
    final geometry = _Target(
      reference: target.reference,
      type: 'Geometry',
      kind: Kind.geometry,
      column: target.column,
    );
    final arguments = [_value(values.first, geometry, at, isList: false)];
    if (isDistance) {
      final meters = values.last;
      if (meters.startsWith(r'$')) {
        arguments.add(
          _value(
            meters,
            const _Target(reference: '', type: 'double', kind: Kind.float),
            at,
            isList: false,
          ),
        );
      } else if (num.tryParse(meters) case final number? when number >= 0) {
        arguments.add('$number');
      } else {
        throw GenerationException(
          '$at: `$meters` is not a distance in meters: write a number or a '
          'parameter, as in $shape.',
          span: at.span,
        );
      }
    }
    return '${target.reference}.$operator(${arguments.join(', ')})';
  }

  String _sort(String expression, TableIR table, At at) {
    if (expression.trim() == 'random') {
      if (!_isLive) return 'Sort.random()';
      throw GenerationException(
        '$at: a random order has no place for a new row. Give columns to '
        'sort by.',
        span: at.span,
      );
    }
    final tokens = expression.trim().split(RegExp(r'\s+'));
    final direction = tokens.length == 2 ? tokens[1] : '';
    if (direction != 'asc' && direction != 'desc') {
      throw GenerationException(
        '$at: sort `$expression` must be `<column> asc`, `<column> desc` or '
        '`random`.',
        span: at.span,
      );
    }
    final path = tokens.first;
    if (_isLive) _checkOfLive(path, table, at);
    final dot = path.indexOf('.');
    final join = dot > 0 ? _join(path.substring(0, dot)) : null;
    if (join != null) {
      final inner = _sort(
        '${path.substring(dot + 1)} $direction',
        join.joined,
        at,
      );
      return '${join.field}.sort($inner)';
    }
    final target = _target(tokens.first, table, at);
    if (target.column?.conversion is JsonConversion) {
      throw GenerationException(
        '$at: `${tokens.first}` holds JSON, and rows cannot be sorted by '
        'it.',
        span: at.span,
      );
    }
    if (target.kind == Kind.relation ||
        target.kind == Kind.geometry ||
        (target.column?.isArray ?? false)) {
      throw GenerationException(
        '$at: rows cannot be sorted by `${tokens.first}`, which is '
        '${target.operators.$1}.',
        span: at.span,
      );
    }
    return '${target.reference}.$direction';
  }
}

/// The Dart expression of the date [text] is written as, or null when it is
/// not one. A date without an offset is in UTC.
String? _date(String text) {
  final match = RegExp(
    r'^(\d{4})-(\d\d)-(\d\d)'
    r'(?:T(?:[01]\d|2[0-3]):[0-5]\d(?::[0-5]\d(?:\.\d{1,3})?)?'
    r'(Z|[+-](?:[01]\d|2[0-3]):[0-5]\d)?)?$',
  ).firstMatch(text);
  if (match == null) return null;
  final [year, month, day] = [
    for (final group in [1, 2, 3]) int.parse(match[group]!),
  ];
  // `DateTime` takes the 30th of February for the 2nd of March.
  final written = DateTime.utc(year, month, day);
  if (written.month != month || written.day != day) return null;
  final date = DateTime.parse(
    match[4] != null
        ? text
        : text.contains('T')
        ? '${text}Z'
        : '${text}T00:00Z',
  );
  final parts = [
    date.year, date.month, date.day, //
    date.hour, date.minute, date.second, date.millisecond,
  ];
  while (parts.length > 3 && parts.last == 0) {
    parts.removeLast();
  }
  return 'DateTime.utc(${parts.join(', ')})';
}
