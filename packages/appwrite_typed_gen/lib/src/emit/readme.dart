// A sentence of the README is easier to read whole than taken apart.
// ignore_for_file: no_adjacent_strings_in_list

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:appwrite_typed_gen/src/emit/buckets.dart';
import 'package:appwrite_typed_gen/src/emit/functions.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:path/path.dart' as p;

/// What the README tells of the clients beyond their code: what the spec
/// says of the rows, the queries and the routes.
final class ReadmeNotes {
  /// The notes on the clients of [tables], [buckets] and [functions].
  ReadmeNotes({
    Iterable<TableIR> tables = const [],
    Iterable<BucketIR> buckets = const [],
    Iterable<FunctionSpec> functions = const [],
  }) : _checksValues = tables.any((table) => table.checksValues) {
    for (final table in tables) {
      final spec = table.spec;
      _clients[table.client] = [
        if (spec.where.isNotEmpty) 'Only the rows where ${_all(spec.where)}.',
        if (spec.permissions case final policy?)
          'The permissions of a new row: ${_policy(policy)}.',
      ];
      for (final query in spec.liveQueries) {
        _methods['${table.client}.${query.name}'] = _filters(
          const [],
          query.where,
          query.orderBy,
        );
      }
      for (final query in spec.queries) {
        _methods['${table.client}.${query.name}'] = [
          if (query.by.isNotEmpty)
            'Finds the row by: ${_list(query.by.map((key) => key.value))}.',
          ..._filters(query.joins, query.where, query.orderBy),
        ];
      }
      for (final stream in spec.streams) {
        _methods['${table.client}.${stream.name}'] = _filters(
          const [],
          stream.where,
          const [],
        );
      }
      for (final aggregate in spec.aggregates) {
        _methods['${table.client}.${aggregate.name}'] = [
          'Computes: ${_list([
            for (final it in aggregate.select.entries) '${it.key}: ${it.value}',
          ])}.',
          ..._filters(aggregate.joins, aggregate.where, const []),
          if (aggregate.groupBy.isNotEmpty)
            'Groups by: ${_list(aggregate.groupBy.map((key) => key.value))}.',
          if (aggregate.having.isNotEmpty)
            'Only the groups where '
                '${_list(aggregate.having.map((it) => it.value), ' and ')}.',
          ..._filters(const [], const [], aggregate.orderBy),
        ];
      }
    }
    for (final bucket in buckets) {
      _clients[bucket.client] = [
        if (bucket.spec.permissions case final policy?)
          'The permissions of a new file: ${_policy(policy)}.',
      ];
      _methods['${bucket.client}.upload${bucket.model}'] = [
        'To go on with an interrupted upload, call it again with the same '
            'file and the same id. An id the client made is in `fileId` of '
            'the failure.',
      ];
    }
    for (final function in functions) {
      for (final route in function.routes) {
        _methods['${function.client}.${route.name}'] = [
          'Calls `${route.method} ${route.path}`.',
          if (route.errors.isNotEmpty) 'Refusals: ${_refusals(route)}.',
        ];
      }
    }
  }

  /// Whether writes are checked before they are sent: the key `checkValues`.
  final bool _checksValues;

  /// The notes on a client, by its class.
  final Map<String, List<String>> _clients = {};

  /// The notes on a method, by `<class>.<method>`.
  final Map<String, List<String>> _methods = {};

  static List<String> _filters(
    List<JoinSpec> joins,
    List<Condition> where,
    List<SpecText> orderBy,
  ) => [
    for (final join in joins)
      'Joins `${join.table}` as `${join.alias}` (${join.kind.name}) on '
          '${_list(join.on.map((on) => '${on.$1} == ${on.$2}'), ' and ')}.',
    if (where.isNotEmpty) 'Only where ${_all(where)}.',
    if (orderBy.isNotEmpty) 'Order: ${_list(orderBy.map((key) => key.value))}.',
  ];

  static String _all(List<Condition> where) =>
      where.map((condition) => condition.label).join(' and ');

  static String _policy(PermissionPolicy policy) => policy.label == 'custom'
      ? _list([
          for (final grant
              in policy.expression
                  .substring(1, policy.expression.length - 1)
                  .split(RegExp(r',(?=Permission\.|$)')))
            if (grant.isNotEmpty) grant,
        ])
      : '`${policy.expression}`';
}

