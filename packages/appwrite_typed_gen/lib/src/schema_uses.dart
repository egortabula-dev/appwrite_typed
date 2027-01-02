import 'package:appwrite_typed_gen/src/emit/buckets.dart';
import 'package:appwrite_typed_gen/src/emit/exceptions.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/indexes.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:source_span/source_span.dart';

/// What of a generated package works with a part of the schema.
enum UseKind {
  /// A named query of the spec.
  query,

  /// A named stream of the spec.
  stream,

  /// A named live list of the spec.
  liveQuery,

  /// An aggregate of the spec.
  aggregate,

  /// A model rows are read into.
  model,

  /// A method that writes rows or files, or asks for a file.
  method,

  /// A client as a whole.
  client,

  /// A method that takes the filters the application writes. What they name
  /// is not in the spec, so any column may be meant.
  filter,
}

/// One thing in a generated package a change of the schema reaches.
final class SchemaUse {
  /// Creates a [SchemaUse].
  const SchemaUse({
    required this.package,
    required this.kind,
    required this.name,
    this.parts = const {},
    this.span,
  });

  /// The name of the package.
  final String package;

  /// What it is.
  final UseKind kind;

  /// Its name: `posts.getRecent` of a query, `PostDocument` of a model,
  /// `createPost` of a method.
  final String name;

  /// The keys of the spec that name the column there, such as `orderBy`.
  final Set<String> parts;

  /// The place in the spec that makes it so.
  final SourceSpan? span;

  /// ``query `posts.getRecent` (where, orderBy)``.
  @override
  String toString() => [
    switch (kind) {
      UseKind.method => '`$name`',
      UseKind.filter => '`$name` with a filter of the application',
      UseKind.liveQuery => 'live query `$name`',
      _ => '${kind.name} `$name`',
    },
    if (parts.isNotEmpty) ' (${parts.join(', ')})',
  ].join();
}

/// How a package works with a column.
enum _Role {
  /// A model has a field for it, or the result of an aggregate does.
  holds,

  /// A payload or a method writes it.
  writes,

  /// The spec names it in a filter, a sort order, a join or a sum.
  names,

  /// The application may name it in a filter of its own.
  filters,
}

/// What the packages of a spec do with every part of the schema.
///
/// It is read from the packages as they are generated, by the current spec:
/// a build of the application made from an older one may use more.
final class SchemaUses {
  SchemaUses._();

  /// Reads what the packages of [project] use of [snapshot], the one they
  /// are generated from.
  factory SchemaUses.of(ProjectSpec project, Snapshot snapshot) {
    final uses = SchemaUses._();
    for (final (name, spec) in _packagesOf(project)) {
      try {
        _PackageReader(uses, name, spec(), snapshot).read();
      } on GenerationException catch (error) {
        uses.unknown[name] = error;
      }
    }
    return uses;
  }

  /// The packages that do not fit the snapshot, with the reason. What they
  /// use is not known, so nothing is called harmless because of the others.
  final Map<String, GenerationException> unknown = {};

  final _columns = <(String, String), List<(_Role, SchemaUse)>>{};
  final _creators = <String, List<SchemaUse>>{};
  final _tables = <String, List<SchemaUse>>{};
  final _needs = <(IndexNeed, SchemaUse)>[];
  final _buckets = <String, List<(String, SchemaUse)>>{};
  final _vectors = <String, List<SchemaUse>>{};

  /// What has the table [id].
  List<SchemaUse> ofTable(String id) => _merged(_tables[id] ?? const []);

  /// What works with the column [key] of the table [tableId].
  List<SchemaUse> ofColumn(String tableId, String key) =>
      _inRoles(tableId, key, _Role.values);

  /// What creates rows of the table [tableId]: the server refuses each of
  /// them once it requires a column they do not send. Rows that are there
  /// already can still be updated.
  List<SchemaUse> ofCreating(String tableId) =>
      _merged(_creators[tableId] ?? const []);

