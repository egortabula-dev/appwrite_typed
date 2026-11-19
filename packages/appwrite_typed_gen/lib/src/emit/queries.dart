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

const _listValued = {'in', 'containsAny', 'containsAll'};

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
}

/// A named query translated to Dart.
class QueryIR {
  /// Translates [spec] for [table].
  QueryIR(this.spec, TableIR table) {
    final at = At('Query `${table.id}.${spec.name}`', spec.span);
    where = [for (final e in spec.where) _condition(e, table, at)];
    orderBy = [
      for (final e in spec.orderBy) _sort(e.value, table, at.at(e.span)),
    ];
  }

  /// The declaration in the spec.
  final QuerySpec spec;

  /// The parameters of the method, name to Dart type, in order of use.
  final Map<String, String> parameters = {};

  /// The filter expressions.
  late final List<String> where;

  /// The sort expressions.
  late final List<String> orderBy;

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
            expression.trim().split(' ').first.contains('.') =>
      throw GenerationException(
        span: span ?? at.span,
        '$at: `$expression` filters by a column of a related row, which the '
        'server does not accept inside `$group`. Move it out of the group, '
        'next to it.',
      ),
    Comparison(:final expression, :final span) => _filter(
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
    return 'Filter.$kind<${table.rowType}>([${filters.join()}])';
  }

  String _filter(String expression, TableIR table, At at) {
    final tokens = expression.trim().split(RegExp(r'\s+'));
    if (tokens.length < 2) {
      throw GenerationException(
        '$at: cannot read filter `$expression`.',
        span: at.span,
      );
    }
    final path = tokens.first;
    final dot = path.indexOf('.');
    if (dot > 0) {
      final relation = _target(path.substring(0, dot), table, at).column;
      if (relation?.kind != Kind.relation) {
        throw GenerationException(
          '$at: `${path.substring(0, dot)}` is not a relationship.',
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
    final method = _binary[operator];
    final isRange = _ranges.contains(operator);
    if ((method == null && !isRange) || tokens.length < 3) {
      throw GenerationException(
        '$at: cannot read filter `$expression`. Known operators: '
        '${[..._binary.keys, ..._ranges, ..._unary].join(', ')}.',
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
    return '${target.reference}.$method($value)';
  }

  String _value(String raw, _Target target, At at, {required bool isList}) {
    if (raw.startsWith(r'$')) {
      final name = raw.substring(1);
      final type = isList ? 'List<${target.type}>' : target.type;
      final known = parameters[name];
      if (known != null && known != type) {
        throw GenerationException(
          '$at: parameter `$name` is used as both $known and $type.',
          span: at.span,
        );
      }
      parameters[name] = type;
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
        throw GenerationException(
          '$at: a date cannot be written in the spec, use a parameter.',
          span: at.span,
        );
      case Kind.relation:
        throw StateError('unreachable');
    }
  }

  String _sort(String expression, TableIR table, At at) {
    if (expression.trim() == 'random') return 'Sort.random()';
    final tokens = expression.trim().split(RegExp(r'\s+'));
    final direction = tokens.length == 2 ? tokens[1] : '';
    if (direction != 'asc' && direction != 'desc') {
      throw GenerationException(
        '$at: sort `$expression` must be `<column> asc`, `<column> desc` or '
        '`random`.',
        span: at.span,
      );
    }
    final target = _target(tokens.first, table, at);
    if (target.column?.conversion is JsonConversion) {
      throw GenerationException(
        '$at: `${tokens.first}` holds JSON, and rows cannot be sorted by '
        'it.',
        span: at.span,
      );
    }
    return '${target.reference}.$direction';
  }
}
