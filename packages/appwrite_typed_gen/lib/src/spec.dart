import 'dart:convert';

import 'package:appwrite_typed_gen/src/delivery.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/function_spec.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/own_enum_spec.dart';
import 'package:appwrite_typed_gen/src/schema_spec.dart';
import 'package:appwrite_typed_gen/src/settings_spec.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:appwrite_typed_gen/src/struct_spec.dart';
import 'package:appwrite_typed_gen/src/taken_names.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:source_span/source_span.dart';

export 'package:appwrite_typed_gen/src/function_spec.dart';
export 'package:appwrite_typed_gen/src/spec_reader.dart' show SpecText;
export 'package:appwrite_typed_gen/src/struct_spec.dart';

/// One entry of a `where` list.
sealed class Condition {
  const Condition();

  /// Reads one entry of the `where` list of [at].
  factory Condition.read(SpecNode node, String at) {
    if (node is! SpecMap) return Comparison(node.name(), node.span);
    final entries = node.entries();
    final nested = entries.length == 1 ? entries.single.$2 : null;
    final key = entries.length == 1 ? entries.single.$1.value : '';
    if ((key != 'or' && key != 'and') || nested is! SpecList) {
      node.fail(
        '$at: a filter is `<column> <operator> <value>`, or a group: `or:` '
        'or `and:` with a list of filters under it.',
      );
    }
    final items = nested.items;
    if (items.length < 2) {
      nested.fail('$at: a group under `$key` needs at least two filters.');
    }
    return ConditionGroup(
      isOr: key == 'or',
      conditions: [for (final item in items) Condition.read(item, at)],
    );
  }

  /// The condition in words, for a doc comment.
  String get label => switch (this) {
    Comparison(:final expression) => '`$expression`',
    ConditionGroup(:final isOr, :final conditions) =>
      '(${conditions.map((c) => c.label).join(isOr ? ' or ' : ' and ')})',
  };
}

/// A filter on one column: `<column> <operator> <value>`.
final class Comparison extends Condition {
  /// Creates a [Comparison].
  const Comparison(this.expression, [this.span]);

  /// The filter as written in the spec.
  final String expression;

  /// Where the filter is in the spec file.
  final SourceSpan? span;
}

/// Filters joined by `or` or by `and`.
final class ConditionGroup extends Condition {
  /// Creates a [ConditionGroup].
  const ConditionGroup({required this.isOr, required this.conditions});

  /// Whether one matching filter is enough; otherwise all must match.
  final bool isOr;

  /// The filters of the group.
  final List<Condition> conditions;
}

/// A named query declared in the spec.
class QuerySpec {
  /// Creates a [QuerySpec].
  const QuerySpec({
    required this.name,
    required this.doc,
    required this.where,
    required this.orderBy,
    this.model,
    this.columns,
    this.relations = const {},
    this.byId = false,
    this.by = const [],
    this.orCreate = false,
    this.limit,
    this.pageSize,
    this.joins = const [],
    this.span,
  });

  /// The method name.
  final String name;

  /// The tables joined to the rows read, in order.
  final List<JoinSpec> joins;

  /// Where the query is declared in the spec file.
  final SourceSpan? span;

  /// The doc comment of the method.
  final String doc;

  /// Filters, all of which must hold.
  final List<Condition> where;

  /// Sort expressions.
  final List<SpecText> orderBy;

  /// The name of the model of the query's own shape of a row, without the
  /// `Document` suffix. Null when the query returns the row model of the
  /// table.
  final String? model;

  /// The keys of the columns of the query's own shape, or null for every
  /// column.
  final List<SpecText>? columns;

  /// How the query's own shape loads relationships, by column key.
  final Map<String, RelationLoad> relations;

  /// Whether the query reads one row by its id, in its own shape, instead of
  /// a page of rows.
  final bool byId;

  /// The keys of the columns the query finds one row by, or empty when it
  /// reads otherwise. A unique index is on exactly these columns.
  final List<SpecText> by;

  /// Whether the query creates the row when there is none with the values of
  /// [by], or with the id when it reads by that.
  final bool orCreate;

  /// Whether the query reads the one row with the values of [by], and nothing
  /// more.
  bool get isUnique => by.isNotEmpty && !orCreate;

  /// What the `limit` parameter of the method is unless the caller gives
  /// one, or null for the default of every list method.
  final int? limit;

  /// How many rows a query that reads every row asks for at a time, or
  /// null when the query reads a page.
  final int? pageSize;

  /// Whether the query reads every row, over all the pages, as one list
  /// that is whole or fails.
  bool get isAll => pageSize != null;
}

/// Whether a join keeps the rows without a matching row.
enum JoinSpecKind {
  /// Only the rows with a matching row in the joined table.
  inner,

  /// Every row; the joined columns are empty where no row matched.
  left,
}

/// Another table joined to a query or an aggregate under an alias.
class JoinSpec {
  /// Creates a [JoinSpec].
  const JoinSpec({
    required this.alias,
    required this.table,
    required this.on,
    this.kind = JoinSpecKind.inner,
    this.span,
  });

  /// The name the columns of the joined row go under, `<alias>.<key>`.
  final String alias;

  /// The id of the joined table.
  final SpecText table;

  /// The pairs of columns that must be equal: a column of the row read (or
  /// `<alias>.<key>` of a join before this one) and a column of [table].
  final List<(SpecText, SpecText)> on;

  /// Whether rows without a matching row are kept.
  final JoinSpecKind kind;

  /// Where the join is declared in the spec file.
  final SourceSpan? span;
}

/// An aggregate query declared in the spec: counts, sums and the like over
/// the rows of a table, optionally by group.
class AggregateSpec {
  /// Creates an [AggregateSpec].
  const AggregateSpec({
    required this.name,
    required this.doc,
    required this.model,
    required this.select,
    required this.where,
    required this.groupBy,
    required this.having,
    required this.orderBy,
    this.joins = const [],
    this.span,
  });

  /// The method name.
  final String name;

  /// The tables joined to the rows computed over, in order.
  final List<JoinSpec> joins;

  /// Where the aggregate is declared in the spec file.
  final SourceSpan? span;

  /// The doc comment of the method.
  final String doc;

  /// The name of the class that holds one result.
  final String model;

  /// What to compute: the name of each result to its function, such as
  /// `averageAge` to `avg(age)`.
  final Map<String, SpecText> select;

  /// Filters that pick the rows to compute over.
  final List<Condition> where;

  /// The keys of the columns to group the rows by.
  final List<SpecText> groupBy;

  /// Conditions on the results that pick the groups to return.
  final List<SpecText> having;

  /// Sort expressions over the results and the grouped columns.
  final List<SpecText> orderBy;
}

/// How much of the related row a read loads through a relationship.
enum RelationLoadMode {
  /// Nothing: the model has no field for the relationship.
  none,

  /// The id of the related row only.
  id,

  /// The columns listed in the spec.
  columns,

  /// The whole related row.
  all,
}

/// The loading of one relationship, as declared in the spec.
class RelationLoad {
  /// Creates a [RelationLoad].
  const RelationLoad(
    this.mode, {
    this.columns = const [],
    this.relations = const {},
    this.where = const [],
    this.orderBy = const [],
    this.limit,
    this.span,
  });

  /// How much is loaded.
  final RelationLoadMode mode;

  /// The keys of the columns to load, for [RelationLoadMode.columns].
  final List<SpecText> columns;

  /// How the relationships of the related row are loaded, for
  /// [RelationLoadMode.columns]: only those listed are.
  final Map<String, RelationLoad> relations;

  /// The filters the related rows are to match.
  final List<Condition> where;

  /// How the related rows are sorted, as `_orderBy` of a query reads it.
  final List<SpecText> orderBy;

  /// How many related rows are loaded at most.
  final int? limit;

  /// Whether the spec narrows which related rows are loaded.
  bool get hasOptions =>
      where.isNotEmpty || orderBy.isNotEmpty || limit != null;

  /// Where the relationship is configured in the spec file.
  final SourceSpan? span;
}

/// The row permissions the client gives to every row it creates.
///
/// Either one of the ready-made sets of the runtime package, named in the
/// spec, or a description of the spec's own: who reads, updates and deletes.
class PermissionPolicy {
  /// One of the ready-made sets, by its name.
  factory PermissionPolicy.preset(String owner, SpecText name) {
    const sets = {
      'private': ['ownerId'],
      'publicRead': ['ownerId'],
      'usersRead': ['ownerId'],
      'teamRead': ['ownerId', 'teamId'],
      'team': ['teamId'],
      'readOnly': <String>[],
    };
    final parameters = sets[name.value];
    if (parameters == null) {
      throw GenerationException(
        '$owner: `permissions: $name` is not known. Known sets: '
        '${sets.keys.join(', ')}. For anything else describe the permissions '
        'as `read`, `update` and `delete` lists.',
        span: name.span,
        hint: didYouMean(name.value, sets.keys),
      );
    }
    final arguments = parameters.map((p) => '$p: $p').join(', ');
    return PermissionPolicy._(
      label: name.value,
      types: {
        for (final parameter in parameters)
          parameter: parameter == 'teamId' ? 'TeamId' : 'String',
      },
      expression: 'RowPermissions.$name($arguments)',
    );
  }

  /// A description of the spec's own: lists of roles by action.
  factory PermissionPolicy.custom(String owner, SpecMap yaml) {
    final at = '$owner, `permissions`';
    const actions = {
      'read': ['read'],
      'update': ['update'],
      'delete': ['delete'],
      'write': ['update', 'delete'],
    };
    final types = <String, String>{};
    final teamRoles = <SpecText>[];
    final grants = <String>[];
    for (final (action, roles) in yaml.entries()) {
      if (action.value == 'create') {
        throw GenerationException(
          '$at: a row cannot carry a `create` permission. Who may create '
          'rows is a permission of the table, set in the console.',
          span: action.span,
        );
      }
      final expanded = actions[action.value];
      if (expanded == null) {
        throw GenerationException(
          '$at: unknown action `$action`. Known actions: '
          '${actions.keys.join(', ')}.',
          span: action.span,
          hint: didYouMean(action.value, actions.keys),
        );
      }
      if (roles is! SpecList || roles.isEmpty) {
        roles.fail('$at: `$action` must be a non-empty list of roles.');
      }
      for (final role in roles.items) {
        if (role is! SpecScalar || role.value is! String) {
          role.fail(
            '$at, `$action`: a role must be plain text such as '
            r'`user:$peerId`, without a space after the colon. '
            'YAML read it as something else.',
          );
        }
        final expression = _role(
          At('$at, `$action`', role.span),
          role.text(),
          types,
          teamRoles,
        );
        for (final permission in expanded) {
          final grant = 'Permission.$permission($expression)';
          if (!grants.contains(grant)) grants.add(grant);
        }
      }
    }
    if (grants.isEmpty) {
      yaml.fail('$at: the description grants nothing.');
    }
    return PermissionPolicy._(
      label: 'custom',
      types: types,
      teamRoles: teamRoles,
      expression: '[${grants.map((grant) => '$grant,').join()}]',
    );
  }
  const PermissionPolicy._({
    required this.label,
    required this.types,
    required this.expression,
    this.teamRoles = const [],
  });

  /// Reads `permissions` of the table or the bucket [owner]: the name of a
  /// ready-made set, or a description of the spec's own.
  static PermissionPolicy? read(String owner, SpecNode? node) => switch (node) {
    null => null,
    final SpecMap description => PermissionPolicy.custom(
      owner,
      description,
    ),
    final SpecScalar name => PermissionPolicy.preset(
      owner,
      name.located(),
    ),
    SpecList() => node.fail(
      '$owner: `permissions` is the name of a ready-made set, or `read`, '
      '`update` and `delete` lists of roles.',
    ),
  };

  /// The name of the ready-made set, or `custom`.
  final String label;

  /// The names of the values the caller must pass to a create or an upsert,
  /// in order: ids of users, teams and members the permissions depend on.
  List<String> get parameters => types.keys.toList();

  /// The Dart type of each of [parameters], in their order: `TeamId` for the
  /// id of a team, `MembershipId` for that of a membership, `String` for
  /// anything else.
  final Map<String, String> types;

  /// The roles in a team the description names as they are, such as `agent`
  /// in `team:support/agent`. The roles a `teams` section declares are
  /// checked against them.
  final List<SpecText> teamRoles;

  /// The Dart expression that builds the list of permissions from
  /// [parameters].
  final String expression;

  static const _reserved = {'payload', 'permissions', 'transactionId'};

  /// Turns one role of the spec into the `Role` expression of the SDK,
  /// collecting the parameters it mentions.
  static String _role(
    At at,
    String role,
    Map<String, String> types,
    List<SpecText> teamRoles,
  ) {
    GenerationException unknown() => GenerationException(
      '$at: cannot read the role `$role`. Known roles: any, guests, users, '
      'users/verified, users/unverified, owner, user:<id>, '
      'user:<id>/verified, team:<id>, team:<id>/<role>, member:<id>, '
      r'label:<name>. An id is a literal or a $parameter of the method.',
      span: at.span,
    );

    // A value is a literal, or `$name`: a parameter of the generated method.
    // The id of a team and of a membership have types of their own.
    String value(String raw, {String type = 'String'}) {
      if (!raw.startsWith(r'$')) {
        if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(raw)) throw unknown();
        return literal(raw);
      }
      final name = raw.substring(1);
      if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name)) {
        throw GenerationException(
          '$at: `$raw` is not a parameter name. Use lowerCamelCase, for '
          r'example $courierId.',
          span: at.span,
        );
      }
      if (_reserved.contains(name)) {
        throw GenerationException(
          '$at: the parameter `$raw` would clash with a parameter the method '
          'already has. Choose another name.',
          span: at.span,
        );
      }
      final known = types.putIfAbsent(name, () => type);
      if (known != type) {
        throw GenerationException(
          '$at: `$raw` is used as a $known and as a $type. A parameter is '
          'one kind of id: give each its own name.',
          span: at.span,
        );
      }
      return type == 'String' ? name : '$name.value';
    }

    String inTeam(String raw) {
      if (!raw.startsWith(r'$')) teamRoles.add(SpecText(raw, at.span));
      return value(raw);
    }

    String status(String raw) {
      if (raw != 'verified' && raw != 'unverified') throw unknown();
      return literal(raw);
    }

    final slash = role.indexOf('/');
    final head = slash < 0 ? role : role.substring(0, slash);
    final tail = slash < 0 ? null : role.substring(slash + 1);
    final colon = head.indexOf(':');
    final kind = colon < 0 ? head : head.substring(0, colon);
    final id = colon < 0 ? null : head.substring(colon + 1);
    if (id != null && id.isEmpty) throw unknown();
    return switch ((kind, id, tail)) {
      ('any', null, null) => 'Role.any()',
      ('guests', null, null) => 'Role.guests()',
      ('users', null, null) => 'Role.users()',
      ('users', null, final String s) => 'Role.users(${status(s)})',
      ('owner', null, null) => 'Role.user(${value(r'$ownerId')})',
      ('user', final String id, null) => 'Role.user(${value(id)})',
      ('user', final String id, final String s) =>
        'Role.user(${value(id)}, ${status(s)})',
      ('team', final String id, null) =>
        'Role.team(${value(id, type: 'TeamId')})',
      ('team', final String id, final String teamRole) =>
        'Role.team(${value(id, type: 'TeamId')}, ${inTeam(teamRole)})',
      ('member', final String id, null) =>
        'Role.member(${value(id, type: 'MembershipId')})',
      ('label', final String name, null) => 'Role.label(${value(name)})',
      _ => throw unknown(),
    };
  }
}