  /// What the change of [property] of the column [key] of the table
  /// [tableId] to [now] reaches.
  ///
  /// A limit is checked when a value is written: rows that do not keep to a
  /// new one are still found by a filter, read, and updated in their other
  /// columns. Checked on a server of 2.8.2.
  List<SchemaUse> ofProperty(
    String tableId,
    String key,
    String property,
    Object? now,
  ) => switch ((property, now)) {
    ('required', true) => _merged([
      ...ofCreating(tableId),
      ..._inRoles(tableId, key, const [_Role.writes]),
    ]),
    // Rows may now have no value where the model has a field that cannot be
    // empty.
    ('required' || 'default', _) => _inRoles(tableId, key, const [_Role.holds]),
    ('size' || 'min' || 'max', _) || ('elements', List<Object?>()) => _inRoles(
      tableId,
      key,
      const [_Role.writes],
    ),
    _ => ofColumn(tableId, key),
  };

  /// What [index] of the table [tableId] was for, and no index of [server],
  /// the table as it is now, does.
  List<SchemaUse> ofIndex(
    String tableId,
    IndexSchema index,
    TableSchema server,
  ) => _merged([
    for (final (need, use) in _needs)
      if (need.tableId == tableId &&
          need.isServedBy(index) &&
          !need.isMetBy(server))
        use,
    // The application may search by any text column of a list.
    if (index.type == IndexSchema.fulltext &&
        index.columns.length == 1 &&
        !server.isSearchable(index.columns.single))
      ..._inRoles(tableId, index.columns.single, const [_Role.filters]),
  ]);

  /// What works with the bucket [id], or with [property] of it.
  List<SchemaUse> ofBucket(String id, [String? property]) {
    final operations = switch (property) {
      'maximumFileSize' || 'allowedFileExtensions' => const {'upload'},
      'transformations' => const {'preview'},
      _ => const {'client'},
    };
    return _merged([
      for (final (operation, use)
          in _buckets[id] ?? const <(String, SchemaUse)>[])
        if (operations.contains(operation)) use,
    ]);
  }

  /// What works with the collection of VectorsDB at [path].
  List<SchemaUse> ofVectors(String path) => _merged(_vectors[path] ?? const []);

  List<SchemaUse> _inRoles(String tableId, String key, List<_Role> roles) =>
      _merged([
        for (final (role, use)
            in _columns[(tableId, key)] ?? const <(_Role, SchemaUse)>[])
          if (roles.contains(role)) use,
      ]);

  /// [uses] with each thing named once, in the order of [UseKind].
  static List<SchemaUse> _merged(List<SchemaUse> uses) {
    final found = <(String, UseKind, String), SchemaUse>{};
    for (final use in uses) {
      final id = (use.package, use.kind, use.name);
      final known = found[id];
      found[id] = known == null
          ? use
          : SchemaUse(
              package: use.package,
              kind: use.kind,
              name: use.name,
              parts: {...known.parts, ...use.parts},
              span: known.span ?? use.span,
            );
    }
    return [
      for (final kind in UseKind.values)
        ...found.values.where((use) => use.kind == kind),
    ];
  }
}

/// Every package whose code works with the schema, by name: the clients, and
/// what each function uses. Describing one of the latter can fail.
List<(String, Spec Function())> _packagesOf(ProjectSpec project) => [
  for (final package in project.packages) (package.packageName, () => package),
  for (final (owner, function) in project.functionOwners)
    if (function.package case final package?
        when function.uses.isNotEmpty || function.usedBuckets.isNotEmpty)
      (
        package.name,
        () => Spec.ofUses(owner, function, project.generatedDatabase ?? ''),
      ),
];

