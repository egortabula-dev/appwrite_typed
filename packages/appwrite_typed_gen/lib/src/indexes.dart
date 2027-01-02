import 'package:appwrite_typed_gen/src/emit/aggregates.dart';
import 'package:appwrite_typed_gen/src/emit/queries.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:source_span/source_span.dart';

/// What one query of the spec needs an index of a table for.
final class IndexNeed {
  const IndexNeed._({
    required this.tableId,
    required this.query,
    required this.span,
    required this.ideal,
    this.equal = const {},
    this.range,
  });

  /// The table the index is of: the one of the query, or the one a filter by
  /// a related row looks in.
  final String tableId;

  /// The query, such as `orders.unpaid`.
  final String query;

  /// The place of the query in the spec file.
  final SourceSpan? span;

  /// The index to make when there is none that does.
  final IndexSchema ideal;

  /// The first columns of [ideal], when the query gives each of them one
  /// value: an index may have them in any order.
  final Set<String> equal;

  /// The column the query takes a range of, when it is another one than the
  /// rows are sorted by.
  final String? range;

  /// Whether the query cannot do without the index: the server refuses it,
  /// or it may find another row.
  bool get isRequired => ideal.type != IndexSchema.key;

  /// Whether [index] does for the query.
  bool isServedBy(IndexSchema index) {
    final columns = index.columns;
    switch (ideal.type) {
      case IndexSchema.fulltext:
        return index.type == IndexSchema.fulltext &&
            columns.length == 1 &&
            columns.single == ideal.columns.single;
      case IndexSchema.unique:
        return index.type == IndexSchema.unique &&
            columns.length == ideal.columns.length &&
            columns.toSet().containsAll(ideal.columns);
    }
    final isUnique = index.type == IndexSchema.unique;
    if (!isUnique && index.type != IndexSchema.key) return false;
    // One row at most: there is nothing to look through or to sort.
    if (isUnique && equal.containsAll(columns)) return true;
    if (columns.length < equal.length ||
        !equal.containsAll(columns.take(equal.length))) {
      return false;
    }
    final rest = columns.skip(equal.length).toList();
    if (range != null && rest.firstOrNull == range) return true;
    final sorted = ideal.columns.skip(equal.length).toList();
    if (rest.length < sorted.length) return false;
    // An index is read from either end, so all the directions may be the
    // opposite ones.
    final turned = <bool>{};
    for (final (i, column) in sorted.indexed) {
      if (rest[i] != column) return false;
      turned.add(
        ideal.descending.contains(column) != index.descending.contains(column),
      );
    }
    return turned.length < 2;
  }

  /// Whether [table] has an index that does for the query.
  bool isMetBy(TableSchema table) =>
      table.indexes.followedBy(_builtIn).any(isServedBy);

  /// The indexes the server makes for every table.
  static const _builtIn = [
    IndexSchema([r'$id'], type: IndexSchema.unique),
    IndexSchema([r'$createdAt']),
    IndexSchema([r'$updatedAt']),
  ];
}

/// An index no table has yet, with the queries that need it.
final class MissingIndex {
  MissingIndex._(this.tableId, this.schema, this.needs);

  /// The table it is of.
  final String tableId;

  /// The index.
  final IndexSchema schema;

  /// What it is for.
  final List<IndexNeed> needs;

  /// What it is and which queries it is for, on two lines.
  @override
  String toString() =>
      '$tableId: $schema\n'
      '    for ${{for (final need in needs) need.query}.join(', ')}';
}

/// What the named queries and the aggregates of [spec] need of the indexes of
/// [snapshot], whether it has them or not.
///
/// Fails when a query does not fit the schema. With [problems] such a query
/// is told to it instead, and the needs of the others are returned.
List<IndexNeed> indexNeedsOf(
  Spec spec,
  Snapshot snapshot, {
  Problems? problems,
}) {
  final found = problems ?? Problems();
  final needs = <IndexNeed>[];
  for (final table in resolve(spec, snapshot)) {
    if (!table.spec.hasClient) continue;
    for (final query in table.spec.queries) {
      found.guard(() {
        QueryIR(query, table);
        needs.addAll(needsOfQuery(query, table));
      });
    }
    for (final query in table.spec.liveQueries) {
      found.guard(() {
        QueryIR.ofLive(query, table);
        needs.addAll(needsOfQuery(query, table));
      });
    }
    for (final aggregate in table.spec.aggregates) {
      found.guard(() {
        AggregateIR(aggregate, table);
        needs.addAll(needsOfAggregate(aggregate, table));
      });
    }
  }
  if (problems == null) found.throwIfAny();
  return needs;
}