/// What to generate for one table.
class TableSpec {
  /// Creates a [TableSpec].
  const TableSpec({
    required this.id,
    required this.model,
    required this.plural,
    required this.operations,
    required this.columns,
    required this.relations,
    required this.queries,
    this.permissions,
    this.where = const [],
    this.aggregates = const [],
    this.streams = const [],
    this.liveQueries = const [],
    this.files = const {},
    this.json = const {},
    this.conversions = const {},
    this.enums = const {},
    this.createWith = const [],
    this.inherited = const {},
    this.row,
    this.span,
  });

  /// The id of the one row the table holds (`row`), or null for a table of
  /// many rows. The methods of the client take it as the default id, and
  /// the model keeps the name of the table as it is.
  final String? row;

  /// Where the table is declared in the spec file.
  final SourceSpan? span;

  /// The names of the operations a client can offer.
  static const List<String> allOperations = [
    'get',
    'list',
    'create',
    'update',
    'upsert',
    'increment',
    'decrement',
    'delete',
    'watch',
    'live',
    'operators',
    ...serverOperations,
  ];

  /// The operations that need an API key: only a package with
  /// `target: server` offers them, and never by default.
  static const List<String> serverOperations = [
    ...bulkOperations,
    'permissions',
  ];

  /// The operations on many rows in one request. They need an API key, so
  /// only a package with `target: server` offers them, and never by default.
  static const bulkOperations = [
    'createRows',
    'upsertRows',
    'updateRows',
    'deleteRows',
  ];

  /// The operations of a client whose spec does not list them.
  static const defaultOperations = [
    'get',
    'list',
    'create',
    'update',
    'delete',
  ];

  /// The operations of a table of one row ([row]) that names none.
  static const defaultRowOperations = ['get', 'update'];

  /// The table id on the server.
  final String id;

  /// The singular name classes are built from, such as `Order`.
  final String? model;

  /// The plural name, such as `Orders`.
  final String? plural;

  /// The operations the client offers, a subset of [allOperations].
  ///
  /// Empty when only the models are generated.
  final Set<String> operations;

  /// The keys of the columns this package works with, or null for all of
  /// them. The row model holds only these, the read methods ask the server
  /// only for these, and the write payloads set only these.
  final List<SpecText>? columns;

  /// How relationships are loaded, by column key. A relationship that is not
  /// listed loads its default: the id for one related row, nothing for many.
  final Map<String, RelationLoad> relations;

  /// The filters every read of the client keeps to, all of which must hold.
  /// Empty when the client reads every row.
  final List<Condition> where;

  /// The permissions the client gives to every row it creates, or null when
  /// the caller passes them with each call.
  final PermissionPolicy? permissions;

  /// The aggregate queries of the client.
  final List<AggregateSpec> aggregates;

  /// The columns that hold the id of a file, column key to bucket id. The
  /// place of the bucket id is the place of the entry.
  final Map<String, SpecText> files;

  /// The text columns that hold JSON, column key to what the JSON is.
  final Map<String, JsonSpec> json;

  /// The columns read as another Dart type than their server type gives,
  /// column key to that type: the `convert` key.
  final Map<String, ConversionSpec> conversions;

  /// The enums of the application the enum columns are read as, by column
  /// key: the `enums` key.
  final Map<String, OwnEnumSpec> enums;

  /// The keys of [files], [json] and [conversions] that come from the
  /// `schema` of the spec and not from the package. Such a column may not be
  /// on the server yet, and is then left out.
  final Set<String> inherited;

  /// This table with what [declared], the same table of the `schema`, says
  /// of its columns.
  ///
  /// [buckets] are the ids of the buckets of the package: a column with the
  /// ids of the files of another one stays plain text there. What the package
  /// says too is told in [problems] when it is something else, and in
  /// [notes] when it is the same.
  TableSpec inherit(
    DeclaredTable? declared, {
    required Set<String> buckets,
    required Problems problems,
    required List<Problem> notes,
  }) {
    if (declared == null) return this;
    final inherited = <String>{};
    final files = {...this.files};
    final json = {...this.json};
    final conversions = {...this.conversions};
    void tell(
      String section,
      DeclaredColumn column,
      SourceSpan? here, {
      required bool isSame,
    }) {
      final place = switch (column.span) {
        final span? =>
          ' (line ${span.start.line + 1}'
              '${span.sourceUrl == here?.sourceUrl ? '' : ' of '
                        '${p.basename('${span.sourceUrl}')}'})',
        null => '',
      };
      final at = 'Table `$id`, `$section`, column `${column.key}`';
      if (isSame) {
        notes.add(
          Problem(
            '$at: the schema says the same$place. It can be removed here.',
            span: here,
          ),
        );
      } else {
        problems.add(
          Problem(
            '$at: the schema says something else of the column$place. What a '
            'column holds is the same for every package: keep it in the '
            'schema alone.',
            span: here,
          ),
        );
      }
    }

    for (final column in declared.columns) {
      final key = column.key;
      final own = [
        if (files[key] case final file?)
          ('files', file.span, file.value == column.file?.value),
        if (json[key] case final own?)
          (
            'json',
            own.span,
            own.type == column.json?.type && own.isList == column.json?.isList,
          ),
        if (conversions[key] case final own?)
          (
            'convert',
            own.span,
            own.type == column.conversion?.type &&
                own.unit == column.conversion?.unit,
          ),
      ];
      final isSaid =
          column.file != null ||
          column.json != null ||
          column.conversion != null;
      if (!isSaid) continue;
      if (own.isNotEmpty) {
        for (final (section, span, isSame) in own) {
          tell(section, column, span, isSame: isSame);
        }
        continue;
      }
      if (!(columns?.any((listed) => listed.value == key) ?? true)) continue;
      if (column.file case final file? when buckets.contains(file.value)) {
        files[key] = file;
        inherited.add(key);
      }
      if (column.json case final own?) {
        json[key] = own;
        inherited.add(key);
      }
      if (column.conversion case final own?) {
        conversions[key] = own;
        inherited.add(key);
      }
    }
    if (inherited.isEmpty) return this;
    return TableSpec(
      id: id,
      model: model,
      plural: plural,
      operations: operations,
      columns: columns,
      relations: relations,
      queries: queries,
      permissions: permissions,
      where: where,
      aggregates: aggregates,
      streams: streams,
      liveQueries: liveQueries,
      files: files,
      json: json,
      conversions: conversions,
      enums: enums,
      createWith: createWith,
      inherited: inherited,
      row: row,
      span: span,
    );
  }

  /// Whether a client is generated, or only the models.
  bool get hasClient =>
      operations.isNotEmpty || queries.isNotEmpty || aggregates.isNotEmpty;

  /// Whether the client reads rows, not only writes them.
  bool get reads =>
      operations.any(const {'get', 'list', 'watch', 'permissions'}.contains) ||
      queries.isNotEmpty ||
      aggregates.isNotEmpty;

  /// The relationship columns whose related rows can be created together
  /// with a row of the table: the `createWith` key.
  final List<SpecText> createWith;

  /// The named queries of the client.
  final List<QuerySpec> queries;

  /// The named streams of row events of the client: the `streams` key.
  final List<StreamSpec> streams;

  /// The named live lists of the client: the `liveQueries` key. Of a query
  /// they have the filters, the order and the limit.
  final List<QuerySpec> liveQueries;
}

/// A named stream of row events, declared under `streams` of a table: a
/// method that watches the rows matching its filters.
class StreamSpec {
  /// Creates a [StreamSpec].
  const StreamSpec({
    required this.name,
    required this.doc,
    required this.where,
    this.span,
  });

  /// The method name.
  final String name;

  /// Where the stream is declared in the spec file.
  final SourceSpan? span;

  /// The doc comment of the method.
  final String doc;

  /// Filters, all of which must hold. The server checks them before it
  /// sends an event.
  final List<Condition> where;
}

/// One preference of an account, declared under `auth.prefs`.
class PrefSpec {
  /// Creates a [PrefSpec].
  const PrefSpec({
    required this.name,
    required this.type,
    required this.values,
    required this.defaultValue,
  });

  /// Reads the preference [name] of [section]: `auth.prefs` or
  /// `teams.prefs`.
  factory PrefSpec.read(
    SpecText name,
    SpecNode node, {
    String section = 'auth.prefs',
    String prefix = 'Auth',
    Set<String> taken = const {},
  }) {
    final at = '`$section.$name`';
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name.value)) {
      throw GenerationException(
        '$at: a preference is named in lowerCamelCase, for example '
        '`onboarded`.',
        span: name.span,
      );
    }
    if (name.value == 'unknownValues') {
      throw GenerationException(
        '$at: the preferences report the values of enums this build does not '
        'know as `unknownValues`. Choose another name.',
        span: name.span,
      );
    }
    final settings = switch (node) {
      SpecScalar(value: String()) => null,
      SpecMap() => node.map(at)..keys(const {'type', 'values', 'default'}),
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
    final values = [
      for (final value in settings?['values']?.list().names() ?? <SpecText>[])
        value.value,
    ];
    final enumName = '$prefix${pascal(name.value)}';
    if (type == 'enum' &&
        (taken.contains(enumName) || clientRuntimeNames.contains(enumName))) {
      throw GenerationException(
        '$at: the enum of a preference is named after it, and `$enumName` is '
        'the name of a class the package has already. Choose another name.',
        span: name.span,
      );
    }
    if ((type == 'enum') != values.isNotEmpty) {
      node.fail(
        '$at: `values` lists the values of an `enum` and goes with no other '
        'type.',
      );
    }
    final defaultNode = settings?['default'];
    final defaultValue = switch (defaultNode) {
      null => null,
      SpecScalar(:final value) => value,
      _ => defaultNode.fail('$at: the default must be a single value.'),
    };
    final fits = switch (type) {
      _ when defaultValue == null => true,
      'string' => defaultValue is String,
      'int' => defaultValue is int,
      'double' => defaultValue is num,
      'bool' => defaultValue is bool,
      _ => values.contains('$defaultValue'),
    };
    if (!fits) {
      defaultNode!.fail(
        '$at: the default `$defaultValue` is not a value of the type '
        '`$type`.',
      );
    }
    return PrefSpec(
      name: name.value,
      type: type,
      values: values,
      defaultValue: defaultValue,
    );
  }

  /// The types a preference can have.
  static const types = ['string', 'int', 'double', 'bool', 'enum'];

  /// The key of the preference, which is also the name of its field.
  final String name;

  /// One of [types].
  final String type;

  /// The values of an `enum` preference.
  final List<String> values;

  /// The value of the preference for an account that has not set it, or null
  /// when there is none.
  final Object? defaultValue;
}

/// The `users` section of a package with `target: server`: the client of
/// the users of the project, managed with an API key.
class UsersSpec {
  /// Creates a [UsersSpec].
  const UsersSpec({
    required this.labels,
    required this.prefs,
    this.readOnly = false,
    this.span,
  });

  /// Reads the `users` section.
  factory UsersSpec.read(SpecMap yaml) {
    yaml.keys(const {'labels', 'prefs', 'readOnly'});
    final readOnly = yaml.problems.guard(() => yaml['readOnly']?.boolean());
    final problems = yaml.problems;
    final labels = problems.guard(() => readLabels(yaml, 'users'));
    final prefs = [
      for (final (name, node)
          in problems.guard<List<(SpecText, SpecNode)>?>(
                () => yaml['prefs']?.map().entries(),
              ) ??
              const <(SpecText, SpecNode)>[])
        ?problems.guard(() => PrefSpec.read(name, node)),
    ];
    return UsersSpec(
      labels: labels ?? const [],
      prefs: prefs,
      readOnly: readOnly ?? false,
      span: yaml.span,
    );
  }

  /// Whether the client only reads: `readOnly: true`. It has no method that
  /// changes a user, and a function that uses it asks its key for the
  /// scopes that read and no others.
  final bool readOnly;

  /// The labels of a user that the spec knows, as the server stores them.
  final List<String> labels;

  /// The preferences of a user.
  final List<PrefSpec> prefs;

  /// Where the section is in the spec.
  final SourceSpan? span;
}

/// The labels listed under `labels` of the section [section] of [yaml]. A
/// label listed twice is a mistake.
List<String> readLabels(SpecMap yaml, String section) {
  final listed = yaml['labels']?.list().names() ?? const <SpecText>[];
  final seen = <String>{};
  for (final label in listed) {
    if (!seen.add(label.value)) {
      throw GenerationException(
        '`$section.labels` lists a label twice.',
        span: label.span,
      );
    }
  }
  return seen.toList();
}

/// The `auth` section of a package: the client of the account of the user.
class AuthSpec {
  /// Creates an [AuthSpec].
  const AuthSpec({
    required this.methods,
    required this.labels,
    required this.prefs,
    this.features = const {},
    this.browserProviders = const [],
    this.nativeProviders = const [],
    this.functionProviders = const {},
  });

  /// Reads the `auth` section.
  factory AuthSpec.read(SpecMap yaml) {
    yaml.keys(const {'methods', 'features', 'labels', 'prefs'});
    final problems = yaml.problems;
    // The methods, the labels, the features and each preference are read on
    // their own: a mistake in one does not hide the mistakes in the others.
    final methods = problems.guard(() => _Methods.read(yaml));
    final labels = problems.guard(() => readLabels(yaml, 'auth'));
    final features = problems.guard(() {
      final listed = yaml['features']?.list().names() ?? const <SpecText>[];
      for (final feature in listed) {
        if (allFeatures.contains(feature.value)) continue;
        if (feature.value == 'memberships') {
          throw GenerationException(
            '`auth.features`: `memberships` is gone. The teams of the account '
            'are read by `getMemberships` of the teams client.',
            span: feature.span,
            hint: 'Remove it and declare `teams:` next to `auth:`.',
          );
        }
        throw GenerationException(
          '`auth.features`: unknown features $feature. Known features: '
          '${allFeatures.join(', ')}.',
          span: feature.span,
          hint: didYouMean(feature.value, allFeatures),
        );
      }
      return {for (final feature in listed) feature.value};
    });
    final prefs = [
      for (final (name, node)
          in problems.guard<List<(SpecText, SpecNode)>?>(
                () => yaml['prefs']?.map().entries(),
              ) ??
              const <(SpecText, SpecNode)>[])
        ?problems.guard(() => PrefSpec.read(name, node)),
    ];
    return AuthSpec(
      methods: methods?.names ?? const {},
      browserProviders: methods?.browserProviders ?? const [],
      nativeProviders: methods?.nativeProviders ?? const [],
      functionProviders: methods?.functionProviders ?? const {},
      features: features ?? const {},
      labels: labels ?? const [],
      prefs: prefs,
    );
  }