/// What stops the packages of [project] from being generated from [after]
/// that does not stop them with [before]: each with the package it is in.
List<(String, Problem)> newGenerationProblems(
  ProjectSpec project, {
  required Snapshot before,
  required Snapshot after,
}) {
  List<Problem> problemsOf(Spec Function() spec, Snapshot snapshot) {
    try {
      generate(spec(), snapshot);
      return const [];
    } on GenerationException catch (error) {
      return error.problems;
    }
  }

  final found = <(String, Problem)>[];
  for (final (name, spec) in _packagesOf(project)) {
    final problems = problemsOf(spec, after);
    if (problems.isEmpty) continue;
    final known = {
      for (final problem in problemsOf(spec, before)) problem.message,
    };
    for (final problem in problems) {
      if (!known.contains(problem.message)) found.add((name, problem));
    }
  }
  return found;
}

/// Reads what one package uses.
final class _PackageReader {
  _PackageReader(this.uses, this.package, this.spec, this.snapshot);

  final SchemaUses uses;
  final String package;
  final Spec spec;
  final Snapshot snapshot;

  SchemaUse _use(
    UseKind kind,
    String name, {
    SourceSpan? span,
    String? part,
  }) => SchemaUse(
    package: package,
    kind: kind,
    name: name,
    parts: {?part},
    span: span,
  );

  void _add(TableIR table, String key, _Role role, SchemaUse use) =>
      uses._columns.putIfAbsent((table.id, key), () => []).add((role, use));

  void read() {
    final tables = resolve(spec, snapshot);
    for (final table in tables) {
      _table(table);
      _models(table);
      if (!table.spec.hasClient) continue;
      _writes(table);
      _filters(table);
      for (final query in table.spec.queries) {
        _query(query, table);
      }
      for (final query in table.spec.liveQueries) {
        _query(query, table, kind: UseKind.liveQuery);
      }
      for (final stream in table.spec.streams) {
        final use = _use(
          UseKind.stream,
          '${table.id}.${stream.name}',
          span: stream.span,
          part: 'where',
        );
        _conditions(stream.where, table, use);
      }
      for (final aggregate in table.spec.aggregates) {
        _aggregate(aggregate, table);
      }
    }
    spec.buckets.forEach(_bucket);
    for (final collection in spec.vectors) {
      uses._vectors
          .putIfAbsent('${collection.database}/${collection.id}', () => [])
          .add(
            _use(
              UseKind.client,
              '${pascal(collection.id)}Client',
              span: collection.span,
            ),
          );
    }
  }

  void _table(TableIR table) {
    final span = table.spec.span;
    uses._tables
        .putIfAbsent(table.id, () => [])
        .add(
          table.spec.hasClient
              ? _use(UseKind.client, table.client, span: span)
              : _use(UseKind.model, table.rowType, span: span),
        );
    if (table.spec.where.isNotEmpty) {
      _conditions(
        table.spec.where,
        table,
        _use(UseKind.client, table.client, span: span, part: 'where'),
      );
    }
  }

  /// The columns the models of [table] have fields for, with those of the
  /// related rows they load.
  void _models(TableIR table) {
    for (final view in table.views) {
      if (view == table.view && !table.hasDocument) continue;
      final query = table.spec.queries
          .where((query) => query.model != null && table.viewOf(query) == view)
          .firstOrNull;
      _view(
        view,
        query == null ? table.spec.columns : query.columns,
        query?.span ?? table.spec.span,
      );
    }
  }

  void _view(ViewIR view, List<SpecText>? columns, SourceSpan? span) {
    for (final column in view.readColumns) {
      final listed = columns
          ?.where((name) => name.value == column.key)
          .firstOrNull;
      final load = column.kind == Kind.relation ? view.loadOf(column) : null;
      _add(
        view.table,
        column.key,
        _Role.holds,
        _use(
          UseKind.model,
          view.name,
          span: load?.spec?.span ?? listed?.span ?? span,
        ),
      );
      if (load?.spec case final own? when own.hasOptions) {
        final related = column.related!;
        final at = own.span ?? span;
        _conditions(
          own.where,
          related,
          _use(UseKind.model, view.name, span: at, part: 'where'),
        );
        _sorts(
          own.orderBy,
          related,
          _use(UseKind.model, view.name, span: at, part: 'orderBy'),
        );
      }
      if (load?.view case final inner?) {
        _view(inner, load!.spec?.columns, load.spec?.span ?? span);
      }
    }
  }