String _list(Iterable<String> codes, [String separator = ', ']) =>
    codes.map((code) => '`$code`').join(separator);

String _refusals(RouteSpec route) => [
  for (final error in route.errors)
    [
      '${error.status} `${error.name}`',
      if (error.body case final body?) 'with `${dartType(body)}`',
    ].join(' '),
].join(', ');

/// What the README of a package says of its API: the clients with their
/// methods, the models and the failures.
///
/// It is read from [files], the Dart files of the package by their paths, so
/// it has whatever they have. [notes] adds what only the spec tells.
/// [description] opens it, [sources] says what the package is made of.
String emitReadme(
  Map<String, String> files, {
  required String description,
  required String sources,
  required ReadmeNotes notes,
}) {
  final api = _Api(files);
  return [
    _text(description),
    sources,
    if (files.containsKey('lib/project.dart'))
      '`lib/project.dart` has the endpoint and the ids of the project.',
    if (api.fakes.isNotEmpty)
      '`lib/testing.dart` has models with every field filled in, for the tests '
          'of the application: ${_list(api.fakes)}.',
    ..._body(api, notes),
  ].join('\n\n');
}

/// What the README of the package of [function] says of it: what starts it,
/// its routes and its environment, and the API it has from [files].
String emitFunctionReadme(
  FunctionSpec function,
  Map<String, String> files, {
  required String sources,
  required ReadmeNotes notes,
}) => [
  _text(function.package!.description),
  sources,
  'The handlers are the methods of `${function.routesImpl}` in '
      '`lib/routes.dart`, which is yours.',
  if (function.routes.isNotEmpty) ...[
    '## Routes',
    _table(
      const ['Route', 'Request', 'Takes', 'Answers', 'Refuses with'],
      [
        for (final route in function.routes)
          [
            '`${route.name}`',
            '`${route.method} ${route.path}`',
            [
              if (route.rawInput) 'the body as it comes',
              if (route.input case final input?) '`${dartType(input)}`',
              for (final QueryParamSpec(
                    :key,
                    :type,
                    :isRequired,
                    :defaultValue,
                  )
                  in route.query)
                'query `$key`: ${_value(type, isRequired, defaultValue)}',
              for (final header in route.headers)
                'header `${header.header}`: '
                    '${_value('string', header.isRequired, null)}',
            ].join('<br>'),
            [
              if (route.status case final status?) '$status',
              if (route.statuses.isNotEmpty) route.statuses.join(' or '),
              if (route.redirect) 'a redirect',
              if (route.output case final output?)
                if (route.streamed)
                  'a stream of `${dartType(output)}`'
                else
                  '`${dartType(output)}`',
              if (route.isAsync)
                'nothing: the caller does not wait'
              else if (route.output == null && !route.redirect)
                'nothing',
            ].join(' '),
            _refusals(route),
          ],
      ],
    ),
    for (final route in function.routes)
      if (route.doc.isNotEmpty) '- `${route.name}`: ${_text(route.doc)}',
  ],
  if (_starts(function) case final starts when starts.isNotEmpty) ...[
    '## What else starts it',
    starts.map((start) => '- $start').join('\n'),
  ],
  if (function.env.isNotEmpty) ...[
    '## Environment',
    _table(
      const ['Variable', 'In the code', 'Value'],
      [
        for (final variable in function.env)
          [
            '`${variable.key}`',
            '`env.${variable.name}`',
            [
              _value(
                variable.type,
                variable.isRequired,
                variable.isSecret ? null : variable.defaultValue,
              ),
              if (variable.isSecret) 'secret',
            ].join(', '),
          ],
      ],
    ),
  ],
  ..._body(_Api(files), notes),
].join('\n\n');

List<String> _starts(FunctionSpec function) => [
  for (final events in function.events)
    'Rows of the table `${events.table}`: ${_list(events.actions)}.',
  if (function.deploy?.schedule case final schedule?)
    'The schedule `$schedule`.',
  if (function.deploy?.events case final events? when events.isNotEmpty)
    'The events ${_list(events)}.',
];

String _value(String type, bool isRequired, Object? defaultValue) => [
  '`$type`',
  if (defaultValue != null)
    '`$defaultValue` by default'
  else if (isRequired)
    'required'
  else
    'optional',
].join(', ');