/// The smallest set of indexes that gives every one of [needs] what
/// [snapshot] does not have.
///
/// Where an index of [model] does, it is the one proposed: so a server gets
/// the same indexes as the one the snapshot was pulled from.
List<MissingIndex> missingIndexes(
  Iterable<IndexNeed> needs,
  Snapshot snapshot, {
  Snapshot? model,
}) {
  final tables = {for (final table in snapshot.tables) table.id: table};
  final known = {
    for (final table in model?.tables ?? const <TableSchema>[])
      table.id: table.indexes,
  };
  final unmet = [
    for (final need in needs)
      if (tables[need.tableId] case final table? when !need.isMetBy(table))
        need,
  ];
  final missing = <MissingIndex>[];
  // A unique index and a longer one may do for other queries too, so they
  // come first.
  for (final need in [
    ...unmet.where((need) => need.isRequired),
    ...unmet.where((need) => !need.isRequired).toList()..sort(
      (a, b) => b.ideal.columns.length.compareTo(a.ideal.columns.length),
    ),
  ]) {
    final found = missing
        .where((m) => m.tableId == need.tableId && need.isServedBy(m.schema))
        .firstOrNull;
    if (found != null) {
      found.needs.add(need);
      continue;
    }
    missing.add(
      MissingIndex._(
        need.tableId,
        known[need.tableId]?.where(need.isServedBy).firstOrNull ?? need.ideal,
        [need],
      ),
    );
  }
  final order = tables.keys.toList();
  return [
    for (final id in order) ...missing.where((index) => index.tableId == id),
  ];
}

/// What [query] of [table] needs.
List<IndexNeed> needsOfQuery(QuerySpec query, TableIR table) {
  final reader = _Reader('${table.id}.${query.name}', query.span);
  if (query.by.isNotEmpty) {
    return [
      IndexNeed._(
        tableId: table.id,
        query: reader.query,
        span: query.by.first.span ?? query.span,
        ideal: IndexSchema([
          for (final key in query.by) key.value,
        ], type: IndexSchema.unique),
      ),
    ];
  }
  return [
    ...reader.read(
      query.where,
      table,
      [for (final sort in query.orderBy) sort.value],
      joins: _joinedTables(query.joins, table),
    ),
    ...reader.joinNeeds(query.joins, table),
    // The related rows a relationship loads are found by filters of their
    // own, in the related table.
    for (final MapEntry(:key, value: load) in query.relations.entries)
      if (load.where.isNotEmpty || load.orderBy.isNotEmpty)
        ..._Reader('${table.id}.${query.name}', load.span ?? query.span).read(
          load.where,
          table.relations
              .firstWhere((relation) => relation.key == key)
              .related!,
          [for (final sort in load.orderBy) sort.value],
        ),
  ];
}

/// What [aggregate] of [table] needs: the rows it counts are found by its
/// `where`.
List<IndexNeed> needsOfAggregate(AggregateSpec aggregate, TableIR table) {
  final reader = _Reader('${table.id}.${aggregate.name}', aggregate.span);
  return [
    ...reader.read(
      aggregate.where,
      table,
      const [],
      joins: _joinedTables(aggregate.joins, table),
    ),
    ...reader.joinNeeds(aggregate.joins, table),
  ];
}

/// The tables [joins] join to [table], by alias. The joins are known to fit
/// the schema.
Map<String, TableIR> _joinedTables(List<JoinSpec> joins, TableIR table) => {
  for (final join in joins) join.alias: table.peers[join.table.value]!,
};