  /// The ways to sign in a client can offer.
  static const allMethods = [
    'emailPassword',
    'emailOtp',
    'phoneOtp',
    'magicUrl',
    'anonymous',
    'oauthBrowser',
    'oauthNative',
    'customToken',
    'passkey',
  ];

  /// The providers whose ID tokens the server takes.
  static const allNativeProviders = ['google', 'apple'];

  /// The providers whose tokens the deployed function takes: the server
  /// does not know them, so the function asks the provider itself.
  static const allFunctionProviders = ['yandex'];

  /// The OAuth providers of the client SDK, by the name the server gives
  /// them. Checked against the SDK by a test of the runtime package.
  static const allOAuthProviders = [
    'amazon',
    'apple',
    'appwrite',
    'atlassian',
    'auth0',
    'authentik',
    'autodesk',
    'bitbucket',
    'bitly',
    'box',
    'cloudflare',
    'dailymotion',
    'discord',
    'disqus',
    'dropbox',
    'etsy',
    'facebook',
    'figma',
    'fusionauth',
    'github',
    'gitlab',
    'google',
    'huggingface',
    'instagram',
    'kakao',
    'keycloak',
    'kick',
    'line',
    'linear',
    'linkedin',
    'microsoft',
    'naver',
    'netlify',
    'notion',
    'oidc',
    'okta',
    'patreon',
    'paypal',
    'paypalSandbox',
    'podio',
    'railway',
    'reddit',
    'resend',
    'roblox',
    'salesforce',
    'slack',
    'spotify',
    'strava',
    'stripe',
    'tiktok',
    'tradeshift',
    'tradeshiftBox',
    'twitch',
    'vercel',
    'vipps',
    'vippsSandbox',
    'vk',
    'webflow',
    'wordpress',
    'workos',
    'x',
    'yahoo',
    'yammer',
    'yandex',
    'zoho',
    'zoom',
  ];

  /// What a client can offer besides signing in.
  static const allFeatures = [
    'emailVerification',
    'phoneVerification',
    'passwordRecovery',
    'mfa',
    'identities',
    'jwt',
    'passkeys',
    'push',
    'watch',
    'accountSwitching',
  ];

  /// The ways to sign in the client offers.
  final Set<String> methods;

  /// The OAuth providers the client signs in through in the browser, when
  /// `oauthBrowser` is one of the [methods].
  final List<String> browserProviders;

  /// The providers whose ID tokens the server takes by itself, when
  /// `oauthNative` is one of the [methods].
  final List<String> nativeProviders;

  /// The providers that sign in through the deployed function, with their
  /// settings: the name of the provider to `clientId`.
  final Map<String, Map<String, String>> functionProviders;

  /// What the client offers besides signing in, a subset of [allFeatures].
  final Set<String> features;

  /// The labels of an account the application knows about.
  final List<String> labels;

  /// The preferences of an account.
  final List<PrefSpec> prefs;
}

/// `auth.methods` as it is written: the ways to sign in, some of them with
/// the providers they go through.
final class _Methods {
  _Methods._(
    this.names,
    this.browserProviders,
    this.nativeProviders,
    this.functionProviders,
  );

  factory _Methods.read(SpecMap auth) {
    final listed = auth['methods'];
    if (listed is! SpecList) {
      (listed ?? auth).fail(
        '`auth` needs `methods`: the list of the ways to sign in. Known '
        'methods: ${AuthSpec.allMethods.join(', ')}.',
      );
    }
    final names = <String>{};
    final browserProviders = <String>[];
    final nativeProviders = <String>[];
    final functionProviders = <String, Map<String, String>>{};
    var hasNative = false;
    for (final entry in listed.items) {
      // A method is its name, or a mapping of the name to its settings.
      final (method, settings) = switch (entry) {
        SpecMap() => _single(
          entry,
          '`auth.methods`: a method is its name, or its name with its '
          'settings under it, for example `- oauthBrowser: [google, apple]`.',
        ),
        _ => (entry.located(), null),
      };
      if (!AuthSpec.allMethods.contains(method.value)) {
        throw GenerationException(
          '`auth.methods`: unknown methods $method. Known methods: '
          '${AuthSpec.allMethods.join(', ')}.',
          span: method.span,
          hint: didYouMean(method.value, AuthSpec.allMethods),
        );
      }
      names.add(method.value);
      final given = switch (settings) {
        null || SpecScalar(value: null) => null,
        final SpecNode node => node,
      };
      switch (method.value) {
        case 'oauthBrowser':
          for (final provider in given?.list().names() ?? const <SpecText>[]) {
            final isKnown = AuthSpec.allOAuthProviders.contains(provider.value);
            if (!isKnown || browserProviders.contains(provider.value)) {
              throw GenerationException(
                '`auth.methods`, `oauthBrowser`: '
                '${isKnown ? 'a provider is listed twice' : 'unknown '
                          'providers $provider'}. '
                'Known providers: '
                '${AuthSpec.allOAuthProviders.join(', ')}.',
                span: provider.span,
                hint: isKnown
                    ? null
                    : didYouMean(provider.value, AuthSpec.allOAuthProviders),
              );
            }
            browserProviders.add(provider.value);
          }
        case 'oauthNative':
          hasNative = true;
          for (final item in given?.list().items ?? const <SpecNode>[]) {
            _native(item, nativeProviders, functionProviders);
          }
        case _ when given != null:
          given.fail('`auth.methods`: `$method` takes no settings.');
      }
    }
    if (names.isEmpty) {
      listed.fail(
        '`auth.methods`: the list is empty. Known methods: '
        '${AuthSpec.allMethods.join(', ')}.',
      );
    }
    if (names.contains('oauthBrowser') && browserProviders.isEmpty) {
      listed.fail(
        '`auth.methods`: `oauthBrowser` needs the list of the providers, for '
        'example `- oauthBrowser: [google, apple]`.',
      );
    }
    if (hasNative && nativeProviders.isEmpty && functionProviders.isEmpty) {
      listed.fail(_nativeProblem('the list of the providers is missing'));
    }
    return _Methods._(
      names,
      browserProviders,
      nativeProviders,
      functionProviders,
    );
  }

  final Set<String> names;
  final List<String> browserProviders;
  final List<String> nativeProviders;
  final Map<String, Map<String, String>> functionProviders;

  /// Reads one provider of `oauthNative`. A provider the server takes by
  /// itself is written as its name; one that goes through the deployed
  /// function, as a mapping of its name to its settings.
  static void _native(
    SpecNode item,
    List<String> nativeProviders,
    Map<String, Map<String, String>> functionProviders,
  ) {
    final (provider, described) = switch (item) {
      SpecMap() => _single(
        item,
        '`auth.methods`, `oauthNative`: a provider is its name, or its name '
        'with its settings under it, for example '
        '`- yandex: {clientId: ...}`.',
      ),
      _ => (item.located(), null),
    };
    final name = provider.value;
    final isNative = AuthSpec.allNativeProviders.contains(name);
    final isFunction = AuthSpec.allFunctionProviders.contains(name);
    if (!isNative && !isFunction) {
      throw GenerationException(
        _nativeProblem('unknown providers $name'),
        span: provider.span,
        hint: didYouMean(name, [
          ...AuthSpec.allNativeProviders,
          ...AuthSpec.allFunctionProviders,
        ]),
      );
    }
    if (nativeProviders.contains(name) || functionProviders.containsKey(name)) {
      throw GenerationException(
        _nativeProblem('a provider is listed twice'),
        span: provider.span,
      );
    }
    if (isNative) {
      if (described != null) {
        described.fail(
          '`auth.methods`, `oauthNative`: `$name` takes no settings, write '
          'it as `- $name`.',
        );
      }
      nativeProviders.add(name);
      return;
    }
    final settings = switch (described) {
      SpecMap() => {
        for (final (key, value) in described.entries()) key.value: value.name(),
      },
      _ => const <String, String>{},
    };
    if (settings.keys.toSet().difference({'clientId'}).isNotEmpty ||
        (settings['clientId'] ?? '').isEmpty) {
      (described ?? item).fail(
        '`auth.methods`, `oauthNative`: `$name` needs `clientId`, the id of '
        'the application at the provider, and nothing else: '
        '`- $name: {clientId: ...}`. The deployed function refuses the '
        'tokens issued for any other application.',
      );
    }
    functionProviders[name] = settings;
  }

  static String _nativeProblem(String what) =>
      '`auth.methods`, `oauthNative`: $what. The server takes the tokens of '
      '${AuthSpec.allNativeProviders.join(' and ')} by itself, and the '
      'deployed function those of '
      '${AuthSpec.allFunctionProviders.join(', ')}, for example '
      '`- oauthNative: [google, apple, {yandex: {clientId: ...}}]`. For any '
      'other provider use `customToken`.';

  /// The one entry of [node], a mapping written to give a name its settings.
  static (SpecText, SpecNode?) _single(SpecMap node, String message) {
    final entries = node.entries();
    if (entries.length != 1) node.fail(message);
    return entries.single;
  }
}

/// The `messaging` section of a package: the topics of the project and
/// the kinds of push the application gets.
class MessagingSpec {
  /// Creates a [MessagingSpec].
  const MessagingSpec({
    required this.topics,
    this.push = const [],
    this.span,
  });

  /// Reads the `messaging` section.
  ///
  /// Without [server] the section needs `topics`: what the application
  /// does with messaging is subscribing to them. A server sends messages to
  /// users and targets as well, so it may list none.
  factory MessagingSpec.read(SpecMap yaml, {bool server = false}) {
    yaml.keys(const {'topics', 'push'});
    final listed = yaml['topics'];
    if (listed is SpecList && listed.isEmpty ||
        listed is! SpecList && (listed != null || !server)) {
      (listed ?? yaml).fail(
        server
            ? '`messaging.topics` lists the ids of the topics; leave it out '
                  'when there are none.'
            : '`messaging` needs `topics`: the list of the ids of the topics '
                  'the application subscribes to.',
      );
    }
    // An id is text: a number YAML reads is not what the schema of the spec
    // allows here.
    final topics = [
      for (final item in (listed as SpecList?)?.items ?? const <SpecNode>[])
        SpecText(item.text(), item.span),
    ];
    final constants = <String, SpecText>{};
    for (final topic in topics) {
      if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$').hasMatch(topic.value)) {
        throw GenerationException(
          '`messaging.topics`: `$topic` is not the id of a topic. An id is '
          'up to 36 letters, digits, dots, hyphens and underscores, and '
          'starts with a letter or a digit.',
          span: topic.span,
        );
      }
      // The topics are the choice of the project, unlike the values of a
      // column: two that read as one name in Dart are told apart there, not
      // by a number here.
      final constant = enumConstant(topic.value, members: enumMembers);
      final other = constants.putIfAbsent(constant, () => topic);
      if (other.value == topic.value && !identical(other, topic)) {
        throw GenerationException(
          '`messaging.topics` lists `$topic` twice.',
          span: topic.span,
        );
      }
      if (other.value != topic.value) {
        throw GenerationException(
          '`messaging.topics`: `$other` and `$topic` come to one name in '
          'Dart, `$constant`. The generated enum cannot tell them apart.',
          span: topic.span,
          hint: 'Give one of the topics another id on the server.',
        );
      }
    }
    final push = [
      for (final (name, node)
          in yaml['push']?.map('`messaging.push`').entries() ??
              const <(SpecText, SpecNode)>[])
        PushKindSpec.read(name, node),
    ];
    final classes = <String, String>{};
    for (final kind in push) {
      final other = classes.putIfAbsent(pascal(kind.name), () => kind.name);
      if (other != kind.name) {
        yaml['push']!.fail(
          '`messaging.push`: `$other` and `${kind.name}` come to one class '
          'in Dart, `${pascal(kind.name)}Push`.',
        );
      }
    }
    if (yaml['push'] case final SpecMap node when push.isEmpty) {
      node.fail('`messaging.push` lists the kinds of push; it is empty.');
    }
    return MessagingSpec(topics: topics, push: push, span: yaml.span);
  }

  /// The kinds of push, in the order of the spec. Empty when the spec
  /// lists none: the data of a push is then a map of text.
  final List<PushKindSpec> push;

  /// What the generated enum of the topics declares besides its constants:
  /// no constant can take such a name.
  static const enumMembers = {'id', 'of'};

  /// The ids of the topics. Empty only on a server: there is then no enum of
  /// the topics, and the client sends to users and targets alone.
  final List<SpecText> topics;

  /// Where the section is in the spec file.
  final SourceSpan? span;
}

/// A kind of push of `messaging.push`: its name and the values it
/// carries.
class PushKindSpec {
  /// Creates a [PushKindSpec].
  const PushKindSpec({required this.name, required this.fields});

  /// Reads the kind [name].
  factory PushKindSpec.read(SpecText name, SpecNode node) {
    final at = '`messaging.push.$name`';
    // The name is the value of `type` in the data, as the application
    // reads it: snake_case is kept as it is, and only the class is named
    // in PascalCase.
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name.value) &&
        !RegExp(r'^[a-z][a-z0-9]*(_[a-z0-9]+)+$').hasMatch(name.value)) {
      throw GenerationException(
        '$at: a kind of push is named in lowerCamelCase, for example '
        '`newComment`, or in snake_case, `new_comment`. The name is the '
        'value of `type` in the data of the push.',
        span: name.span,
      );
    }
    final fields = switch (node) {
      SpecScalar(value: null) => const <PushFieldSpec>[],
      _ => [
        for (final (field, value) in node.map(at).entries())
          PushFieldSpec.read(field, value, at: '$at.$field'),
      ],
    };
    return PushKindSpec(name: name.value, fields: fields);
  }

  /// The name of the kind: the value of the key `type` of the data.
  final String name;

  /// The values the push carries.
  final List<PushFieldSpec> fields;
}

/// A value a kind of push carries.
class PushFieldSpec {
  /// Creates a [PushFieldSpec].
  const PushFieldSpec({
    required this.name,
    required this.type,
    required this.values,
    required this.optional,
  });

  /// Reads the field [name], at [at] in the spec.
  factory PushFieldSpec.read(
    SpecText name,
    SpecNode node, {
    required String at,
  }) {
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name.value)) {
      throw GenerationException(
        '`$at`: a value of a push is named in lowerCamelCase, for example '
        '`postId`.',
        span: name.span,
      );
    }
    if (reserved.contains(name.value)) {
      throw GenerationException(
        '`$at`: `${name.value}` is taken. The key `type` says the kind of the '
        'push, and the generated classes declare `toData`. Choose another '
        'name.',
        span: name.span,
      );
    }
    final settings = switch (node) {
      SpecScalar(value: String()) => null,
      SpecMap() => node.map(
        '`$at`',
      )..keys(const {'type', 'values', 'optional'}),
      _ => node.fail('`$at` must be a type or a mapping with `type`.'),
    };
    final typeNode = settings == null ? node : settings['type'];
    final type = typeNode?.name();
    if (type == null || !types.contains(type)) {
      (typeNode ?? node).fail(
        '`$at`: unknown type `$type`. Known types: ${types.join(', ')}.',
        hint: type == null ? null : didYouMean(type, types),
      );
    }
    final values = [
      for (final value in settings?['values']?.list().names() ?? <SpecText>[])
        value.value,
    ];
    if ((type == 'enum') != values.isNotEmpty) {
      node.fail(
        '`$at`: `values` lists the values of an `enum` and goes with no '
        'other type.',
      );
    }
    final optionalNode = settings?['optional'];
    final optional = switch (optionalNode) {
      null => false,
      SpecScalar(:final bool value) => value,
      _ => optionalNode.fail('`$at`: `optional` is `true` or `false`.'),
    };
    return PushFieldSpec(
      name: name.value,
      type: type,
      values: values,
      optional: optional,
    );
  }

  /// The types a value of a push can have. On the wire every one is text.
  static const types = ['string', 'int', 'double', 'bool', 'enum'];

  /// The names no field can take.
  static const reserved = {'type', 'toData', 'hashCode', 'runtimeType'};

  /// The key of the value, which is also the name of its field.
  final String name;

  /// One of [types].
  final String type;

  /// The values of an `enum`.
  final List<String> values;

  /// Whether a push may come without the value.
  final bool optional;
}