List<String> _body(_Api api, ReadmeNotes notes) => [
  if (api.clients.isNotEmpty) ...[
    '## Clients',
    [
      for (final (type, _) in api.clients)
        [
          '- [`${type.name}`](#${type.name.toLowerCase()})',
          if (type.methods.isNotEmpty)
            _list(type.methods.map((method) => method.name.lexeme)),
        ].join(': '),
    ].join('\n'),
  ],
  for (final (type, source) in api.clients) ...[
    '## ${type.name}',
    ?type.doc,
    if (type.parent case final parent?)
      'It extends `$parent`, which has the rest of its methods and '
          'parameters.',
    ...?notes._clients[type.name],
    if (type.constructor(source) case final constructor?) _code(constructor),
    for (final method in type.methods) ...[
      '### ${type.name}.${method.name.lexeme}',
      ?_docOf(method),
      _code(_signature(method, source)),
      if (notes._methods['${type.name}.${method.name.lexeme}'] case final told?
          when told.isNotEmpty)
        told.map((note) => '- $note').join('\n'),
    ],
  ],
  for (final type in api.helpers) ...[
    '## ${type.name}',
    ?type.doc,
    'It has ${_list(type.methods.map((method) => method.name.lexeme))}.',
  ],
  if (api.models.isNotEmpty || api.names.isNotEmpty) '## Models',
  if (api.names.isNotEmpty) api.names.join('\n'),
  for (final type in api.models) ...[
    '### ${type.name}',
    ?type.doc,
    if (type.fields.isNotEmpty)
      _table(
        const ['Field', 'Type', 'What it is'],
        [
          for (final field in type.fields)
            for (final variable in field.fields.variables)
              [
                '`${variable.name.lexeme}`',
                '`${_flat('${field.fields.type ?? 'dynamic'}')}`',
                _docOf(field) ?? '',
              ],
        ],
      ),
  ],
  if (api.failures.isNotEmpty || api.runtimeFailures.isNotEmpty) '## Failures',
  if (api.runtimeFailures.isNotEmpty)
    'Declared by the runtime package, not here: '
        '${_list(api.runtimeFailures)}.',
  if (api.failures.isNotEmpty) ...[
    if (notes._checksValues &&
        api.failures.values.any((it) => it.contains('InvalidValue')))
      '`InvalidValue` of a write: a value breaks a limit of its column, and '
          'nothing was sent. It is there because of `checkValues` in the '
          'spec.',
    if (api.common.isNotEmpty)
      'Every failure below is a sealed class, and each has the variants '
          '${_list(api.common)}. The name of a variant starts with that of '
          'its class, without `Exception`.',
    _table(
      [
        'Failure',
        'Methods',
        if (api.common.isEmpty) 'Variants' else 'Other variants',
      ],
      [
        for (final MapEntry(key: name, value: variants) in api.failures.entries)
          [
            '`$name`',
            _list(api.methodsWith(name)),
            _list(variants.where((it) => !api.common.contains(it))),
          ],
      ],
    ),
  ],
];