  void _writes(TableIR table) {
    final span = table.spec.span;
    SchemaUse method(Operation operation) =>
        _use(UseKind.method, operation.method(table), span: span);
    for (final operation in Operation.of(table)) {
      final use = method(operation);
      switch (operation) {
        case Operation.create ||
            Operation.createRows ||
            Operation.upsert ||
            Operation.upsertRows:
          _creates(table, use);
          // The rows of `createWith` go with the row of the table.
          for (final relation in table.newRowColumns) {
            _creates(relation.related!, use);
          }
        case Operation.update || Operation.updateRows:
          _payload(table, use);
        case Operation.increment || Operation.decrement:
          for (final column in table.columns) {
            if (!column.isArray &&
                const [Kind.integer, Kind.float].contains(column.kind)) {
              _add(table, column.key, _Role.writes, use);
            }
          }
        case _:
          break;
      }
    }
  }

  void _creates(TableIR table, SchemaUse use) {
    uses._creators.putIfAbsent(table.id, () => []).add(use);
    _payload(table, use);
  }

  void _payload(TableIR table, SchemaUse use) {
    for (final column in table.writeColumns) {
      _add(table, column.key, _Role.writes, use);
    }
  }

  /// The methods the application gives filters of its own: those may name
  /// every column of the table, listed in the spec or not, and of the tables
  /// it is related to.
  void _filters(TableIR table) {
    final operations = table.spec.operations;
    void all(
      TableIR reached,
      SchemaUse use,
      Set<String> seen, {
      bool isDeep = true,
    }) {
      if (!seen.add(reached.id)) return;
      for (final column in reached.columns) {
        _add(reached, column.key, _Role.filters, use);
        if (column.related case final related? when isDeep) {
          all(related, use, seen);
        }
      }
    }

    for (final (operation, method) in [
      (Operation.list.key, Operation.list.method(table)),
      (Operation.updateRows.key, Operation.updateRows.method(table)),
      (Operation.deleteRows.key, Operation.deleteRows.method(table)),
      if (table.spec.row == null) ('watch', 'watch${table.plural}'),
      ('live', 'live${table.plural}'),
    ]) {
      if (!operations.contains(operation)) continue;
      all(
        table,
        _use(UseKind.filter, method, span: table.spec.span),
        {},
        // An event carries no related rows.
        isDeep: !const ['watch', 'live'].contains(operation),
      );
    }
  }

  void _query(
    QuerySpec query,
    TableIR table, {
    UseKind kind = UseKind.query,
  }) {
    final name = '${table.id}.${query.name}';
    SchemaUse use([String? part, SourceSpan? span]) =>
        _use(kind, name, span: span ?? query.span, part: part);
    final joins = _joins(query.joins, table, use);
    _conditions(query.where, table, use('where'), joins);
    _sorts(query.orderBy, table, use('orderBy'), joins);
    for (final key in query.by) {
      _path(key.value, table, use('by', key.span), joins);
    }
    if (query.orCreate) _creates(table, use());
    for (final need in needsOfQuery(query, table)) {
      uses._needs.add((need, use(null, need.span)));
    }
  }

  void _aggregate(AggregateSpec aggregate, TableIR table) {
    final name = '${table.id}.${aggregate.name}';
    SchemaUse use([String? part, SourceSpan? span]) =>
        _use(UseKind.aggregate, name, span: span ?? aggregate.span, part: part);
    final joins = _joins(aggregate.joins, table, use);
    _conditions(aggregate.where, table, use('where'), joins);
    for (final key in aggregate.groupBy) {
      _path(key.value, table, use('groupBy', key.span), joins);
      _path(
        key.value,
        table,
        use('groupBy', key.span),
        joins,
        role: _Role.holds,
      );
    }
    for (final value in aggregate.select.values) {
      final key = RegExp(r'\((.+)\)').firstMatch(value.value)?.group(1)?.trim();
      if (key == null || key == '*') continue;
      _path(key, table, use('select', value.span), joins);
    }
    for (final need in needsOfAggregate(aggregate, table)) {
      uses._needs.add((need, use(null, need.span)));
    }
  }