/// The `teams` section of a package: the roles members have in the teams of
/// the project and the preferences of a team.
class TeamsSpec {
  /// Creates a [TeamsSpec].
  const TeamsSpec({
    this.roles = const ['owner'],
    this.prefs = const [],
    this.readOnly = false,
    this.span,
  });

  /// Reads the `teams` section.
  factory TeamsSpec.read(SpecMap yaml) {
    yaml.keys(const {'roles', 'prefs', 'readOnly'});
    final problems = yaml.problems;
    final readOnly = problems.guard(() => yaml['readOnly']?.boolean());
    final roles = problems.guard(() {
      final listed = yaml['roles']?.list().items ?? const <SpecNode>[];
      final roles = ['owner'];
      final constants = <String, String>{'owner': 'owner'};
      for (final item in listed) {
        final role = SpecText(item.text(), item.span);
        if (!RegExp(r'^[A-Za-z0-9._-]{1,32}$').hasMatch(role.value)) {
          throw GenerationException(
            '`teams.roles`: `$role` is not a role. A role is up to 32 '
            'letters, digits, dots, hyphens and underscores.',
            span: role.span,
          );
        }
        // `owner` is always there: listing it changes nothing.
        if (role.value == 'owner') continue;
        if (roles.contains(role.value)) {
          throw GenerationException(
            '`teams.roles` lists `$role` twice.',
            span: role.span,
          );
        }
        final constant = enumConstant(role.value, members: enumMembers);
        if (constants[constant] case final other?) {
          throw GenerationException(
            '`teams.roles`: `$other` and `$role` come to one name in Dart, '
            '`$constant`. The generated enum cannot tell them apart.',
            span: role.span,
          );
        }
        constants[constant] = role.value;
        roles.add(role.value);
      }
      return roles;
    });
    final prefs = [
      for (final (name, node)
          in problems.guard<List<(SpecText, SpecNode)>?>(
                () => yaml['prefs']?.map().entries(),
              ) ??
              const <(SpecText, SpecNode)>[])
        ?problems.guard(
          () => PrefSpec.read(
            name,
            node,
            section: 'teams.prefs',
            prefix: 'Team',
            taken: takenNames,
          ),
        ),
    ];
    return TeamsSpec(
      roles: roles ?? const ['owner'],
      prefs: prefs,
      readOnly: readOnly ?? false,
      span: yaml.span,
    );
  }

  /// Whether the client of the teams of the project only reads:
  /// `readOnly: true`, for a package with `target: server`. It has no method
  /// that changes a team or a member, and a function that uses it asks its
  /// key for `teams.read` alone.
  final bool readOnly;

  /// What the generated enum of the roles declares besides its constants.
  static const enumMembers = {'value'};

  /// The classes generated for the teams besides the enums of the
  /// preferences: the enum of a preference cannot take one of their names.
  static const takenNames = {
    'TeamRole',
    'TeamPrefs',
    'Team',
    'TeamMember',
    'TeamMembership',
    'TeamsClient',
  };

  /// The roles, `owner` first.
  final List<String> roles;

  /// The preferences of a team.
  final List<PrefSpec> prefs;

  /// Where the section is in the spec file.
  final SourceSpan? span;
}

/// A collection of VectorsDB a package has a client of: the `vectors`
/// section.
///
/// A document of VectorsDB is a vector and an object of metadata. The
/// dimension of the vector comes from the server, through the snapshot; the
/// metadata is described by a struct of the spec.
class VectorCollectionSpec {
  /// Creates a [VectorCollectionSpec].
  const VectorCollectionSpec({
    required this.id,
    required this.database,
    required this.metadata,
    this.model,
    this.span,
  });

  /// Reads the description of the collection [id].
  factory VectorCollectionSpec.read(SpecText id, SpecMap yaml) {
    final at = 'Vector collection `$id`';
    yaml.keys(const {'database', 'metadata', 'model'});
    final database = yaml
        .need(
          'database',
          '$at needs `database`: the id of its VectorsDB database.',
        )
        .name();
    final metadata = yaml
        .need(
          'metadata',
          '$at needs `metadata`: the struct of the spec its metadata holds.',
        )
        .located();
    if (!isStructName(metadata.value)) {
      throw GenerationException(
        '$at: `metadata` names a struct of `structs`, in UpperCamelCase.',
        span: metadata.span,
      );
    }
    return VectorCollectionSpec(
      id: id.value,
      span: id.span,
      database: database,
      metadata: metadata.value,
      model: yaml['model']?.text(),
    );
  }

  /// The collection id.
  final String id;

  /// The id of the VectorsDB database of the collection.
  final String database;

  /// The name of the struct of the metadata.
  final String metadata;

  /// The singular name of a document, when the spec gives one.
  final String? model;

  /// Where the collection is in the spec.
  final SourceSpan? span;

  /// The singular name of a document, such as `Note`.
  String get modelName => model ?? pascal(singular(id));
}

/// A storage bucket declared in the spec.
class BucketSpec {
  /// Creates a [BucketSpec].
  const BucketSpec({
    required this.id,
    required this.model,
    required this.plural,
    required this.operations,
    this.folders = const [],
    this.permissions,
    this.span,
  });

  /// Reads the description of the bucket [id].
  factory BucketSpec.read(SpecText id, SpecMap yaml) {
    final at = 'Bucket `$id`';
    yaml.keys(const {
      'model', 'plural', 'operations', 'folders', 'permissions', //
    });
    final operations = _operations(
      yaml,
      at,
      all: allOperations,
      byDefault: defaultOperations,
    );
    final permissions = yaml['permissions'];
    if (permissions != null && !operations.contains('upload')) {
      permissions.fail(
        '$at: `permissions` set the permissions of an uploaded file, but '
        'the client does not upload. Add `upload` to `operations` or remove '
        '`permissions`.',
      );
    }
    final bucket = BucketSpec(
      id: id.value,
      span: id.span,
      model: yaml['model']?.text(),
      plural: yaml['plural']?.text(),
      operations: operations,
      folders: _folders(yaml['folders'], at),
      permissions: PermissionPolicy.read(at, permissions),
    );
    return bucket;
  }

  /// Reads the bucket [id] of `uses` of the function [function]: a list of
  /// its operations, or a mapping as in a package, which must list them.
  /// The operations give the key of the function its scopes, so none are
  /// taken by default.
  factory BucketSpec.readUsed(String function, SpecText id, SpecNode node) {
    final at = 'Function `$function`, `uses.buckets.$id`';
    if (node case final SpecList list) {
      return BucketSpec(
        id: id.value,
        span: id.span,
        model: null,
        plural: null,
        operations: _operationNames(list, at, all: allOperations),
      );
    }
    final yaml = node.map(at);
    if (!yaml.contains('operations')) {
      yaml.fail(
        '$at needs `operations`: what the function does with the files. '
        'They give the key of the function its scopes, so none are taken '
        'by default.',
      );
    }
    return BucketSpec.read(id, yaml);
  }

  /// The paths [node] lists, each as the server keeps it: with a slash at
  /// the end.
  static List<String> _folders(SpecNode? node, String at) {
    if (node == null) return const [];
    final list = node.list();
    if (list.isEmpty) {
      node.fail(
        '$at: `folders` is empty. List the folders of the bucket, as in '
        '`[covers, covers/drafts]`, or remove the key.',
      );
    }
    final folders = <String>[];
    for (final item in list.items) {
      final path = item.name();
      final folder = path.endsWith('/') ? path : '$path/';
      final segments = folder.substring(0, folder.length - 1).split('/');
      // The rules of the server, which would refuse the upload.
      if (segments.any((it) => const {'', '.', '..'}.contains(it)) ||
          folder.contains(RegExp(r'[\x00-\x1F\x7F]')) ||
          utf8.encode(folder).length > 2048) {
        item.fail(
          '$at: `$path` in `folders` is not a folder. Write names joined by '
          '`/`, without one at the start, such as `covers/drafts`. The root '
          'of the bucket is always there as `root`.',
        );
      }
      if (folders.contains(folder)) {
        item.fail('$at: `folders` lists `$path` twice.');
      }
      folders.add(folder);
    }
    return folders;
  }

  /// The names of the operations a bucket client can offer.
  static const allOperations = [
    'upload',
    'get',
    'list',
    'update',
    'delete',
    'download',
    'view',
    'preview',
    'watch',
    'tokens',
  ];

  /// The operations of a client whose spec does not list them.
  static const defaultOperations = [
    'upload',
    'get',
    'list',
    'delete',
    'download',
  ];

  /// The bucket id.
  final String id;

  /// Where the bucket is declared in the spec file.
  final SourceSpan? span;

  /// The singular name of a file, from [model] or from the bucket id.
  String get modelName => model ?? pascal(singular(id));

  /// The name of the type of a file id, such as `PostImageId`.
  String get idType => '${modelName}Id';

  /// The stem of the file that declares [idType], such as `post_image_id`.
  String get idFile => '${snake(modelName)}_id';

  /// The singular name of a file of the bucket, such as `PostImage`.
  final String? model;

  /// The plural name, such as `PostImages`.
  final String? plural;

  /// The operations the client offers, a subset of [allOperations].
  final Set<String> operations;

  /// The virtual folders the application keeps files in, each with a slash
  /// at the end; empty when the spec does not list them.
  final List<String> folders;

  /// The permissions the client gives to every file it uploads, or null
  /// when the caller passes them with each call.
  final PermissionPolicy? permissions;
}

/// One of the servers the project runs on, as `environments` names it: a
/// development server, a staging one, the production one.
class EnvironmentSpec {
  /// Creates an [EnvironmentSpec].
  const EnvironmentSpec({
    required this.name,
    required this.endpoint,
    required this.project,
    required this.database,
    this.span,
  });

  /// Reads the environment [name].
  factory EnvironmentSpec.read(SpecText name, SpecMap yaml) {
    if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name.value) ||
        name.value == all) {
      throw GenerationException(
        '`environments`: `$name` cannot name an environment. A name is lower '
        'case letters, digits and underscores, starts with a letter, and is '
        'not `$all`: the API key of the environment is read from a variable '
        'named after it.',
        span: name.span,
      );
    }
    final at = 'Environment `$name`';
    yaml.keys(const {'endpoint', 'project', 'database'});
    return EnvironmentSpec(
      name: name.value,
      endpoint: yaml
          .need('endpoint', '$at needs `endpoint`: the address of its API.')
          .text(),
      project: yaml
          .need('project', '$at needs `project`: the id of its project.')
          .name(),
      database: yaml['database']?.name(),
      span: name.span,
    );
  }

  /// What `--env` takes in place of a name to mean every environment.
  static const all = 'all';

  /// The name, such as `prod`.
  final String name;

  /// The API endpoint of the server.
  final String endpoint;

  /// The id of the project.
  final String project;

  /// The id of the database the tables belong to, when the spec has tables.
  final String? database;

  /// Where the environment is named in the spec file.
  final SourceSpan? span;
}

/// The spec file of a project: the server it talks to and the packages to
/// generate.
///
/// The file has one of two shapes. A single package is described by the
/// `package` and `tables` keys at the top. Several packages are described
/// under `packages`, by package name, each with its own `tables`.
class ProjectSpec {
  /// Creates a [ProjectSpec].
  const ProjectSpec({
    required this.appwrite,
    required this.endpoint,
    required this.project,
    required this.database,
    required this.snapshot,
    required this.packages,
    this.functions = const [],
    this.holder,
    this.awgen,
    this.environments = const [],
    this.pullFrom,
    this.schema,
    this.settings,
    this.notes = const [],
  });