/// The filters that all have to match.
final class _Filters {
  final equal = <String>{};
  final ranges = <String>{};

  /// Whether the rows are found by a related row: the server keeps an index
  /// of every relationship, and lets no other index have it.
  bool isByRelation = false;

  bool get isEmpty => equal.isEmpty && ranges.isEmpty && !isByRelation;
}

/// Reads what the filters of one query need. They are known to fit the
/// schema.
final class _Reader {
  _Reader(this.query, this.span);

  final String query;
  final SourceSpan? span;
  final _needs = <IndexNeed>[];

  /// Filters that are not always there, or of which one is enough: they find
  /// the rows only when nothing else does.
  final _loose = <List<_Filters>>[];

  /// The tables joined to the rows read, by alias: a filter by one of
  /// their columns is found by an index of that table.
  Map<String, TableIR> _joins = const {};

  /// What the joins need: the rows of a joined table are found by the
  /// column [JoinSpec.on] matches. The id and a relationship have an index
  /// of the server's already.
  List<IndexNeed> joinNeeds(List<JoinSpec> joins, TableIR table) => [
    for (final join in joins)
      for (final (_, right) in join.on)
        if (table.peers[join.table.value] case final joined?)
          if (_lengthOf(right.value, joined) != null &&
              right.value != r'$id' &&
              !right.value.startsWith(r'$'))
            IndexNeed._(
              tableId: joined.id,
              query: query,
              span: right.span ?? span,
              ideal: IndexSchema([right.value]),
              equal: {right.value},
            ),
  ];

  List<IndexNeed> read(
    List<Condition> where,
    TableIR table,
    List<String> orderBy, {
    Map<String, TableIR> joins = const {},
  }) {
    _joins = joins;
    final filters = _Filters();
    for (final condition in where) {
      _condition(condition, table, filters, isLoose: false);
    }
    final sorted = {
      for (final sort in orderBy)
        if (sort.trim().split(RegExp(r'\s+')) case [
          final column,
          final direction,
        ])
          // A sort by a column of a joined row is no help to an index of
          // this table.
          if (!_joins.containsKey(column.split('.').first))
            column: direction == 'desc',
    };
    if (filters.isEmpty && sorted.isEmpty) {
      for (final branches in _loose) {
        // A row that matches one branch is found by the index of that one,
        // so a branch without an index makes the others useless.
        final found = [
          for (final branch in branches) _needOf(branch, const {}, table),
        ];
        if (branches.any((branch) => branch.isEmpty)) continue;
        _needs.addAll(found.nonNulls);
      }
    } else if (_needOf(filters, sorted, table) case final need?) {
      _needs.add(need);
    }
    return _needs;
  }

  /// Puts [condition] where it belongs: into [filters] when it always
  /// applies, with the loose ones otherwise.
  void _condition(
    Condition condition,
    TableIR table,
    _Filters filters, {
    required bool isLoose,
  }) {
    switch (condition) {
      case Comparison(:final expression):
        final isOptional = expression
            .trim()
            .split(RegExp(r'\s+'))
            .skip(2)
            .any((value) => value.startsWith(r'$?'));
        if (isOptional && !isLoose) {
          final own = _Filters();
          _comparison(expression, table, own);
          if (!own.isEmpty) _loose.add([own]);
        } else {
          _comparison(expression, table, filters);
        }
      case ConditionGroup(isOr: false, :final conditions):
        for (final condition in conditions) {
          _condition(condition, table, filters, isLoose: isLoose);
        }
      case ConditionGroup(:final conditions):
        final branches = <_Filters>[];
        for (final condition in conditions) {
          final branch = _Filters();
          _condition(condition, table, branch, isLoose: true);
          branches.add(branch);
        }
        // A group inside a group is looked into for the searches alone.
        if (!isLoose) _loose.add(branches);
    }
  }