  /// The tables [joins] join to [table], by alias.
  Map<String, TableIR> _joins(
    List<JoinSpec> joins,
    TableIR table,
    SchemaUse Function([String? part, SourceSpan? span]) use,
  ) {
    final found = <String, TableIR>{};
    for (final join in joins) {
      final joined = table.peers[join.table.value];
      if (joined == null) {
        throw GenerationException(
          'Table `${join.table}` is not in the spec of `$package`.',
          span: join.table.span,
        );
      }
      for (final (left, right) in join.on) {
        _path(left.value, table, use('joins', left.span), found);
        _path(right.value, joined, use('joins', right.span), const {});
      }
      found[join.alias] = joined;
    }
    return found;
  }

  void _conditions(
    List<Condition> conditions,
    TableIR table,
    SchemaUse use, [
    Map<String, TableIR> joins = const {},
  ]) {
    for (final condition in conditions) {
      switch (condition) {
        case ConditionGroup(:final conditions):
          _conditions(conditions, table, use, joins);
        case Comparison(:final expression, :final span):
          _path(
            expression.trim().split(RegExp(r'\s+')).first,
            table,
            _at(use, span),
            joins,
          );
      }
    }
  }

  void _sorts(
    List<SpecText> sorts,
    TableIR table,
    SchemaUse use, [
    Map<String, TableIR> joins = const {},
  ]) {
    for (final sort in sorts) {
      final words = sort.value.trim().split(RegExp(r'\s+'));
      // `random` alone is no column.
      if (words.length < 2) continue;
      _path(words.first, table, _at(use, sort.span), joins);
    }
  }

  SchemaUse _at(SchemaUse use, SourceSpan? span) => span == null
      ? use
      : SchemaUse(
          package: use.package,
          kind: use.kind,
          name: use.name,
          parts: use.parts,
          span: span,
        );

  /// Every column [path] goes through: `author.name` is the relationship of
  /// [table] and the column of the related one, or a column of the table
  /// joined as `author`.
  void _path(
    String path,
    TableIR table,
    SchemaUse use,
    Map<String, TableIR> joins, {
    _Role role = _Role.names,
  }) {
    if (path.startsWith(r'$')) return;
    final dot = path.indexOf('.');
    final head = dot < 0 ? path : path.substring(0, dot);
    final rest = dot < 0 ? null : path.substring(dot + 1);
    if (rest != null && joins[head] != null) {
      _path(rest, joins[head]!, use, const {}, role: role);
      return;
    }
    final column = table.columns.where((c) => c.key == head).firstOrNull;
    if (column == null) {
      throw GenerationException(
        'Table `${table.id}` has no column `$head`.',
        span: use.span,
      );
    }
    _add(table, head, role, use);
    if (rest == null) return;
    if (column.related case final related?) {
      _path(rest, related, use, const {}, role: role);
    }
  }

  void _bucket(BucketSpec spec) {
    final bucket = BucketIR(
      spec: spec,
      schema: snapshot.bucket(spec.id, at: spec.span),
    );
    final found = uses._buckets.putIfAbsent(spec.id, () => [])
      ..add((
        'client',
        _use(UseKind.client, bucket.client, span: spec.span),
      ));
    SchemaUse method(String name) =>
        _use(UseKind.method, name, span: spec.span);
    if (bucket.has('upload')) {
      found.add(('upload', method('upload${bucket.model}')));
    }
    if (bucket.has('preview')) {
      found.add(('preview', method('preview${bucket.model}')));
    }
    if (bucket.schema.hasTransformations) {
      found.add(('preview', method('${bucket.client}.previewUrl')));
    }
  }
}