  /// Parses the YAML spec file.
  ///
  /// [sourceUrl] is the address of the file, which the problems found in it
  /// are reported with. Everything that is wrong with the spec itself is
  /// found in one go and thrown together.
  ///
  /// [readFile] returns the file at a path relative to the spec, with its
  /// address: the ones `schema` and `settings` name.
  factory ProjectSpec.fromYaml(
    String source, {
    Uri? sourceUrl,
    ({String source, Uri url}) Function(SpecText path)? readFile,
  }) {
    final problems = Problems();
    final yaml = readSpec(source, sourceUrl: sourceUrl, problems: problems);
    final single = yaml.contains('package') || yaml.contains('tables');
    final many = yaml.contains('packages');
    yaml.keys(
      {
        // For the editor: which schema the file is checked with.
        r'$schema',
        'appwrite', 'awgen', 'endpoint', 'project', 'database',
        'environments',
        'pullFrom', 'snapshot', 'workspace', 'testing', 'checkValues', //
        'structs', 'schema', 'settings',
        // `tables`, `buckets`, `auth`, `teams` and `messaging` describe the
        // one package of the short form; next to `packages` they would
        // belong to no package. A function is not a part of a package: next
        // to `packages` it is described once, and the packages that call it
        // name it.
        'functions',
        if (many)
          'packages'
        else ...{
          'package',
          'tables',
          'buckets',
          'auth',
          'teams',
          'messaging',
          'users',
          'vectors',
        },
      },
      note: many
          ? ' With `packages`, `tables`, `buckets`, `vectors`, `auth`, '
                '`teams` and `messaging` go under a package.'
          : '',
      hints: const {
        'shapes': 'It is called `structs`.',
        ..._sourceHints,
      },
    );
    // Before anything else is read: to another version the rest may say another
    // thing, or nothing at all.
    final awgen = switch (yaml['awgen']?.located()) {
      null => null,
      final written => checkGenerator(written),
    };
    if (single == many) {
      yaml.fail(
        'The spec needs either `package` with `tables`, for one package, or '
        '`packages`, for several. It cannot have both.',
      );
    }
    // Every package is generated for this line, so without it none is read.
    final appwrite = yaml
        .need('appwrite', 'The spec needs a `appwrite` value.')
        .located();
    final endpoint = problems.guard(() => yaml['endpoint']?.text());
    final project = problems.guard(() => yaml['project']?.name());
    final database = problems.guard(() => yaml['database']?.name());
    final snapshot =
        problems.guard(() => yaml['snapshot']?.text()) ??
        'schema.snapshot.json';
    final environments =
        problems.guard(() {
          final listed = yaml['environments']?.map('`environments`');
          if (listed == null) {
            yaml['pullFrom']?.fail(
              '`pullFrom` names one of `environments`, and the spec has '
              'none.',
            );
            return const <EnvironmentSpec>[];
          }
          // The server is described either at the top, when there is one, or
          // under each environment: a value in both places has no meaning.
          for (final key in const ['endpoint', 'project', 'database']) {
            yaml[key]?.fail(
              'With `environments`, `$key` goes under each environment.',
            );
          }
          final entries = listed.entries();
          if (entries.isEmpty) {
            listed.fail(
              '`environments` names the servers of the project, at least '
              'one.',
            );
          }
          return [
            for (final (name, described) in entries)
              ?problems.guard(
                () => EnvironmentSpec.read(
                  name,
                  described.map('Environment `$name`'),
                ),
              ),
          ];
        }) ??
        const <EnvironmentSpec>[];
    // The packages are generated from the schema of one server. Which one
    // is said here, once, so that no command can be pointed at another by a
    // slip of the hand.
    final pullFrom = environments.isEmpty
        ? null
        : problems.guard(() {
            final from = yaml
                .need(
                  'pullFrom',
                  'A spec with `environments` needs `pullFrom`: the name of '
                      'the environment the schema is pulled from and the '
                      'packages are generated for.',
                )
                .located();
            final names = [for (final it in environments) it.name];
            if (!names.contains(from.value)) {
              throw GenerationException(
                '`pullFrom`: there is no environment `$from`. Known: '
                '${names.map((name) => '`$name`').join(', ')}.',
                span: from.span,
                hint: didYouMean(from.value, names),
              );
            }
            return from.value;
          });
    final structs = readStructs(yaml['structs'], problems);
    // A struct that did not read is reported once, where it is: the columns
    // that name it are not told it is missing.
    final declaredStructs = {
      for (final (name, _)
          in problems.guard<List<(SpecText, SpecNode)>?>(
                () => yaml['structs']?.map().entries(),
              ) ??
              const <(SpecText, SpecNode)>[])
        name.value,
    };
    final schema = problems.guard<DeclaredSchema?>(
      () => switch (yaml['schema']) {
        null => null,
        final SpecMap inline => DeclaredSchema.read(inline.map('Schema')),
        final node => () {
          final path = node.located();
          if (readFile == null) {
            node.fail('`schema`: there is no directory to read `$path` from.');
          }
          final file = readFile(path);
          return DeclaredSchema.read(
            readSpec(
              file.source,
              problems: problems,
              sourceUrl: file.url,
              what: 'The schema',
            ),
            path: path.value,
          );
        }(),
      },
    );
    final settings = problems.guard<DeclaredSettings?>(() {
      DeclaredSettings read(SpecMap map, {String? path}) =>
          DeclaredSettings.read(
            map,
            path: path,
            environments: {for (final it in environments) it.name},
            readText: readFile == null ? null : (path) => readFile(path).source,
          );
      switch (yaml['settings']) {
        case null:
          return null;
        case final SpecMap inline:
          return read(inline.map('Settings'));
        case final node:
          final path = node.located();
          if (readFile == null) {
            node.fail(
              '`settings`: there is no directory to read `$path` from.',
            );
          }
          final file = readFile(path);
          return read(
            readSpec(
              file.source,
              problems: problems,
              sourceUrl: file.url,
              what: 'Settings',
            ),
            path: path.value,
          );
      }
    });
    final notes = <Problem>[];
    TableSpec inherit(TableSpec table, List<BucketSpec> buckets) =>
        table.inherit(
          schema?.table(table.id),
          buckets: {for (final bucket in buckets) bucket.id},
          problems: problems,
          notes: notes,
        );
    // Next to `packages` a function is described once, at the top, whether
    // or not a package calls it.
    final sharedFunctionIds = <String>{};
    final sharedFunctions = <FunctionSpec>[];
    if (many) {
      final listed = problems.guard(
        () => yaml['functions']?.map('`functions`').entries(),
      );
      for (final (id, node) in listed ?? const <(SpecText, SpecNode)>[]) {
        sharedFunctionIds.add(id.value);
        final function = problems.guard(
          () => FunctionSpec.read(
            id,
            node.mapOrEmpty('Function `$id`'),
            problems,
            inherit: inherit,
          ),
        );
        if (function != null) sharedFunctions.add(function);
      }
    }
    final sharedWorkspace = problems.guard(
      () => yaml['workspace']?.boolean(),
    );
    final sharedTesting = problems.guard(() => yaml['testing']?.boolean());
    final sharedCheckValues = problems.guard(
      () => yaml['checkValues']?.boolean(),
    );

    // The settings of a package and what it holds are one mapping when the
    // spec lists several packages, and two when it describes one: `package`
    // and the spec itself.
    Spec described(SpecText name, SpecMap settings, SpecMap holder) {
      final at = 'Package `$name`';
      if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name.value)) {
        throw GenerationException(
          '$at: the name of a package is lower case letters, digits and '
          'underscores, and starts with a letter.',
          span: name.span,
        );
      }
      final description = problems.guard(
        () => settings['description']?.text(),
      );
      final directory = problems.guard(() => settings['directory']?.text());
      final isWorkspaceMember = problems.guard(
        () => settings['workspace']?.boolean(),
      );
      final hasTesting = problems.guard(() => settings['testing']?.boolean());
      final checksValues = problems.guard(
        () => settings['checkValues']?.boolean(),
      );
      final target = problems.guard(() => _target(settings['target']));
      final tables = [
        for (final (id, node)
            in holder['tables']?.map().entries() ??
                const <(SpecText, SpecNode)>[])
          ?problems.guard(
            () => Spec._table(id, node.mapOrEmpty('Table `$id`')),
          ),
      ];
      final buckets = [
        for (final (id, node)
            in holder['buckets']?.map().entries() ??
                const <(SpecText, SpecNode)>[])
          ?problems.guard(
            () => BucketSpec.read(id, node.mapOrEmpty('Bucket `$id`')),
          ),
      ];
      final vectors = [
        for (final (id, node)
            in holder['vectors']?.map('`vectors`').entries() ??
                const <(SpecText, SpecNode)>[])
          ?problems.guard(
            () => VectorCollectionSpec.read(
              id,
              node.map('Vector collection `$id`'),
            ),
          ),
      ];
      final authNode = holder['auth']?.map('`auth`');
      final auth = authNode == null
          ? null
          : problems.guard(() => AuthSpec.read(authNode));
      final teamsNode = holder['teams']?.mapOrEmpty('`teams`');
      final teams = teamsNode == null
          ? null
          : problems.guard(() {
              // A server package manages teams with its key, signed in as
              // nobody.
              if (authNode == null && target != Target.server) {
                throw GenerationException(
                  '$at: `teams` needs `auth` in the same package. Accepting '
                  'an invitation signs the user in, and the members are '
                  'accounts.',
                  span: teamsNode.span,
                );
              }
              final teams = TeamsSpec.read(teamsNode);
              if (teams.readOnly && target != Target.server) {
                throw GenerationException(
                  '$at: `teams.readOnly` is for the teams of the project, '
                  'managed with an API key in a package with `target: '
                  'server`. The client of the teams of the signed-in user '
                  'changes only what that user may change.',
                  span: teamsNode['readOnly']?.span ?? teamsNode.span,
                );
              }
              return teams;
            });
      final messagingNode = holder['messaging']?.map('`messaging`');
      final messaging = messagingNode == null
          ? null
          : problems.guard(
              () => MessagingSpec.read(
                messagingNode,
                server: target == Target.server,
              ),
            );
      final usersNode = holder['users']?.mapOrEmpty('`users`');
      final users = usersNode == null
          ? null
          : problems.guard(() {
              if (target != Target.server) {
                throw GenerationException(
                  '$at: `users` manages the users of the project with an API '
                  'key, and belongs to a package with `target: server`. The '
                  'account of the signed-in user is `auth`.',
                  span: usersNode.span,
                );
              }
              return UsersSpec.read(usersNode);
            });
      final functionsNode = holder['functions'];
      final List<FunctionSpec> functions;
      if (many && functionsNode is SpecList) {
        // The functions of the top of the spec this package calls, by id.
        functions = [];
        final named = <String>{};
        for (final item in functionsNode.items) {
          final called = problems.guard(() {
            final id = item.located();
            if (!named.add(id.value)) {
              item.fail('$at names function `$id` twice.');
            }
            if (!sharedFunctionIds.contains(id.value)) {
              item.fail(
                '$at, `functions`: the spec describes no function `$id`. A '
                'list names functions described under `functions` at the '
                'top of the spec.',
                hint: didYouMean(id.value, sharedFunctionIds),
              );
            }
            final function = sharedFunctions
                .where((function) => function.id == id.value)
                .firstOrNull;
            if (function != null && function.routes.isEmpty) {
              item.fail(
                '$at, `functions`: function `$id` has no `routes`, so a '
                'client of it would have nothing to call. Only the server '
                'starts it: leave it out of the package.',
              );
            }
            return function;
          });
          if (called != null) functions.add(called);
        }
      } else {
        functions = [
          for (final (id, node)
              in functionsNode?.map('`functions`').entries() ??
                  const <(SpecText, SpecNode)>[])
            ?problems.guard(() {
              if (many && sharedFunctionIds.contains(id.value)) {
                throw GenerationException(
                  '$at: function `$id` is described under `functions` at '
                  'the top of the spec too. Describe it once, there, and '
                  'name it here: `functions: [$id]`.',
                  span: id.span,
                );
              }
              return FunctionSpec.read(
                id,
                node.mapOrEmpty('Function `$id`'),
                problems,
                inherit: inherit,
              );
            }),
        ];
      }
      final noFunctions = switch (functionsNode) {
        null => true,
        SpecList(:final items) => items.isEmpty,
        final node => problems.guard(() => node.map().isEmpty) ?? false,
      };
      if (target == Target.server) {
        _checkServer(at, holder, tables, buckets, problems);
      } else {
        _checkFlutter(at, tables, buckets, problems);
      }
      if ((holder['tables']?.map().isEmpty ?? true) &&
          (holder['buckets']?.map().isEmpty ?? true) &&
          (holder['vectors']?.map().isEmpty ?? true) &&
          authNode == null &&
          messagingNode == null &&
          usersNode == null &&
          (target != Target.server || teamsNode == null) &&
          noFunctions) {
        throw GenerationException(
          target == Target.server
              ? '$at needs a `tables` mapping, a `buckets` mapping, a `users` '
                    'mapping, a `messaging` mapping, a `teams` mapping, a '
                    '`functions` mapping, a `vectors` mapping, or several of '
                    'them.'
              : '$at needs a `tables` mapping, a `buckets` mapping, an '
                    '`auth` mapping, a `messaging` mapping, a `functions` '
                    'mapping, a `vectors` mapping, or several of them.',
          span: name.span,
        );
      }
      return Spec(
        auth: auth,
        users: users,
        teams: teams,
        messaging: messaging,
        functions: functions,
        appwrite: appwrite.value,
        appwriteSpan: appwrite.span,
        endpoint: endpoint,
        project: project,
        database: database,
        environments: environments,
        snapshot: snapshot,
        packageName: name.value,
        packageDescription: description ?? 'Generated Appwrite data client.',
        directory: directory ?? name.value,
        isWorkspaceMember: isWorkspaceMember ?? sharedWorkspace ?? false,
        hasTesting: hasTesting ?? sharedTesting ?? false,
        checksValues: checksValues ?? sharedCheckValues ?? false,
        target: target ?? Target.flutter,
        tables: [for (final table in tables) inherit(table, buckets)],
        buckets: buckets,
        vectors: vectors,
        structs: structs,
        span: name.span,
      );
    }

    final packages = <Spec>[];
    if (single) {
      final package = problems.guard(() {
        final settings =
            yaml
                .need('package', 'The spec needs a `package` mapping.')
                .map('`package`')
              ..keys(
                const {
                  'name',
                  'description',
                  'directory',
                  'workspace',
                  'testing',
                  'checkValues',
                  'target',
                },
                hints: const {
                  'output': 'It is called `directory`.',
                  ..._sourceHints,
                },
              );
        final name = settings
            .need('name', 'The spec needs a `name` value.')
            .located();
        final spec = described(name, settings, yaml);
        return spec;
      });
      if (package != null) packages.add(package);
    } else {
      final listed = problems.guard(
        () => yaml
            .need('packages', 'The spec needs a `packages` mapping.')
            .map()
            .entries(),
      );
      for (final (name, node) in listed ?? const <(SpecText, SpecNode)>[]) {
        final package = problems.guard(() {
          final settings = node.mapOrEmpty('Package `$name`')
            ..keys(
              const {
                'description', 'directory', 'workspace', 'testing', //
                'checkValues', 'target', //
                'tables', 'buckets', 'auth', 'teams', 'messaging', 'users', //
                'functions', 'vectors',
              },
              hints: const {
                'output': 'It is called `directory`.',
                ..._sourceHints,
              },
            );
          final spec = described(name, settings, settings);
          return spec;
        });
        if (package != null) packages.add(package);
      }
      if (listed != null && listed.isEmpty) {
        problems.add(
          Problem('The spec lists no packages.', span: yaml['packages']?.span),
        );
      }
    }
    // What a function described at the top takes from a package when it is
    // generated: the server and the structs, which the packages share.
    final holder = Spec(
      appwrite: appwrite.value,
      appwriteSpan: appwrite.span,
      endpoint: endpoint,
      project: project,
      database: database,
      environments: environments,
      snapshot: snapshot,
      packageName: '',
      packageDescription: '',
      directory: '',
      tables: const [],
      structs: structs,
      target: Target.server,
    );
    final functionOwners = _ownersOf(packages, sharedFunctions, holder);
    final everyFunction = [
      for (final (_, function) in functionOwners) function,
    ];
    // The package of a function is a package of the project as much as a
    // client is: it has its own directory and its own name.
    final directories = <String>{};
    final names = <String>{};
    final listed = <(String, String, SourceSpan?)>[
      for (final package in packages)
        (package.packageName, p.normalize(package.directory), package.span),
      for (final function in everyFunction)
        if (function.package case final served?)
          (served.name, p.normalize(served.directory), served.span),
    ];
    // A package inside another one would lose its files when the generator
    // rewrites the directories the outer one owns.
    for (final (_, inner, span) in listed) {
      for (final (_, outer, _) in listed) {
        if (p.isWithin(outer, inner)) {
          problems.add(
            Problem(
              'The package in `$inner` is inside the package in `$outer`. '
              'Give each package a directory of its own.',
              span: span,
            ),
          );
        }
      }
    }
    for (final (name, directory, span) in listed) {
      if (!directories.add(directory)) {
        problems.add(
          Problem(
            'Two packages are written to the same directory `$directory`.',
            span: span,
          ),
        );
      }
      if (!names.add(name)) {
        problems.add(Problem('Two packages are named `$name`.', span: span));
      }
    }
    final served = <String>{};
    for (final function in everyFunction) {
      if (function.package == null || served.add(function.id)) continue;
      problems.add(
        Problem(
          'Function `${function.id}` is given `package` twice. One '
          'function is one package: describe it once, under `functions` at '
          'the top of the spec, and name it in the packages that call it.',
          span: function.package!.span,
        ),
      );
    }
    final jsonColumns = [
      for (final package in packages)
        for (final table in package.tables) ...table.json.values,
      for (final function in everyFunction) ...[
        ...function.values,
        for (final table in function.uses) ...table.json.values,
      ],
    ];
    // A struct of the schema is used whether or not a package has the table.
    final reported = {for (final column in jsonColumns) column.span};
    for (final table in schema?.tables ?? const <DeclaredTable>[]) {
      for (final column in table.columns) {
        if (column.json case final json? when reported.add(json.span)) {
          jsonColumns.add(json);
        }
      }
    }
    final unknownStructs = <SourceSpan?>{};
    for (final column in jsonColumns) {
      final name = column.struct;
      if (name == null || declaredStructs.contains(name)) continue;
      // Several packages take a column from the one line of the schema.
      if (column.span != null && !unknownStructs.add(column.span)) continue;
      problems.add(
        Problem(
          'There is no struct `$name`. Describe it under `structs`.',
          span: column.span,
          hint: didYouMean(name, declaredStructs),
        ),
      );
    }
    final vectorCollections = [
      for (final package in packages) ...package.vectors,
    ];
    for (final collection in vectorCollections) {
      if (declaredStructs.contains(collection.metadata)) continue;
      problems.add(
        Problem(
          'Vector collection `${collection.id}`: there is no struct '
          '`${collection.metadata}`. Describe it under `structs`.',
          span: collection.span,
          hint: didYouMean(collection.metadata, declaredStructs),
        ),
      );
    }
    final used = reachableStructs([
      ...jsonColumns.map((column) => column.struct).nonNulls,
      for (final collection in vectorCollections) collection.metadata,
    ], structs);
    for (final struct in structs) {
      if (used.contains(struct.name)) continue;
      problems.add(
        Problem(
          'Struct `${struct.name}` is used by nothing: no `json` of a table, '
          'no route of a function and no metadata of a vector collection '
          'names it, and no struct that one names. Remove it, or name it.',
          span: struct.span,
        ),
      );
    }
    // A role in a team is the choice of the project, as the spec declares it:
    // one written wrong in a permission would give the rights to nobody.
    final teamRoles = {
      for (final package in packages) ...?package.teams?.roles,
    };
    if (teamRoles.isNotEmpty) {
      for (final package in packages) {
        for (final policy in [
          for (final table in package.tables) table.permissions,
          for (final bucket in package.buckets) bucket.permissions,
        ].nonNulls) {
          for (final role in policy.teamRoles) {
            if (teamRoles.contains(role.value)) continue;
            problems.add(
              Problem(
                'The permissions name the role `$role` in a team, and '
                '`teams.roles` does not list it. Known roles: '
                '${teamRoles.join(', ')}.',
                span: role.span,
                hint: didYouMean(role.value, teamRoles),
              ),
            );
          }
        }
      }
    }
    final usesTables = [
      for (final function in everyFunction)
        if (function.uses.isNotEmpty) function,
    ];
    final pulledDatabase = environments
        .where((environment) => environment.name == pullFrom)
        .firstOrNull
        ?.database;
    if (database == null && pulledDatabase == null) {
      for (final function in usesTables) {
        problems.add(
          Problem(
            'Function `${function.id}` uses tables, and the spec names no '
            '`database`: the clients need the id of the database of the '
            'tables.',
            span: function.span,
          ),
        );
      }
    }
    if (usesTables.isNotEmpty ||
        packages.any((package) => package.tables.isNotEmpty)) {
      for (final environment in environments) {
        if (environment.database != null) continue;
        problems.add(
          Problem(
            'Environment `${environment.name}` needs `database`: the spec '
            'has tables, and they are read from a database.',
            span: environment.span,
          ),
        );
      }
    }
    problems.throwIfAny();
    return ProjectSpec(
      appwrite: appwrite.value,
      awgen: awgen,
      endpoint: endpoint,
      project: project,
      database: database,
      snapshot: snapshot,
      packages: packages,
      functions: sharedFunctions,
      holder: holder,
      environments: environments,
      pullFrom: pullFrom,
      schema: schema,
      settings: settings,
      notes: [
        ...notes,
        for (final package in packages)
          for (final table in package.tables) ..._idOnlyNotes(table),
      ],
    );
  }

  /// A note for each relationship of [table] written as a map without
  /// `columns`, which reads the id of the related row and none of its
  /// columns.
  static Iterable<Problem> _idOnlyNotes(TableSpec table) sync* {
    yield* _idOnly(table.id, table.relations);
    for (final query in table.queries) {
      yield* _idOnly('${table.id}.${query.name}', query.relations);
    }
  }

  static Iterable<Problem> _idOnly(
    String path,
    Map<String, RelationLoad> relations,
  ) sync* {
    for (final MapEntry(:key, value: load) in relations.entries) {
      final here = '$path.$key';
      if (load.mode == RelationLoadMode.columns && load.columns.isEmpty) {
        yield Problem(
          'Relationship `$here` has no `columns`: of the related row only the '
          r'id is read. List the columns to read, or write `columns: [$id]` '
          'when the id is what you need.',
          span: load.span,
        );
      }
      yield* _idOnly(here, load.relations);
    }
  }

  /// The Appwrite release line the packages are generated for.
  final String appwrite;

  /// The versions of awgen the spec allows; null for any.
  final VersionConstraint? awgen;

  /// The API endpoint of the server the schema is pulled from.
  final String? endpoint;

  /// The id of the project the schema is pulled from.
  final String? project;

  /// The id of the database the tables belong to.
  final String? database;

  /// The path of the schema snapshot, relative to the spec. One snapshot
  /// holds the tables of every package.
  final String snapshot;

  /// The packages to generate.
  final List<Spec> packages;

  /// The functions described at the top of the spec, next to `packages`:
  /// each once, whether or not a package calls it. A package that names one
  /// has it among its own functions too.
  final List<FunctionSpec> functions;

  /// What a function of [functions] takes from a package when its own
  /// package is generated: the server and the structs. Null when there are
  /// none.
  final Spec? holder;

  /// What the server has to have, when the spec says so: the `schema` key.
  final DeclaredSchema? schema;

  /// How the project is to be set up, when the spec says so: the `settings`
  /// key.
  final DeclaredSettings? settings;

  /// What is not wrong in the spec but can be better.
  final List<Problem> notes;

  /// The servers of the project, when the spec names several under
  /// `environments`. Empty when it describes one at the top.
  final List<EnvironmentSpec> environments;

  /// The name of the one of [environments] the schema is pulled from and the
  /// packages are generated for. Null when there are none.
  final String? pullFrom;

  /// The id of the database of the tables of the server the packages are
  /// generated for: `database`, or that of the environment of `pullFrom`.
  String? get generatedDatabase =>
      database ??
      environments
          .where((environment) => environment.name == pullFrom)
          .firstOrNull
          ?.database;

  /// The packages, and for each function with `uses` the server package
  /// of its tables: everything whose queries run against the tables.
  List<Spec> get querySpecs => [
    for (final package in packages) package,
    for (final (owner, function) in functionOwners)
      if (function.uses.isNotEmpty)
        Spec.ofUses(owner, function, generatedDatabase ?? ''),
  ];

  /// The ids of the tables of every package, each once, in order of first
  /// mention.
  List<String> get tableIds => {
    for (final package in packages)
      for (final table in package.tables) table.id,
    for (final function in allFunctions)
      for (final table in function.uses) table.id,
  }.toList();

  /// The ids of the buckets of every package, each once, in order of first
  /// mention.
  List<String> get bucketIds => {
    for (final package in packages)
      for (final bucket in package.buckets) bucket.id,
    for (final function in allFunctions)
      for (final bucket in function.usedBuckets) bucket.id,
  }.toList();

  /// The collections of VectorsDB of every package, each once, in order of
  /// first mention.
  List<({String database, String id})> get vectorCollections => {
    for (final package in packages)
      for (final collection in package.vectors)
        (database: collection.database, id: collection.id),
  }.toList();

  /// The functions whose own package the spec describes, with `package`.
  List<FunctionSpec> get functionPackages => [
    for (final function in allFunctions)
      if (function.package != null) function,
  ];

  /// Every function the spec describes, each once: those of the packages,
  /// then those described at the top.
  List<FunctionSpec> get allFunctions => [
    for (final (_, function) in functionOwners) function,
  ];

  /// Each of [allFunctions] with the package it takes the server and the
  /// structs from: the one that describes it, or [holder] for a function
  /// described at the top.
  List<(Spec, FunctionSpec)> get functionOwners =>
      _ownersOf(packages, functions, holder);

  static List<(Spec, FunctionSpec)> _ownersOf(
    List<Spec> packages,
    List<FunctionSpec> shared,
    Spec? holder,
  ) => [
    for (final package in packages)
      for (final function in package.functions)
        if (!shared.any((other) => identical(other, function)))
          (package, function),
    if (holder != null)
      for (final function in shared) (holder, function),
  ];
}