  void _comparison(String expression, TableIR table, _Filters filters) {
    final [path, operator, ...values] = expression.trim().split(
      RegExp(r'\s+'),
    );
    final dot = path.indexOf('.');
    final joined = dot > 0 ? _joins[path.substring(0, dot)] : null;
    if (joined != null) {
      // The joined rows are found by an index of their own table.
      final inner = _Filters();
      final joins = _joins;
      _joins = const {};
      _comparison(
        [path.substring(dot + 1), operator, ...values].join(' '),
        joined,
        inner,
      );
      _joins = joins;
      if (_needOf(inner, const {}, joined) case final need?) _needs.add(need);
      return;
    }
    if (dot > 0) {
      final related = table.columns
          .firstWhere((column) => column.key == path.substring(0, dot))
          .related!;
      final inner = _Filters();
      _comparison(
        [path.substring(dot + 1), operator, ...values].join(' '),
        related,
        inner,
      );
      if (inner.isEmpty) return;
      if (_needOf(inner, const {}, related) case final need?) _needs.add(need);
      filters.isByRelation = true;
      return;
    }
    switch (operator) {
      case 'search' || 'notSearch':
        _needs.add(
          _need(table, IndexSchema([path], type: IndexSchema.fulltext)),
        );
      case '==' || 'in' || 'isNull':
        filters.equal.add(path);
      case '>' || '>=' || '<' || '<=' || 'between':
        filters.ranges.add(path);
      // The others leave out a few rows or look inside the text: a database
      // reads every row for them, whatever the index.
    }
  }

  IndexNeed _need(
    TableIR table,
    IndexSchema ideal, {
    Set<String> equal = const {},
    String? range,
  }) => IndexNeed._(
    tableId: table.id,
    query: query,
    span: span,
    ideal: ideal,
    equal: equal,
    range: range,
  );

  /// The index that finds the rows matching [filters] in the order of
  /// [sorted], a column to whether it is descending. Null when there is
  /// nothing to make one for.
  ///
  /// First come the columns with one value each, then the ones the rows are
  /// sorted by: in such an index the rows lie next to each other, in order.
  /// A range takes the place of the sort when there is none.
  IndexNeed? _needOf(
    _Filters filters,
    Map<String, bool> sorted,
    TableIR table,
  ) {
    if (filters.isByRelation) return null;
    var room = _maxLength;
    bool fits(String column) {
      final length = _lengthOf(column, table);
      if (length == null || length > room) return false;
      room -= length;
      return true;
    }

    final equal = filters.equal.where(fits).toSet();
    final ranges = filters.ranges.difference(equal);
    final tail = <String, bool>{};
    for (final MapEntry(key: column, value: isDescending) in sorted.entries) {
      // Rows with one value of the column are in its order already.
      if (filters.equal.contains(column)) continue;
      if (!fits(column)) {
        // Half of an order is none.
        tail.clear();
        break;
      }
      tail[column] = isDescending;
    }
    final range = ranges
        .where((column) => !tail.containsKey(column))
        .where((column) => tail.isNotEmpty || fits(column))
        .firstOrNull;
    if (tail.isEmpty && range != null) tail[range] = false;
    if (equal.isEmpty && tail.isEmpty) return null;
    return _need(
      table,
      IndexSchema(
        [...equal, ...tail.keys],
        descending: {
          for (final MapEntry(key: column, value: isDescending) in tail.entries)
            if (isDescending) column,
        },
      ),
      equal: equal,
      range: range,
    );
  }

  /// The longest index the server takes, in characters, with tables shared
  /// between projects or not.
  static const _maxLength = 767;

  /// How much of [_maxLength] the column [key] takes, or null when the
  /// server takes it into no index.
  static int? _lengthOf(String key, TableIR table) {
    if (key == r'$id') return 255;
    final column = table.columns.where((c) => c.key == key).firstOrNull;
    if (column == null) return 1;
    if (column.isArray || column.kind == Kind.relation) return null;
    return switch (column.schema) {
      ColumnSchema(:final size?) when size > 0 => size,
      ColumnSchema(format: 'enum') => 255,
      ColumnSchema(format: 'email') => 254,
      ColumnSchema(format: 'ip') => 39,
      ColumnSchema(format: 'url') => 2000,
      ColumnSchema(type: 'text' || 'mediumtext' || 'longtext') => null,
      _ => 2,
    };
  }
}