/// The public API of a package, read from its files.
final class _Api {
  _Api(Map<String, String> files) {
    final paths = files.keys.where((path) => path.endsWith('.dart')).toList()
      ..sort();
    final sealed = <String>{};
    final variants = <String, List<String>>{};
    for (final path in paths) {
      final source = files[path]!;
      final folder = p.posix.basename(p.posix.dirname(path));
      final isClient = folder != 'models' && folder != 'exceptions';
      if (p.posix.dirname(path) == 'lib') {
        if (path == 'lib/testing.dart') fakes.addAll(_functionsOf(source));
        continue;
      }
      for (final node in parseString(content: source).unit.declarations) {
        switch (node) {
          case ClassDeclaration(sealedKeyword: _?) when folder == 'exceptions':
            sealed.add(node.namePart.typeName.lexeme);
          case ClassDeclaration(:final extendsClause?)
              when folder == 'exceptions':
            final family = extendsClause.superclass.name.lexeme;
            final name = node.namePart.typeName.lexeme;
            final prefix = family.replaceFirst(RegExp(r'Exception$'), '');
            variants
                .putIfAbsent(family, () => [])
                .add(
                  name.startsWith(prefix)
                      ? name.substring(prefix.length)
                      : name,
                );
          case ClassDeclaration():
            final type = _Type(node);
            if (!type.isPublic) continue;
            if (type.isConstants) {
              if (type.name.endsWith('Fields')) _columns.add(type.name);
              if (type.name.endsWith('Operators')) _operators.add(type.name);
            } else if (type.name.endsWith('UpdatePayload')) {
              _updates.add(type.name);
            } else if (!isClient) {
              models.add(type);
            } else if (_isNamedAs(path, type.name)) {
              clients.add((type, source));
            } else if (type.methods.isNotEmpty) {
              helpers.add(type);
            } else {
              models.add(type);
            }
          case EnumDeclaration()
              when !node.namePart.typeName.lexeme.startsWith('_'):
            _named.add(
              '- `${node.namePart.typeName.lexeme}`: '
              '${_list(node.body.constants.map((it) => it.name.lexeme))}.',
            );
          case GenericTypeAlias() when !node.name.lexeme.startsWith('_'):
            _named.add(
              '- `${node.name.lexeme}` is `${_flat('${node.type}')}`.',
            );
          case ExtensionTypeDeclaration():
            final name = node.namePart.typeName.lexeme;
            if (name.startsWith('_')) continue;
            // One with values of its own, such as the folders of a bucket.
            final values = [
              for (final member in node.body.members)
                if (member is FieldDeclaration && member.isStatic)
                  for (final variable in member.fields.variables)
                    if (variable.name.lexeme != 'values') variable.name.lexeme,
            ];
            if (values.isEmpty) {
              _ids.add(name);
            } else {
              _named.add('- `$name`: ${_list(values)}.');
            }
          case _:
        }
      }
    }
    for (final family in sealed.toList()..sort()) {
      failures[family] = variants[family] ?? const [];
    }
    if (failures.length > 1) {
      common.addAll(
        failures.values.reduce(
          (all, some) => all.where(some.contains).toList(),
        ),
      );
    }
  }

  /// The client each file is named after, with its source.
  final List<(_Type, String)> clients = [];

  /// The other classes with methods, such as the staged ones of a client.
  final List<_Type> helpers = [];

  /// The classes that hold values.
  final List<_Type> models = [];

  /// The variants of each failure, without its name.
  final Map<String, List<String>> failures = {};

  /// The variants every failure has.
  final List<String> common = [];

  /// The functions of `testing.dart`.
  final List<String> fakes = [];

  final List<String> _ids = [];
  final List<String> _columns = [];
  final List<String> _operators = [];
  final List<String> _updates = [];
  final List<String> _named = [];

  /// What is told of in a line: ids, columns, enums and other names of types.
  List<String> get names => [
    if (_ids.isNotEmpty) '- Ids: ${_list(_ids)}.',
    if (_columns.isNotEmpty)
      '- Columns, for filters and sorts: ${_list(_columns)}.',
    if (_updates.isNotEmpty)
      '- What an update writes, each column optional: ${_list(_updates)}.',
    if (_operators.isNotEmpty)
      '- Changes the server makes from the value of now: '
          '${_list(_operators)}.',
    ..._named,
  ];

  /// The failures of the methods that the package does not declare.
  late final List<String> runtimeFailures = {
    for (final (type, _) in clients)
      for (final method in type.methods)
        for (final match in RegExp(
          r'\b\w+Exception\b',
        ).allMatches('${method.returnType}'))
          if (!failures.containsKey(match[0])) match[0]!,
  }.toList()..sort();

  /// The methods that fail with [failure].
  List<String> methodsWith(String failure) {
    final named = RegExp('\\b$failure\\b');
    return [
      for (final (type, _) in clients)
        for (final method in type.methods)
          if (named.hasMatch('${method.returnType}'))
            '${type.name}.${method.name.lexeme}',
    ];
  }

  /// Whether the file at [path] is named after the class [name].
  static bool _isNamedAs(String path, String name) =>
      p.posix.basenameWithoutExtension(path).replaceAll('_', '') ==
      name.toLowerCase();

  static Iterable<String> _functionsOf(String source) => [
    for (final node in parseString(content: source).unit.declarations)
      if (node is FunctionDeclaration && node.name.lexeme.startsWith('fake'))
        node.name.lexeme,
  ];
}