/// Where a generated package runs.
enum Target {
  /// In a Flutter app, on the client SDK `appwrite` and `appwrite_typed`.
  flutter,

  /// On a server or in a function, on the server SDK `dart_appwrite` and
  /// `appwrite_typed_server`.
  server;

  /// Whether the package runs on a server.
  bool get isServer => this == server;
}

/// The [Target] [node] names: `flutter`, `server`, or none for `flutter`.
Target? _target(SpecNode? node) {
  if (node == null) return null;
  final name = node.text();
  for (final target in Target.values) {
    if (target.name == name) return target;
  }
  throw GenerationException(
    '`target` is `flutter` or `server`, not `$name`.',
    span: node.span,
  );
}

/// What a package that runs on a server cannot hold: the parts of the spec
/// that only a Flutter app has.
void _checkServer(
  String at,
  SpecMap holder,
  List<TableSpec> tables,
  List<BucketSpec> buckets,
  Problems problems,
) {
  for (final (key, what) in const [
    ('auth', 'the account of the user'),
  ]) {
    if (holder[key] case final node?) {
      problems.add(
        Problem(
          '$at runs on a server: `$key`, $what, belongs to a package with '
          '`target: flutter`.',
          span: node.span,
        ),
      );
    }
  }
  for (final bucket in buckets) {
    if (bucket.operations.contains('watch')) {
      problems.add(
        Problem(
          '$at runs on a server: bucket `${bucket.id}` cannot `watch` files. '
          'Realtime belongs to a package with `target: flutter`.',
          span: bucket.span,
        ),
      );
    }
  }
  checkServerTables(at, tables, problems, files: true);
}

/// What a table that runs on a server cannot have: Realtime, and `files`
/// unless [files] says the package has bucket clients for them. [at] says
/// where the tables are.
void checkServerTables(
  String at,
  List<TableSpec> tables,
  Problems problems, {
  bool files = false,
}) {
  for (final table in tables) {
    if (!files && table.files.isNotEmpty) {
      problems.add(
        Problem(
          '$at: table `${table.id}` cannot declare `files`, which point at '
          'the bucket clients of a package. A function has them only with '
          '`uses.buckets`.',
          span: table.span,
        ),
      );
    }
    if (table.operations.any(const {'watch', 'live'}.contains) ||
        table.streams.isNotEmpty ||
        table.liveQueries.isNotEmpty) {
      problems.add(
        Problem(
          '$at runs on a server: table `${table.id}` cannot `watch` rows, '
          'keep lists of them `live`, or declare `streams` or `liveQueries`. '
          'Realtime belongs to a package with `target: flutter`.',
          span: table.span,
        ),
      );
    }
  }
}

/// What a package for a Flutter app cannot hold: the operations on many
/// rows and on the permissions of a row, which need an API key.
void _checkFlutter(
  String at,
  List<TableSpec> tables,
  List<BucketSpec> buckets,
  Problems problems,
) {
  for (final bucket in buckets) {
    if (bucket.operations.contains('tokens')) {
      problems.add(
        Problem(
          '$at: bucket `${bucket.id}` lists `tokens`. File tokens are made '
          'with an API key and belong to a package with `target: server`.',
          span: bucket.span,
        ),
      );
    }
  }
  for (final table in tables) {
    final bulk = TableSpec.bulkOperations.where(table.operations.contains);
    if (bulk.isNotEmpty) {
      problems.add(
        Problem(
          '$at: table `${table.id}` lists '
          '${bulk.map((key) => '`$key`').join(', ')}. '
          'The operations on many rows need an API key and belong to a '
          'package with `target: server`.',
          span: table.span,
        ),
      );
    }
    final permissions = TableSpec.serverOperations
        .where((key) => !TableSpec.bulkOperations.contains(key))
        .where(table.operations.contains);
    for (final key in permissions) {
      problems.add(
        Problem(
          '$at: table `${table.id}` lists `$key`. Reading and '
          'replacing the permissions of a row needs an API key and belongs '
          'to a package with `target: server`; a Flutter client sets them '
          'with `create`, `update` and `upsert`.',
          span: table.span,
        ),
      );
    }
  }
}

/// The declarative description of one generated package.
class Spec {
  /// Creates a [Spec].
  const Spec({
    required this.appwrite,
    required this.endpoint,
    required this.project,
    required this.database,
    required this.snapshot,
    required this.packageName,
    required this.packageDescription,
    required this.directory,
    required this.tables,
    this.isWorkspaceMember = false,
    this.hasTesting = false,
    this.checksValues = false,
    this.target = Target.flutter,
    this.buckets = const [],
    this.vectors = const [],
    this.structs = const [],
    this.auth,
    this.users,
    this.teams,
    this.messaging,
    this.functions = const [],
    this.eventTables = const {},
    this.environments = const [],
    this.isOfFunction = false,
    this.appwriteSpan,
    this.span,
  });

  /// The package with `target: server` of the tables [function] of [owner]
  /// uses, in the database [database]: what the package of the function
  /// takes its table clients from.
  ///
  /// A table takes a struct as a server package does, with `Option`, and a
  /// route as a function does, so a struct used by both is refused.
  factory Spec.ofUses(Spec owner, FunctionSpec function, String database) {
    final ofRoutes = reachableStructs([
      for (final value in function.values) ?value.struct,
    ], owner.structs);
    final ofTables = reachableStructs([
      for (final table in function.uses)
        for (final json in table.json.values) ?json.struct,
    ], owner.structs);
    for (final name in ofRoutes.intersection(ofTables)) {
      throw GenerationException(
        'Function `${function.id}`: struct `$name` is used by a route and by '
        'a table of `uses`, which the function would take in two forms. '
        'Describe the column with a struct of its own.',
        span: function.span,
      );
    }
    return Spec(
      appwrite: owner.appwrite,
      endpoint: owner.endpoint,
      project: owner.project,
      database: database,
      snapshot: owner.snapshot,
      packageName: function.package!.name,
      packageDescription: '',
      directory: '',
      tables: function.uses,
      buckets: function.usedBuckets,
      users: function.usedUsers,
      messaging: function.usedMessaging,
      teams: function.usedTeams,
      structs: [
        for (final struct in owner.structs)
          if (ofTables.contains(struct.name)) struct,
      ],
      target: Target.server,
      isOfFunction: true,
      eventTables: {for (final events in function.events) events.table},
    );
  }

  /// Parses a spec that describes exactly one package.
  factory Spec.fromYaml(String source, {Uri? sourceUrl}) {
    final packages = ProjectSpec.fromYaml(
      source,
      sourceUrl: sourceUrl,
    ).packages;
    if (packages.length != 1) {
      throw GenerationException(
        'The spec describes ${packages.length} packages, expected one.',
      );
    }
    return packages.single;
  }

  /// The Appwrite release line the package is generated for.
  final String appwrite;

  /// Where the release line is written in the spec file.
  final SourceSpan? appwriteSpan;

  /// Where the package is named in the spec file.
  final SourceSpan? span;

  /// The API endpoint of the server the schema is pulled from.
  final String? endpoint;

  /// The id of the project the schema is pulled from.
  final String? project;

  /// The id of the database the tables belong to.
  final String? database;

  /// The path of the schema snapshot, relative to the spec.
  final String snapshot;

  /// The name of the generated package.
  final String packageName;

  /// The description of the generated package.
  final String packageDescription;

  /// The directory of the generated package, relative to the spec.
  final String directory;

  /// Whether the package is a member of a pub workspace: its manifest then
  /// says `resolution: workspace`.
  final bool isWorkspaceMember;

  /// Whether the package has a `testing.dart` with models filled in for the
  /// tests of the application.
  final bool hasTesting;

  /// Whether the clients of tables check the values of a write against the
  /// limits of their columns before they send it.
  final bool checksValues;

  /// Where the package runs: in a Flutter app or on a server.
  final Target target;

  /// The tables to generate code for.
  final List<TableSpec> tables;

  /// The storage buckets to generate clients for.
  final List<BucketSpec> buckets;

  /// The collections of VectorsDB to generate clients for.
  final List<VectorCollectionSpec> vectors;

  /// The structs of the spec: every one of them, whichever package uses it.
  final List<StructSpec> structs;

  /// The client of the account of the user, when the package has one.
  final AuthSpec? auth;

  /// The client of the users of the project, when the package has one.
  final UsersSpec? users;

  /// The client of the teams, when the package has one.
  final TeamsSpec? teams;

  /// The client of the messaging topics, when the package has one.
  final MessagingSpec? messaging;

  /// The functions of the project the package calls.
  final List<FunctionSpec> functions;

  /// The tables whose row events a function takes (`events` of a function):
  /// their rows get the model events carry, as for `watch`.
  final Set<String> eventTables;

  /// The servers of the project, when the spec names several. Empty when it
  /// describes one at the top.
  final List<EnvironmentSpec> environments;

  /// Whether this is what a function uses, made by [Spec.ofUses], and not a
  /// package of the spec.
  final bool isOfFunction;

  /// The database a client of a table works with unless it is given another:
  /// the one the spec names, when it is the same on every server. Null for
  /// the clients of a function, which takes it from its environment.
  String? get defaultDatabase {
    if (isOfFunction) return null;
    if (environments.isEmpty) return database;
    final databases = {for (final it in environments) it.database};
    return databases.length == 1 ? databases.single : null;
  }

  /// Reads the table [id] of `uses.tables` of the function [function]:
  /// the list of its operations, or the settings of a table of a package
  /// with `target: server`, which must list `operations` unless they say
  /// `client: false`.
  static TableSpec readUsedTable(
    String function,
    SpecText id,
    SpecNode node,
  ) {
    final at = 'Function `$function`, `uses.tables.$id`';
    final TableSpec table;
    if (node case final SpecList list) {
      table = TableSpec(
        id: id.value,
        span: id.span,
        model: null,
        plural: null,
        operations: _operationNames(
          list,
          at,
          all: TableSpec.allOperations,
        ),
        columns: null,
        relations: const {},
        queries: const [],
      );
    } else {
      final yaml = node.map(at);
      table = _table(id, yaml);
      // A table only related to another has its models alone.
      if (!table.hasClient) return table;
      if (!yaml.contains('operations')) {
        yaml.fail(
          '$at needs `operations`: what the function does with the table. '
          'They give the key of the function its scopes, so none are '
          'assumed.',
        );
      }
    }
    if (table.operations.isEmpty) {
      throw GenerationException(
        '$at lists no operation. List what the function does with the '
        'table, or leave the table out of `uses`.',
        span: id.span,
      );
    }
    return table;
  }

  static TableSpec _table(SpecText id, SpecMap yaml) {
    final at = 'Table `$id`';
    yaml.keys(
      const {
        'model', 'plural', 'client', 'operations', 'columns', 'relations',
        'permissions', 'aggregates', 'files', 'json', 'convert', 'enums', //
        'queries', 'where', 'streams', 'liveQueries', 'row', 'createWith',
      },
      hints: const {
        'nested': 'It is called `createWith`.',
        'filter': 'It is called `where`.',
        'as': 'It is called `convert`.',
        'list':
            'Leave it out: the rows that decode are always returned, and '
            'the others are listed in `failures`.',
      },
    );
    // Each setting of a table is read on its own: a mistake in one of them
    // does not hide the mistakes in the others, or in the queries.
    final problems = yaml.problems;
    final queries = problems.guard(() => yaml['queries']?.map());
    final streams = problems.guard(() => yaml['streams']?.map());
    final liveQueries = problems.guard(() => yaml['liveQueries']?.map());
    final aggregates = problems.guard(() => yaml['aggregates']?.map());
    final hasClient = problems.guard(() => yaml['client']?.boolean()) ?? true;
    final row = problems.guard<String?>(
      () => switch (yaml['row']) {
        null => null,
        final node => _rowId(at, node),
      },
    );
    final operations = problems.guard(
      () => _operations(
        yaml,
        at,
        all: TableSpec.allOperations,
        byDefault: row == null
            ? TableSpec.defaultOperations
            : TableSpec.defaultRowOperations,
      ),
    );
    problems.guard(() {
      if (row == null || !(operations?.contains('list') ?? false)) return;
      yaml['operations']!.fail(
        '$at holds the one row `$row`, so it has no `list`: `get` reads the '
        'row.',
      );
    });
    final permissions = yaml['permissions'];
    problems
      ..guard(() {
        if (hasClient) return;
        if (permissions != null) {
          permissions.fail(
            '$at: `client: false` generates no write methods, so `permissions` '
            'has nothing to apply to.',
          );
        }
        if (yaml['where'] case final where?) {
          where.fail(
            '$at: `client: false` generates no read methods, so `where` has '
            'nothing to apply to.',
          );
        }
        if (aggregates != null) {
          aggregates.fail(
            '$at: `client: false` generates the models only, it cannot be '
            'combined with `aggregates`.',
          );
        }
        if (yaml['operations'] != null ||
            !(queries?.isEmpty ?? true) ||
            !(streams?.isEmpty ?? true) ||
            !(liveQueries?.isEmpty ?? true)) {
          yaml['client']!.fail(
            '$at: `client: false` generates the models only, it cannot be '
            'combined with `operations`, `queries`, `streams` or '
            '`liveQueries`.',
          );
        }
      })
      ..guard(() {
        if (streams == null || streams.isEmpty || !hasClient) return;
        if (!(operations ?? const <String>{}).contains('watch')) {
          yaml['streams']!.fail(
            '$at: `streams` watch rows through Realtime, so they need `watch` '
            'in `operations`: it gives the client the `Realtime` the streams '
            'use.',
          );
        }
      })
      ..guard(() {
        final offered = operations ?? const <String>{};
        final live = offered.contains('live')
            ? (yaml['operations']!, '`live` keeps')
            : liveQueries != null && !liveQueries.isEmpty && hasClient
            ? (yaml['liveQueries']!, '`liveQueries` keep')
            : null;
        if (live == null) return;
        final (node, what) = live;
        if (row != null) {
          node.fail(
            '$at holds the one row `$row`, and $what a list up to date. '
            'Follow the row with `watch`.',
          );
        }
        if (!offered.containsAll(const ['list', 'watch'])) {
          node.fail(
            '$at: $what a list up to date by the events of Realtime, and '
            'this needs `list` and `watch` in `operations`.',
          );
        }
      });
    final table = TableSpec(
      id: id.value,
      span: id.span,
      row: row,
      model: problems.guard<String?>(() => yaml['model']?.text()),
      plural: problems.guard<String?>(() => yaml['plural']?.text()),
      operations: hasClient ? operations ?? const {} : const {},
      permissions: problems.guard<PermissionPolicy?>(
        () => PermissionPolicy.read(at, permissions),
      ),
      where: problems.guard(() => _where(yaml, at)) ?? const [],
      columns: problems.guard<List<SpecText>?>(() => _columns(yaml)),
      files:
          problems.guard(
            () => switch (yaml['files']) {
              null => const <String, SpecText>{},
              final SpecMap files => {
                for (final (column, bucket) in files.entries())
                  column.value: SpecText(bucket.name(), column.span),
              },
              final other => other.fail(
                '$at: `files` must map column keys to bucket ids.',
              ),
            },
          ) ??
          const {},
      json: {
        for (final (column, node)
            in problems.guard<List<(SpecText, SpecNode)>?>(
                  () => yaml['json']?.map().entries(),
                ) ??
                const <(SpecText, SpecNode)>[])
          column.value: ?problems.guard(
            () => JsonSpec.read(id.value, column, node),
          ),
      },
      conversions: {
        for (final (column, node)
            in problems.guard<List<(SpecText, SpecNode)>?>(
                  () => yaml['convert']?.map().entries(),
                ) ??
                const <(SpecText, SpecNode)>[])
          column.value: ?problems.guard(
            () => ConversionSpec.read(id.value, column, node),
          ),
      },
      enums: {
        for (final (column, node)
            in problems.guard<List<(SpecText, SpecNode)>?>(
                  () => yaml['enums']?.map().entries(),
                ) ??
                const <(SpecText, SpecNode)>[])
          column.value: ?problems.guard(
            () => OwnEnumSpec.read(id.value, column, node),
          ),
      },
      createWith:
          problems.guard(() {
            final names = _names(yaml, 'createWith');
            final seen = <String>{};
            for (final name in names) {
              if (seen.add(name.value)) continue;
              throw GenerationException(
                '$at, `createWith`: `$name` is listed twice.',
                span: name.span,
              );
            }
            return names;
          }) ??
          const [],
      aggregates: [
        for (final (name, node)
            in problems.guard<List<(SpecText, SpecNode)>?>(
                  () => aggregates?.entries(),
                ) ??
                const <(SpecText, SpecNode)>[])
          ?problems.guard(() => _aggregate(id.value, name, node)),
      ],
      relations:
          problems.guard(() => _relations(id.value, yaml, isQuery: false)) ??
          const {},
      queries: [
        for (final (name, node)
            in problems.guard<List<(SpecText, SpecNode)>?>(
                  () => queries?.entries(),
                ) ??
                const <(SpecText, SpecNode)>[])
          ?problems.guard(() => _query(id.value, name, node)),
      ],
      streams: [
        for (final (name, node)
            in problems.guard<List<(SpecText, SpecNode)>?>(
                  () => streams?.entries(),
                ) ??
                const <(SpecText, SpecNode)>[])
          ?problems.guard(() => _stream(id.value, name, node)),
      ],
      liveQueries: [
        for (final (name, node)
            in problems.guard<List<(SpecText, SpecNode)>?>(
                  () => liveQueries?.entries(),
                ) ??
                const <(SpecText, SpecNode)>[])
          ?problems.guard(() => _liveQuery(id.value, name, node)),
      ],
    );
    problems.guard(() {
      if (table.hasClient && !table.reads && table.where.isNotEmpty) {
        yaml['where']!.fail(
          '$at: the client only writes rows, and `where` applies to reads.',
        );
      }
    });
    return table;
  }

  static AggregateSpec _aggregate(String table, SpecText name, SpecNode node) {
    final at = 'Aggregate `$table.$name`';
    final yaml = node.map(at)
      ..keys(const {
        'doc', 'model', 'select', 'where', 'groupBy', 'having', 'orderBy', //
        'joins',
      });
    final modelNode = yaml['model'];
    final model = switch (modelNode) {
      SpecScalar(value: final String model)
          when RegExp(r'^[A-Z][A-Za-z0-9]*$').hasMatch(model) =>
        model,
      _ => (modelNode ?? yaml).fail(
        '$at needs a `model`: the name of the class that holds its result, '
        'in UpperCamelCase.',
      ),
    };
    final select = yaml['select'];
    if (select is! SpecMap || select.isEmpty) {
      (select ?? yaml).fail(
        '$at needs `select`: what to compute, such as `count: count(*)`.',
      );
    }
    final groupBy = _names(yaml, 'groupBy');
    final having = _names(yaml, 'having');
    final orderBy = _orderBy(yaml, at);
    if (groupBy.isEmpty && (having.isNotEmpty || orderBy.isNotEmpty)) {
      yaml.fail(
        '$at has `having` or `orderBy` but no `groupBy`. Without groups '
        'there is one result, with nothing to pick from or to sort.',
      );
    }
    final aggregate = AggregateSpec(
      name: name.value,
      span: name.span,
      doc: (yaml['doc']?.text() ?? '').trim(),
      model: model,
      select: {
        for (final (alias, expression) in select.entries())
          alias.value: SpecText(expression.name(), alias.span),
      },
      where: _where(yaml, at),
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      joins: _joins(yaml, at),
    );
    return aggregate;
  }