/// A class of the package.
final class _Type {
  _Type(this._node);

  final ClassDeclaration _node;

  String get name => _node.namePart.typeName.lexeme;

  bool get isPublic => !name.startsWith('_');

  /// Whether nothing can be an instance of it.
  bool get isConstants =>
      _node.abstractKeyword != null &&
      !_members.any(
        (it) =>
            it is MethodDeclaration && !it.isStatic ||
            it is FieldDeclaration && !it.isStatic,
      );

  String? get doc => _docOf(_node);

  List<ClassMember> get _members => _node.body.members;

  /// The public methods and getters of an instance.
  List<MethodDeclaration> get methods => [
    for (final member in _members)
      if (member is MethodDeclaration &&
          !member.isStatic &&
          !member.isOperator &&
          !member.isSetter &&
          !member.name.lexeme.startsWith('_') &&
          !member.metadata.any((it) => it.name.name == 'override'))
        member,
  ];

  /// The class of the runtime it extends, or null.
  String? get parent => switch (_node.extendsClause) {
    null => null,
    final clause => _flat('${clause.superclass}'),
  };

  /// The public fields of an instance.
  List<FieldDeclaration> get fields => [
    for (final member in _members)
      if (member is FieldDeclaration &&
          !member.isStatic &&
          !member.fields.variables.first.name.lexeme.startsWith('_'))
        member,
  ];

  /// The unnamed constructor as it is called, with the types of its
  /// parameters. Null when there is none in [source].
  String? constructor(String source) {
    final constructor = _members
        .whereType<ConstructorDeclaration>()
        .where((it) => it.name == null)
        .firstOrNull;
    if (constructor == null) return null;
    final types = {
      for (final member in _members)
        if (member is FieldDeclaration)
          for (final variable in member.fields.variables)
            variable.name.lexeme: '${member.fields.type ?? 'dynamic'}',
    };
    final parameters = constructor.parameters.parameters;
    if (parameters.isEmpty) return '$name()';
    final isNamed = parameters.first.isNamed;
    return [
      '$name(${isNamed ? '{' : ''}',
      for (final parameter in parameters)
        if (parameter is! SuperFormalParameter)
          [
            '  ',
            if (parameter.isRequiredNamed) 'required ',
            parameter.type ?? types[parameter.name!.lexeme] ?? 'dynamic',
            ' ${parameter.name!.lexeme.replaceFirst('_', '')}',
            if (parameter.defaultClause case final clause?)
              ' = ${_flat('${clause.value}')}',
            ',',
          ].join(),
      '${isNamed ? '}' : ''})',
    ].join('\n');
  }
}

/// [method] without its body, as it stands in [source].
String _signature(MethodDeclaration method, String source) => source
    .substring(
      method.returnType?.offset ?? method.name.offset,
      method.parameters?.end ?? method.name.end,
    )
    .replaceAll(RegExp(r'\n\s*\n'), '\n')
    .replaceAll('\n  ', '\n');

/// The first paragraph of the doc comment of [node], in one line.
String? _docOf(AnnotatedNode node) {
  final tokens = node.documentationComment?.tokens;
  if (tokens == null) return null;
  final lines = tokens
      .map((token) => token.lexeme.replaceFirst(RegExp('^/// ?'), ''))
      .takeWhile((line) => line.trim().isNotEmpty);
  return lines.isEmpty ? null : _text(lines.join('\n'));
}

/// [text] of a doc comment as Markdown in one line: a reference to code is
/// code, and nothing is a comment of HTML, such as a mark of the generator.
String _text(String text) => _flat(text)
    .replaceAll('<!--', '&lt;!--')
    .splitMapJoin(
      RegExp('`[^`]*`'),
      onNonMatch: (text) => text.replaceAllMapped(
        RegExp(r'\[([A-Za-z_$][\w$.]*)\](?![(\[])'),
        (match) => '`${match[1]}`',
      ),
    );

String _flat(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');

String _code(String code) => '```dart\n$code\n```';

String _table(List<String> heads, List<List<String>> rows) => [
  '| ${heads.join(' | ')} |',
  '|${' --- |' * heads.length}',
  for (final row in rows)
    '| ${row.map((cell) => cell.replaceAll('|', r'\|')).join(' | ')} |',
].join('\n');