  static QuerySpec _query(String table, SpecText name, SpecNode node) {
    final at = 'Query `$table.$name`';
    final yaml = node.map(at)
      ..keys(
        const {
          'doc', 'by', 'where', 'orderBy', 'model', 'columns', 'relations', //
          'limit', 'allRows', 'orCreate', 'joins',
        },
        hints: const {'all': 'It is called `allRows`.'},
      );
    final model = yaml['model']?.text();
    final columns = _columns(yaml);
    final relations = _relations(table, yaml, isQuery: true);
    final shaped = columns != null || yaml['relations'] != null;
    if (shaped && model == null) {
      yaml.fail(
        '$at chooses `columns` or `relations` of its own, so it needs a '
        '`model`: the name of the class that holds them.',
      );
    }
    if (model != null && !shaped) {
      yaml['model']!.fail(
        '$at has a `model` but no `columns` or `relations` of its own. '
        'Without them it returns the row model of the table.',
      );
    }
    final byNode = yaml['by'];
    final byId = byNode is SpecScalar && byNode.name() == r'$id';
    final by = switch (byNode) {
      null => const <SpecText>[],
      _ when byId => const <SpecText>[],
      final SpecScalar scalar => [scalar.located()],
      final SpecList list when !list.isEmpty => list.names(),
      _ => byNode.fail(
        '$at: `by` is `\$id`, the key of a column with a unique index, or a '
        'list of the columns of one.',
      ),
    };
    if ({for (final key in by) key.value}.length < by.length) {
      byNode!.fail('$at: `by` names a column twice.');
    }
    final orCreate = switch (yaml['orCreate']) {
      null || SpecScalar(value: false) => false,
      SpecScalar(value: true) && final node when byNode == null => node.fail(
        '$at: `orCreate` needs `by`, `\$id` or the columns of a unique index: '
        'it says which row to look for before creating one.',
      ),
      SpecScalar(value: true) && final node when model != null => node.fail(
        '$at: a created row comes back as the row model of the table, so a '
        'query with `orCreate` cannot have a `model` of its own.',
      ),
      SpecScalar(value: true) => true,
      final other => other.fail('$at: `orCreate` is `true` or `false`.'),
    };
    final where = _where(yaml, at);
    final orderBy = _orderBy(yaml, at);
    final isOne = byId || by.isNotEmpty;
    final one =
        '$at reads one row by '
        '${byId ? 'its id' : by.map((key) => '`$key`').join(' and ')}';
    if (isOne && (where.isNotEmpty || orderBy.isNotEmpty)) {
      byNode!.fail('$one, so it cannot have `where` or `orderBy`.');
    }
    if (byId && model == null && !orCreate) {
      byNode.fail(
        '$at reads one row by its id. Without a `model` of its own it would '
        'repeat the `get` operation of the client.',
      );
    }
    int count(SpecNode node, String key) => switch (node) {
      SpecScalar(:final int value) when value > 0 => value,
      _ => node.fail('$at: `$key` is a whole number above zero.'),
    };
    final limit = switch (yaml['limit']) {
      null => null,
      final node => count(node, 'limit'),
    };
    final pageSize = switch (yaml['allRows']) {
      null || SpecScalar(value: false) => null,
      SpecScalar(value: true) => 100,
      final SpecMap all => switch (_pageSize(all)) {
        null => 100,
        final node => count(node, 'pageSize'),
      },
      final other => other.fail(
        '$at: `allRows` is `true`, or `{pageSize: <rows>}` to read by pages of '
        'another size.',
      ),
    };
    if (isOne && (limit != null || pageSize != null)) {
      byNode!.fail('$one, so it cannot have `limit` or `allRows`.');
    }
    if (limit != null && pageSize != null) {
      yaml['limit']!.fail(
        '$at reads every row, so it has no `limit`. To read by pages of '
        'another size write `allRows: {pageSize: $limit}`.',
      );
    }
    final joins = _joins(yaml, at);
    if (joins.isNotEmpty && (byNode != null || orCreate)) {
      yaml['joins']!.fail(
        '$at: `joins` goes with a query that reads a page or every row, not '
        'with `by` or `orCreate`: a join can return a row more than once.',
      );
    }
    final query = QuerySpec(
      name: name.value,
      span: name.span,
      byId: byId,
      by: by,
      orCreate: orCreate,
      limit: limit,
      pageSize: pageSize,
      doc: (yaml['doc']?.text() ?? '').trim(),
      where: where,
      orderBy: orderBy,
      model: model,
      columns: columns,
      relations: relations,
      joins: joins,
    );
    return query;
  }

  static StreamSpec _stream(String table, SpecText name, SpecNode node) {
    final at = 'Stream `$table.$name`';
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name.value)) {
      throw GenerationException(
        '$at: a stream is a method of the client, named in lowerCamelCase, '
        'for example `watchUnpaidOrders`.',
        span: name.span,
      );
    }
    final yaml = node.map(at)
      ..keys(
        const {'doc', 'where'},
        hints: const {
          'orderBy': 'Events come as rows change: a stream has no order.',
          'limit': 'Events come as rows change: a stream has no limit.',
          'filter': 'It is called `where`.',
        },
      );
    final where = _where(yaml, at);
    if (where.isEmpty) {
      (yaml['where'] ?? yaml).fail(
        '$at needs `where`: without filters it would watch every row, as '
        'the `watch` operation of the client already does.',
      );
    }
    return StreamSpec(
      name: name.value,
      span: name.span,
      doc: (yaml['doc']?.text() ?? '').trim(),
      where: where,
    );
  }

  /// The most rows a live list shows: `liveRowsMaxLimit` of the runtime.
  static const _liveMaxLimit = 1000;

  static QuerySpec _liveQuery(String table, SpecText name, SpecNode node) {
    final at = 'Live query `$table.$name`';
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name.value)) {
      throw GenerationException(
        '$at: a live query is a method of the client, named in '
        'lowerCamelCase, for example `liveUnpaidOrders`.',
        span: name.span,
      );
    }
    const shape =
        'A live query gives the row model of the table: one with a shape of '
        'its own is not supported.';
    final yaml = node.map(at)
      ..keys(
        const {'doc', 'where', 'orderBy', 'limit'},
        hints: const {
          'filter': 'It is called `where`.',
          'model': shape,
          'columns': shape,
          'relations': shape,
          'joins':
              'A change of a joined row sends no event of this table, so the '
              'list would not follow it.',
          'by': 'Follow one row with the `watch` operation.',
          'allRows':
              'A live list shows the first rows, and more with `showMore`.',
        },
      );
    final limit = switch (yaml['limit']) {
      null => null,
      SpecScalar(:final int value) when value > 0 && value <= _liveMaxLimit =>
        value,
      final node => node.fail(
        '$at: `limit` says how many rows the list shows at first, from 1 to '
        '$_liveMaxLimit.',
      ),
    };
    return QuerySpec(
      name: name.value,
      span: name.span,
      doc: (yaml['doc']?.text() ?? '').trim(),
      where: _where(yaml, at),
      orderBy: _orderBy(yaml, at),
      limit: limit,
    );
  }

  static SpecNode? _pageSize(SpecMap all) =>
      (all..keys(const {'pageSize'}))['pageSize'];

  static List<Condition> _where(SpecMap yaml, String at) => [
    for (final item in yaml['where']?.list().items ?? const <SpecNode>[])
      Condition.read(item, at),
  ];

  static List<SpecText>? _columns(SpecMap yaml) => switch (yaml['columns']) {
    null => null,
    final SpecList list when !list.isEmpty => list.names(),
    final other => other.fail(
      '${yaml.subject}: `columns` must be a non-empty list of column keys.',
    ),
  };

  static Map<String, RelationLoad> _relations(
    String table,
    SpecMap yaml, {
    required bool isQuery,
  }) => switch (yaml['relations']) {
    null => const {},
    final node => _relationsOf(table, node, depth: 1, isQuery: isQuery),
  };

  /// The relationships under [node], which are [depth] levels away from
  /// the row read. [path] names the relationship [node] is under.
  static Map<String, RelationLoad> _relationsOf(
    String path,
    SpecNode node, {
    required int depth,
    required bool isQuery,
  }) => {
    for (final (key, value) in node.map().entries())
      key.value: _relation(
        '$path.$key',
        key,
        value,
        depth: depth,
        isQuery: isQuery,
      ),
  };

  static RelationLoad _relation(
    String path,
    SpecText key,
    SpecNode node, {
    required int depth,
    required bool isQuery,
  }) {
    final at = 'Relationship `$path`';
    RelationLoad short(RelationLoadMode mode) =>
        RelationLoad(mode, span: key.span);
    switch (node) {
      case SpecScalar(value: 'none'):
        return short(RelationLoadMode.none);
      case SpecScalar(value: 'id'):
        return short(RelationLoadMode.id);
      case SpecScalar(value: 'all'):
        return short(RelationLoadMode.all);
      case final SpecList columns when !columns.isEmpty:
        return RelationLoad(
          RelationLoadMode.columns,
          columns: columns.names(),
          span: key.span,
        );
      case final SpecMap yaml:
        yaml.keys(const {'columns', 'relations', 'where', 'orderBy', 'limit'});
        final columnsNode = yaml['columns'];
        final relationsNode = yaml['relations'];
        if (columnsNode == null && relationsNode == null) {
          yaml.fail(
            '$at: say what to read: `columns`, `relations` or both.',
          );
        }
        final mode = switch (columnsNode) {
          null => RelationLoadMode.columns,
          SpecScalar(value: 'all') => RelationLoadMode.all,
          SpecScalar(value: 'id') => RelationLoadMode.id,
          final SpecList list when !list.isEmpty => RelationLoadMode.columns,
          final other => other.fail(
            '$at: `columns` is `all`, `id` or a non-empty list of column '
            'keys of the related table.',
          ),
        };
        if (relationsNode != null && mode != RelationLoadMode.columns) {
          relationsNode.fail(
            '$at: `all` reads the related row as its own model and `id` '
            'reads no row, so neither takes `relations`. List the columns '
            'instead.',
          );
        }
        if (relationsNode != null && depth >= 2) {
          relationsNode.fail(
            '$at: the server loads two levels of related rows, and what is '
            'under `relations` here would be the third.',
          );
        }
        final where = _where(yaml, at);
        final orderBy = _orderBy(yaml, at);
        final limit = switch (yaml['limit']) {
          null => null,
          SpecScalar(:final int value) when value > 0 => value,
          final other => other.fail(
            '$at: `limit` is a whole number above zero.',
          ),
        };
        final hasOptions =
            where.isNotEmpty || orderBy.isNotEmpty || limit != null;
        if (hasOptions && depth > 1) {
          yaml.fail(
            '$at: `where`, `orderBy` and `limit` work on a relationship of '
            'the row being read only: the server refuses them deeper.',
          );
        }
        if (hasOptions && !isQuery) {
          yaml.fail(
            '$at: `where`, `orderBy` and `limit` belong to a named query: '
            'the row model of the table is also what `get` and the writes '
            'return, and the server applies them to lists only. Move them '
            'to a query with a `model`.',
          );
        }
        return RelationLoad(
          mode,
          columns: columnsNode is SpecList ? columnsNode.names() : const [],
          relations: relationsNode == null
              ? const {}
              : _relationsOf(
                  path,
                  relationsNode,
                  depth: depth + 1,
                  isQuery: isQuery,
                ),
          where: where,
          orderBy: orderBy,
          limit: limit,
          span: key.span,
        );
      case _:
        node.fail(
          '$at: expected `none`, `id`, `all`, a list of column keys of the '
          'related table, or a map with `columns`, `relations`, `where`, '
          '`orderBy` and `limit`.',
        );
    }
  }

  /// The sorts under `orderBy`, each as `<name> asc` or `<name> desc`, or
  /// `random`.
  ///
  /// A sort is written as a name, which sorts ascending, or as
  /// `<name>: asc` or `<name>: desc`.
  static List<SpecText> _orderBy(SpecMap yaml, String at) => [
    for (final item in yaml['orderBy']?.list().items ?? const <SpecNode>[])
      switch (item) {
        SpecMap() => switch (item.entries().toList()) {
          [(final name, final direction)] => switch (direction.name()) {
            final word && ('asc' || 'desc') => SpecText(
              '${name.value} $word',
              item.span,
            ),
            final other => direction.fail(
              '$at: `$other` is not a direction of a sort. Write `asc` or '
              '`desc`.',
              hint: didYouMean(other, const ['asc', 'desc']),
            ),
          },
          _ => item.fail(
            '$at: a sort is one column and its direction, `- <column>: '
            'desc`. Put each column on a line of its own.',
          ),
        },
        _ => switch (item.name()) {
          'random' => SpecText('random', item.span),
          final name when !name.trim().contains(' ') => SpecText(
            '$name asc',
            item.span,
          ),
          final other => item.fail(
            '$at: cannot read the sort `$other`. Write `- <column>` to sort '
            'ascending, `- <column>: desc` to sort descending, or '
            '`- random`.',
          ),
        },
      },
  ];

  static List<SpecText> _names(SpecMap yaml, String key) =>
      yaml[key]?.list().names() ?? const [];

  /// The `joins` of a query or an aggregate: alias to the table, the
  /// columns that must match, and the kind.
  static List<JoinSpec> _joins(SpecMap yaml, String at) {
    final node = yaml['joins'];
    if (node == null) return const [];
    if (node is! SpecMap || node.isEmpty) {
      node.fail(
        '$at: `joins` maps an alias to a table, as in '
        r'`author: {table: users, on: user == $id}`.',
      );
    }
    return [
      for (final (alias, entry) in node.entries())
        _join(alias, entry, '$at, join `${alias.value}`'),
    ];
  }

  static JoinSpec _join(SpecText alias, SpecNode node, String at) {
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(alias.value)) {
      node.fail(
        '$at: `${alias.value}` is not an alias. Use lowerCamelCase, for '
        'example author.',
      );
    }
    final yaml = node.map(at)..keys(const {'table', 'on', 'kind'});
    final table = switch (yaml['table']) {
      final SpecScalar scalar => scalar.located(),
      final other => (other ?? yaml).fail(
        '$at needs `table`: the id of the table to join.',
      ),
    };
    final onNode = yaml['on'];
    final conditions = switch (onNode) {
      final SpecScalar scalar => [scalar.located()],
      final SpecList list when !list.isEmpty => list.names(),
      _ => (onNode ?? yaml).fail(
        '$at needs `on`: `<column> == <column of ${table.value}>`, or a list '
        r'of such pairs, as in `on: user == $id`.',
      ),
    };
    final on = [
      for (final condition in conditions)
        switch (condition.value.trim().split(RegExp(r'\s+'))) {
          [final left, '==', final right] => (
            SpecText(left, condition.span),
            SpecText(right, condition.span),
          ),
          _ => (onNode!).fail(
            '$at: cannot read `${condition.value}`. Write `<column> == '
            '<column of ${table.value}>`, such as `user == \$id`.',
          ),
        },
    ];
    final kind = switch (yaml['kind']?.name()) {
      null || 'inner' => JoinSpecKind.inner,
      'left' => JoinSpecKind.left,
      final other => yaml['kind']!.fail(
        '$at: `$other` is not a kind of join. Write `inner` (the default: '
        'only rows with a matching row) or `left` (every row).',
        hint: didYouMean(other, const ['inner', 'left']),
      ),
    };
    return JoinSpec(
      alias: alias.value,
      table: table,
      on: on,
      kind: kind,
      span: alias.span,
    );
  }
}

/// Reads `operations` of a table or a bucket named [at].
Set<String> _operations(
  SpecMap yaml,
  String at, {
  required List<String> all,
  required List<String> byDefault,
}) => switch (yaml['operations']) {
  null => byDefault.toSet(),
  final node => _operationNames(node, at, all: all),
};

/// The operations [node] lists, each one of [all].
Set<String> _operationNames(
  SpecNode node,
  String at, {
  required List<String> all,
}) {
  final operations = {for (final name in node.list().names()) name.value};
  final unknown = operations.difference(all.toSet());
  if (unknown.isNotEmpty) {
    node.fail(
      '$at: unknown operations ${unknown.join(', ')}. Known operations: '
      '${all.join(', ')}.',
      hint: unknown.length == 1 ? didYouMean(unknown.single, all) : null,
    );
  }
  return operations;
}

/// What the spec says to keys that told where our packages are taken
/// from: that is written in `pubspec.yaml`.
const _sourceHints = {
  'core':
      'Where appwrite_typed is taken from is written in pubspec.yaml of the '
      'package, not in the spec.',
  'router':
      'Where appwrite_functions_router is taken from is written in '
      'pubspec.yaml of the package of the function, not in the spec.',
};

/// The id of the one row of the table at [at], from its `row` key.
String _rowId(String at, SpecNode node) {
  final id = node.text();
  if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$').hasMatch(id)) {
    node.fail(
      '$at: `row: $id` is not the id of a row. An id is up to 36 letters, '
      'digits, dots, hyphens and underscores, and starts with a letter or a '
      'digit.',
    );
  }
  return id;
}
