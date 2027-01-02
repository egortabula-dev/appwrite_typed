import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/key_scope.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:source_span/source_span.dart';

/// A function of the project the application calls: its id on the server
/// and the routes it serves.
///
/// The same description says what the function takes and answers, so with
/// [package] it gives the function its own package as well as the client.
class FunctionSpec {
  /// Creates a [FunctionSpec].
  const FunctionSpec({
    required this.id,
    required this.name,
    required this.routes,
    this.package,
    this.env = const [],
    this.logsRequests = false,
    this.uses = const [],
    this.usedBuckets = const [],
    this.usedUsers,
    this.usedMessaging,
    this.usedTeams,
    this.usedFunctions = const [],
    this.usesSchema = false,
    this.usesVideos = false,
    this.events = const [],
    this.cors,
    this.deploy,
    this.span,
  });

  /// Reads the function [id] of the `functions` section. [inherit] adds to a
  /// table of `uses` what the `schema` of the spec says of its columns.
  factory FunctionSpec.read(
    SpecText id,
    SpecMap yaml,
    Problems problems, {
    TableSpec Function(TableSpec table, List<BucketSpec> buckets)? inherit,
  }) {
    final at = 'Function `$id`';
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$').hasMatch(id.value)) {
      throw GenerationException(
        '$at: `$id` is not the id of a function. An id is up to 36 letters, '
        'digits, dots, hyphens and underscores, and starts with a letter or '
        'a digit.',
        span: id.span,
      );
    }
    yaml.keys(
      const {
        'name',
        'routes',
        'package',
        'env',
        'logRequests',
        'uses',
        'events',
        'cors',
        'deploy',
      },
      hints: const {'logging': 'It is called `logRequests`.'},
    );
    final nameNode = yaml['name'];
    final name = nameNode?.name() ?? pascal(id.value);
    if (!isStructName(name)) {
      throw GenerationException(
        nameNode == null
            ? '$at: the id gives no name for the client. Give the function '
                  '`name`, in UpperCamelCase.'
            : '$at: `name: $name` is not a name of a class. It is written in '
                  'UpperCamelCase, as `Reports` for `ReportsFunctionClient`.',
        span: nameNode?.span ?? id.span,
      );
    }
    // A function with its own package may be one only the server starts: on
    // row events, or as its `deploy` says, which is read further down.
    SpecNode needRoutes() => yaml.need(
      'routes',
      '$at needs `routes`: what the application calls, by the name of the '
          'method of the client. Only a function with `package` that the '
          'server starts can do without: it has `events`, or `schedule`, '
          '`interval` or `events` under `deploy`.',
    );
    final listed = yaml['package'] != null ? yaml['routes'] : needRoutes();
    final entries =
        listed?.map('$at, `routes`').entries() ??
        const <(SpecText, SpecNode)>[];
    if (listed != null && entries.isEmpty) {
      listed.fail('$at, `routes` names no route.');
    }
    final routes = [
      for (final (route, node) in entries)
        ?problems.guard(
          () => RouteSpec.read(
            id.value,
            route,
            node.mapOrEmpty('$at, route `$route`'),
          ),
        ),
    ];
    final calls = <String, RouteSpec>{};
    for (final route in routes) {
      for (final pattern in route.pathPatterns) {
        final key = '${route.method} $pattern';
        if (calls[key] case final other? when other != route) {
          problems.add(
            Problem(
              '$at: routes `${other.name}` and `${route.name}` are both '
              '`$key`. The function cannot tell them apart.',
              span: route.span,
            ),
          );
        }
        calls[key] = route;
      }
    }
    for (final route in routes) {
      final outcome = route.outcomeMethod;
      if (route.hasOutcome && routes.any((other) => other.name == outcome)) {
        problems.add(
          Problem(
            '$at: the client reads how `${route.name}` has ended by '
            '`$outcome`, which is a route too. Name one of them otherwise.',
            span: route.span,
          ),
        );
      }
    }
    final packageNode = yaml['package'];
    final package = packageNode == null
        ? null
        : problems.guard(
            () => FunctionPackageSpec.read(id.value, packageNode),
          );
    if (packageNode == null) {
      for (final key in const [
        'env',
        'logRequests',
        'uses',
        'events',
        'cors',
        'deploy',
      ]) {
        yaml[key]?.fail(
          '$at: `$key` describes the function itself, which is generated '
          'only with `package`.',
        );
      }
    }
    final env = [
      for (final (key, node)
          in problems.guard<List<(SpecText, SpecNode)>?>(
                () => yaml['env']?.map('$at, `env`').entries(),
              ) ??
              const <(SpecText, SpecNode)>[])
        ?problems.guard(() => EnvVarSpec.read(at, key, node)),
    ];
    final uses = <TableSpec>[];
    final usedBuckets = <BucketSpec>[];
    UsersSpec? usedUsers;
    MessagingSpec? usedMessaging;
    TeamsSpec? usedTeams;
    var usedFunctions = <SpecText>[];
    var usesSchema = false;
    var usesVideos = false;
    if (yaml['uses'] case final usesNode? when packageNode != null) {
      final usesMap = usesNode.map('$at, `uses`')..keys(usesSections);
      if (usesSections.every((key) => usesMap[key] == null)) {
        problems.add(
          Problem(
            '$at, `uses` names nothing: list the `tables` and `buckets` the '
            'function reads and writes, the `users`, `messaging` and '
            '`teams` it manages, the `functions` it calls, the `schema` '
            'of its database, or the `videos` of the project.',
            span: usesNode.span,
          ),
        );
      }
      if (usesMap['tables'] case final tables?) {
        final entries =
            problems.guard(() => tables.map('$at, `uses.tables`').entries()) ??
            const <(SpecText, SpecNode)>[];
        if (entries.isEmpty) {
          problems.add(
            Problem('$at, `uses.tables` names no table.', span: tables.span),
          );
        }
        for (final (table, node) in entries) {
          if (problems.guard(() => Spec.readUsedTable(id.value, table, node))
              case final used?) {
            uses.add(used);
          }
        }
      }
      if (usesMap['buckets'] case final buckets?) {
        final entries =
            problems.guard(
              () => buckets.map('$at, `uses.buckets`').entries(),
            ) ??
            const <(SpecText, SpecNode)>[];
        if (entries.isEmpty) {
          problems.add(
            Problem('$at, `uses.buckets` names no bucket.', span: buckets.span),
          );
        }
        for (final (bucket, node) in entries) {
          if (problems.guard(
                () => BucketSpec.readUsed(id.value, bucket, node),
              )
              case final used?) {
            if (used.operations.contains('watch')) {
              problems.add(
                Problem(
                  '$at runs on a server: bucket `${used.id}` cannot `watch` '
                  'files. Realtime belongs to a package with '
                  '`target: flutter`.',
                  span: used.span,
                ),
              );
            }
            usedBuckets.add(used);
          }
        }
      }
      if (usesMap['users'] case final users?) {
        usedUsers = problems.guard(
          () => UsersSpec.read(users.mapOrEmpty('$at, `uses.users`')),
        );
      }
      if (usesMap['messaging'] case final messaging?) {
        usedMessaging = problems.guard(
          () => MessagingSpec.read(
            messaging.mapOrEmpty('$at, `uses.messaging`'),
            server: true,
          ),
        );
      }
      if (usesMap['teams'] case final teams?) {
        usedTeams = problems.guard(
          () => TeamsSpec.read(teams.mapOrEmpty('$at, `uses.teams`')),
        );
      }
      if (usesMap['functions'] case final functions?) {
        final ids =
            problems.guard(() => functions.list().names()) ??
            const <SpecText>[];
        if (ids.isEmpty) {
          problems.add(
            Problem(
              '$at, `uses.functions` names no function.',
              span: functions.span,
            ),
          );
        }
        final seen = <String>{};
        for (final used in ids) {
          if (!seen.add(used.value)) {
            problems.add(
              Problem(
                '$at, `uses.functions` names `$used` twice.',
                span: used.span,
              ),
            );
          }
        }
        usedFunctions = ids;
      }
      if (usesMap['schema'] case final schema?) {
        final settings = problems.guard(
          () => schema.mapOrEmpty('$at, `uses.schema`'),
        );
        if (settings != null && settings.entries().isNotEmpty) {
          problems.add(
            Problem(
              '$at, `uses.schema` takes no settings: write `schema: {}`.',
              span: schema.span,
            ),
          );
        }
        usesSchema = true;
      }
      if (usesMap['videos'] case final videos?) {
        final settings = problems.guard(
          () => videos.mapOrEmpty('$at, `uses.videos`'),
        );
        if (settings != null && settings.entries().isNotEmpty) {
          problems.add(
            Problem(
              '$at, `uses.videos` takes no settings: write `videos: {}`.',
              span: videos.span,
            ),
          );
        }
        usesVideos = true;
      }
      checkServerTables(at, uses, problems, files: usedBuckets.isNotEmpty);
    }
    final events = <TableEventsSpec>[];
    if (yaml['events'] case final eventsNode? when packageNode != null) {
      final entries =
          problems.guard(() => eventsNode.map('$at, `events`').entries()) ??
          const <(SpecText, SpecNode)>[];
      if (entries.isEmpty) {
        problems.add(
          Problem('$at, `events` names no table.', span: eventsNode.span),
        );
      }
      for (final (table, node) in entries) {
        if (problems.guard(() => TableEventsSpec.read(at, table, node))
            case final read?) {
          if (!uses.any((used) => used.id == read.table && used.hasClient)) {
            problems.add(
              Problem(
                '$at, `events`: the function takes the events of '
                '`${read.table}`, which `uses.tables` does not list with an '
                'operation. The row comes as the model of that table: list '
                'it, as `${read.table}: [get]`.',
                span: read.span,
              ),
            );
          }
          events.add(read);
        }
      }
    }
    if (packageNode != null && id.value == reservedFunctionId) {
      problems.add(
        Problem(
          '$at: `$reservedFunctionId` is the id of the sign-in function '
          'awgen deploys. Give the function another id.',
          span: id.span,
        ),
      );
    }
    final deploy = packageNode == null
        ? null
        : problems.guard(() {
            final read = FunctionDeploySpec.read(at, yaml['deploy']);
            if (listed == null &&
                yaml['events'] == null &&
                !(read?.startsItself ?? false)) {
              needRoutes();
            }
            return read;
          });
    final fields = <String>{};
    for (final variable in env) {
      if (!fields.add(variable.name)) {
        problems.add(
          Problem(
            '$at, `env`: two variables would be the field '
            '`${variable.name}`. Give one a name of its own: '
            '`{type: ..., name: ...}`.',
            span: variable.span,
          ),
        );
      }
    }
    if (packageNode != null) {
      for (final route in routes) {
        problems.guard(
          () => route.checkServed(
            at,
            usesClients:
                uses.isNotEmpty ||
                usedBuckets.isNotEmpty ||
                usedUsers != null ||
                usedMessaging != null ||
                usedTeams != null ||
                usedFunctions.isNotEmpty ||
                usesSchema ||
                usesVideos,
          ),
        );
      }
      final served = <String, RouteSpec>{};
      for (final route in routes) {
        for (final pattern in route.pathPatterns) {
          // The router takes `/a/` for `/a`.
          final key = '${route.method} $pattern'.replaceFirst(
            RegExp(r'(?<=.)/$'),
            '',
          );
          if (served[key] case final other? when other != route) {
            problems.add(
              Problem(
                '$at: routes `${other.name}` and `${route.name}` differ '
                'only by a slash at the end, which the router does not tell '
                'apart.',
                span: route.span,
              ),
            );
          }
          served[key] = route;
        }
      }
    }
    return FunctionSpec(
      id: id.value,
      name: name,
      routes: routes,
      package: package,
      env: env,
      logsRequests:
          problems.guard<bool?>(() => yaml['logRequests']?.boolean()) ?? false,
      uses: [
        for (final table in uses) inherit?.call(table, usedBuckets) ?? table,
      ],
      usedBuckets: usedBuckets,
      usedUsers: usedUsers,
      usedMessaging: usedMessaging,
      usedTeams: usedTeams,
      usedFunctions: usedFunctions,
      usesSchema: usesSchema,
      usesVideos: usesVideos,
      events: events,
      cors: switch (yaml['cors']) {
        final node? when packageNode != null => problems.guard(
          () => CorsSpec.read(at, node),
        ),
        _ => null,
      },
      deploy: deploy,
      span: id.span,
    );
  }

  /// The sections `uses` of a function can hold: what the function reaches
  /// with the key of each execution.
  static const usesSections = {
    'tables',
    'buckets',
    'users',
    'messaging',
    'teams',
    'functions',
    'schema',
    'videos',
  };

  /// The id of the sign-in function, which no function of the spec may take.
  static const reservedFunctionId = 'appwrite-typed-auth';

  /// How `awgen deploy` puts the function on the server, or null when it
  /// does not: `deploy: false`, or a function without [package].
  final FunctionDeploySpec? deploy;

  /// The methods the server calls of a function that nothing else starts:
  /// it has no routes and no row events. With either, the handlers of a
  /// schedule and of the events of `deploy` are added in `configure`.
  List<ServerTrigger> get triggers => routes.isNotEmpty || events.isNotEmpty
      ? const []
      : [
          if (deploy?.isScheduled ?? false) ServerTrigger.schedule,
          if (deploy?.events.isNotEmpty ?? false) ServerTrigger.event,
        ];

  /// The id of the function on the server.
  final String id;

  /// The name the client is named by: `ReportsFunctionClient` for
  /// `Reports`.
  final String name;

  /// The routes, in the order of the spec.
  final List<RouteSpec> routes;

  /// The package of the function itself, or null when the spec describes
  /// only its client.
  final FunctionPackageSpec? package;

  /// The variables of the environment the function reads.
  final List<EnvVarSpec> env;

  /// Whether the router of the function logs a line per execution.
  final bool logsRequests;

  /// Whether a route of the function answers in parts.
  bool get streams => routes.any((route) => route.streamed);

  /// Which web pages may call the function from a browser: `cors`, or null
  /// when the router answers no preflight and adds no CORS headers.
  final CorsSpec? cors;

  /// The row events of tables the function takes: `events`, each a
  /// method of the routes class and subscriptions of the deployed function.
  final List<TableEventsSpec> events;

  /// The tables the function reads and writes through clients of its own:
  /// `uses.tables`, each with the operations it lists.
  final List<TableSpec> uses;

  /// The buckets the function reads and writes files of: `uses.buckets`,
  /// each with the operations it lists.
  final List<BucketSpec> usedBuckets;

  /// The users of the project the function manages: `uses.users`, or null.
  final UsersSpec? usedUsers;

  /// The messages, topics and subscribers the function manages:
  /// `uses.messaging`, or null.
  final MessagingSpec? usedMessaging;

  /// The teams the function manages: `uses.teams`, or null.
  final TeamsSpec? usedTeams;

  /// The functions the function calls with its key: `uses.functions`, by
  /// id. The function itself may be one of them.
  final List<SpecText> usedFunctions;

  /// Whether the function reads the tables of its database and deletes rows
  /// of tables it knows only at run time: `uses.schema`.
  final bool usesSchema;

  /// Whether the function makes, reads and deletes the videos of the
  /// project, their renditions and caption tracks: `uses.videos`.
  final bool usesVideos;

  /// Whether `uses` gives the function any client: the holder of its
  /// clients is generated only then.
  bool get hasClients =>
      uses.isNotEmpty ||
      usedBuckets.isNotEmpty ||
      usedUsers != null ||
      usedMessaging != null ||
      usedTeams != null ||
      usedFunctions.isNotEmpty ||
      usesSchema ||
      usesVideos;

  /// Whether the clients of the function work in a database: the clients
  /// of its tables, or the schema of the database.
  bool get usesDatabase => uses.isNotEmpty || usesSchema;

  /// The scopes of the key of the function, from `uses`: what every
  /// operation of its tables and buckets needs, and what the clients of the
  /// users, of messaging and of the teams call. Empty without `uses`.
  List<KeyScope> get scopes {
    final needed = {
      for (final table in uses) ...[
        for (final operation in table.operations)
          ...operationScopes[operation]!,
        if (table.queries.isNotEmpty || table.aggregates.isNotEmpty)
          KeyScope.rowsRead,
      ],
      for (final bucket in usedBuckets)
        for (final operation in bucket.operations)
          ...bucketOperationScopes[operation]!,
      // The targets of a user go with `users.*` too (checked on 2.7.3):
      // `targets.*` are the scopes of Messaging.
      if (usedUsers case final users?) ...[
        KeyScope.usersRead,
        if (!users.readOnly) KeyScope.usersWrite,
      ],
      if (usedMessaging case final messaging?) ...[
        KeyScope.messagesRead,
        KeyScope.messagesWrite,
        // Without topics the client has no method on them.
        if (messaging.topics.isNotEmpty) ...[
          KeyScope.topicsRead,
          KeyScope.topicsWrite,
          KeyScope.subscribersRead,
          KeyScope.subscribersWrite,
        ],
      ],
      if (usedTeams case final teams?) ...[
        KeyScope.teamsRead,
        if (!teams.readOnly) KeyScope.teamsWrite,
      ],
      // Starts executions, and reads and deletes them. Not the deprecated
      // `execution.*`: a key gives a function only the scopes it holds
      // itself, and a key of today does not hold those.
      if (usedFunctions.isNotEmpty) ...[
        KeyScope.executionsRead,
        KeyScope.executionsWrite,
      ],
      // Lists the tables with their columns, reads rows and deletes them.
      if (usesSchema) ...[
        KeyScope.tablesRead,
        KeyScope.rowsRead,
        KeyScope.rowsWrite,
      ],
      // Makes videos, orders renditions, reads and deletes them.
      if (usesVideos) ...[KeyScope.videosRead, KeyScope.videosWrite],
    };
    return [
      for (final scope in KeyScope.values)
        if (needed.contains(scope)) scope,
    ];
  }

  /// The scopes of the key each operation of a bucket needs. The clients
  /// read and write files and their tokens, never the bucket.
  static const bucketOperationScopes = <String, List<KeyScope>>{
    'upload': [KeyScope.filesWrite],
    'get': [KeyScope.filesRead],
    'list': [KeyScope.filesRead],
    'update': [KeyScope.filesWrite],
    'delete': [KeyScope.filesWrite],
    'download': [KeyScope.filesRead],
    'view': [KeyScope.filesRead],
    'preview': [KeyScope.filesRead],
    'watch': [],
    'tokens': [KeyScope.tokensRead, KeyScope.tokensWrite],
  };

  /// The scopes of the key each operation of a table needs. The clients
  /// read and write rows only, never the schema.
  static const operationScopes = <String, List<KeyScope>>{
    'get': [KeyScope.rowsRead],
    'list': [KeyScope.rowsRead],
    'watch': [KeyScope.rowsRead],
    'live': [KeyScope.rowsRead],
    'create': [KeyScope.rowsWrite],
    'update': [KeyScope.rowsWrite],
    'upsert': [KeyScope.rowsWrite],
    'increment': [KeyScope.rowsWrite],
    'decrement': [KeyScope.rowsWrite],
    'delete': [KeyScope.rowsWrite],
    // Changes the server makes within update and upsert.
    'operators': [],
    'createRows': [KeyScope.rowsWrite],
    'upsertRows': [KeyScope.rowsWrite],
    'updateRows': [KeyScope.rowsWrite],
    'deleteRows': [KeyScope.rowsWrite],
    // Reads the row, and replaces its permissions.
    'permissions': [KeyScope.rowsRead, KeyScope.rowsWrite],
  };

  /// The name of the class of the clients of `uses`.
  String get clientsClass => '${name}Clients';

  /// Where the function is declared in the spec file.
  final SourceSpan? span;

  /// The name of the generated client.
  String get client => '${name}FunctionClient';

  /// The name of the abstract class of the routes of the function.
  String get routesClass => '${name}Routes';

  /// The name of the class the user implements the routes in.
  String get routesImpl => '${name}RoutesImpl';

  /// The name of the class of the variables of the environment.
  String get envClass => '${name}Env';

  /// The name of the function that builds the router.
  String get buildRouter => 'build${name}Router';

  /// What the routes take and answer, for the structs they name.
  Iterable<JsonSpec> get values => [
    for (final route in routes) ...route.values,
  ];
}

/// One route of a function: a method of its client.
class RouteSpec {
  /// Creates a [RouteSpec].
  const RouteSpec({
    required this.name,
    required this.method,
    required this.path,
    required this.doc,
    this.input,
    this.output,
    this.errors = const [],
    this.isAsync = false,
    this.headers = const [],
    this.query = const [],
    this.redirect = false,
    this.status,
    this.statuses = const [],
    this.rawInput = false,
    this.streamed = false,
    this.span,
  });

  /// Reads the route [name] of the function [function].
  factory RouteSpec.read(String function, SpecText name, SpecMap yaml) {
    final at = 'Function `$function`, route `$name`';
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name.value) ||
        dartKeywords.contains(name.value)) {
      throw GenerationException(
        '$at: a route is named as the method of the client, in '
        'lowerCamelCase, and not by a word of Dart.',
        span: name.span,
      );
    }
    if (clientMethods.contains(name.value)) {
      throw GenerationException(
        '$at: every client of a function has `${name.value}` already. Name '
        'the route otherwise.',
        span: name.span,
      );
    }
    yaml.keys(const {
      'doc', 'method', 'path', 'input', 'output', 'errors', 'async',
      'headers', 'query', 'status', //
    });
    final methodNode = yaml['method'];
    final method = methodNode?.name() ?? 'POST';
    if (!methods.contains(method)) {
      methodNode!.fail(
        '$at: unknown method `$method`. Known: ${methods.join(', ')}.',
        hint: didYouMean(method.toUpperCase(), methods),
      );
    }
    final pathNode = yaml['path'];
    final path = pathNode?.text() ?? '/';
    // `?` after a parameter marks it optional; anywhere else it is a query.
    final plain = path.replaceAll(RegExp(r'(?<=/\$\w+)\?(?=/|$)'), '');
    if (!path.startsWith('/') || plain.contains('?') || path.contains('#')) {
      pathNode!.fail(
        '$at: `path` starts with `/` and holds no query and no fragment.'
        '${path.contains('?') ? ' The parameters of the query are listed '
                  'apart: `query: {limit: int}`.' : ''}',
      );
    }
    final segments = path.split('/').skip(1).toList();
    final parameters = <String>[];
    for (final (index, written) in segments.indexed) {
      if (!written.contains(r'$')) continue;
      final optional = written.endsWith('?');
      if (optional && index != segments.length - 1) {
        pathNode!.fail(
          '$at: only the last segment of the path can be left out: '
          r'`/leads/$token?`, not `$written` in the middle.',
        );
      }
      final segment = optional
          ? written.substring(0, written.length - 1)
          : written;
      final parameter = segment.substring(1);
      if (!segment.startsWith(r'$') ||
          !RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(parameter) ||
          dartKeywords.contains(parameter)) {
        pathNode!.fail(
          '$at: `$written` is not a parameter of the path. A parameter is a '
          r'whole segment, `$` and a name in lowerCamelCase: '
          r'`/reports/$reportId`, and `?` after the last one when it can be '
          'left out.',
        );
      }
      if (parameters.contains(parameter) ||
          reservedParameters.contains(
            parameter,
          )) {
        pathNode!.fail(
          parameters.contains(parameter)
              ? '$at: the path names `\$$parameter` twice.'
              : '$at: `\$$parameter` is a name the method already takes '
                    'for something else. Name the parameter otherwise.',
        );
      }
      parameters.add(parameter);
    }
    final headers = [
      for (final (header, node)
          in yaml['headers']?.map('$at, `headers`').entries() ??
              const <(SpecText, SpecNode)>[])
        HeaderSpec.read(at, header, node),
    ];
    final rawInput = switch (yaml['input']) {
      SpecScalar(value: 'raw') => true,
      _ => false,
    };
    if (rawInput && parameters.contains(rawContentType)) {
      pathNode!.fail(
        '$at: `\$$rawContentType` is a name the method already takes for '
        'the `content-type` of a raw body. Name the parameter otherwise.',
      );
    }
    final taken = {
      ...parameters,
      ...reservedParameters,
      if (rawInput) rawContentType,
    };
    final queryNode = yaml['query'];
    final query = [
      for (final (key, node)
          in queryNode?.map('$at, `query`').entries() ??
              const <(SpecText, SpecNode)>[])
        QueryParamSpec.read(at, key, node),
    ];
    if (queryNode != null && query.isEmpty) {
      queryNode.fail('$at, `query` names no parameter.');
    }
    final sent = <String>{};
    for (final header in headers) {
      if (!sent.add(header.header.toLowerCase())) {
        throw GenerationException(
          '$at: the header `${header.header}` is listed twice. Names of '
          'headers do not tell upper and lower case apart.',
          span: header.span,
        );
      }
      if (!taken.add(header.parameter)) {
        throw GenerationException(
          '$at: the header `${header.header}` would be the parameter '
          '`${header.parameter}`, which the method already has. Give it '
          'another name: `${header.header}: {name: ...}`.',
          span: header.span,
        );
      }
    }
    for (final parameter in query) {
      if (!taken.add(parameter.parameter)) {
        throw GenerationException(
          '$at: `${parameter.key}` of `query` would be the parameter '
          '`${parameter.parameter}`, which the method already has. Give it '
          'another name: `${parameter.key}: {type: ${parameter.type}, '
          'name: ...}`.',
          span: parameter.span,
        );
      }
    }
    final isAsync = yaml['async']?.boolean() ?? false;
    final input = switch (yaml['input']) {
      null => null,
      _ when rawInput => null,
      final node => value('$at, `input`', node),
    };
    if ((input != null || rawInput) && (method == 'GET' || method == 'HEAD')) {
      yaml['input']!.fail(
        '$at: a `$method` request carries no body, so it takes no `input`.',
      );
    }
    final redirect = switch (yaml['output']) {
      SpecScalar(value: 'redirect') => true,
      _ => false,
    };
    final items = switch (yaml['output']) {
      final SpecMap node => (node.map(
        '$at, `output`',
      )..keys(const {'list', 'stream'}))['stream'],
      _ => null,
    };
    if (items != null && (yaml['output']! as SpecMap).contains('list')) {
      yaml['output']!.fail('$at: `output` is a `list` or a `stream`.');
    }
    final output = switch (yaml['output']) {
      null => null,
      _ when redirect => null,
      _ when items != null => _item('$at, `output`', items),
      final node => value('$at, `output`', node),
    };
    final statusNode = yaml['status'];
    if (items != null) {
      if (statusNode != null) {
        statusNode.fail(
          '$at: an answer in parts is always 200, so it takes no `status`.',
        );
      }
      if (method == 'HEAD') {
        yaml['output']!.fail(
          '$at: the answer to a `HEAD` request has no body to send in parts.',
        );
      }
    }
    if (redirect && statusNode is SpecList) {
      statusNode.fail(
        '$at: a redirect answers with one status. A list of statuses is for '
        'an `output`.',
      );
    }
    final statuses = switch (statusNode) {
      final SpecList list => _statuses(at, list, output: output),
      _ => const <int>[],
    };
    final status = switch (statusNode) {
      null || SpecList() => null,
      final node => _status(at, node, redirect: redirect, output: output),
    };
    final errorsNode = yaml['errors'];
    if (isAsync && (redirect || status != null || statuses.isNotEmpty)) {
      (yaml['output'] ?? yaml['status'])!.fail(
        '$at: an `async` route returns before the function answers, so it '
        'has no `output` and no `status`.',
      );
    }
    if (isAsync && output != null) {
      yaml['output']!.fail(
        '$at: an `async` route returns before the function answers, so it '
        'has no `output`.',
      );
    }
    final errors = [
      for (final (status, node)
          in errorsNode?.map('$at, `errors`').entries() ??
              const <(SpecText, SpecNode)>[])
        RouteErrorSpec.read(at, status, node),
    ];
    final names = <String>{};
    for (final error in errors) {
      if (isAsync && error.body != null) {
        throw GenerationException(
          '$at, `errors`, `${error.status}`: the server keeps the status of '
          'the answer of an `async` route and not its body, so the refusal '
          'has no `body`. Write only its name: `${error.status}: '
          '${error.name}`.',
          span: error.span,
        );
      }
      if (isAsync && error.status == 500) {
        throw GenerationException(
          '$at, `errors`, `500`: an `async` run that ends with 500 cannot be '
          'told from one that threw. Answer with another status, such as '
          '503.',
          span: error.span,
        );
      }
      if (!names.add(error.name)) {
        throw GenerationException(
          '$at: two statuses are named `${error.name}`. One status, one '
          'variant: give the other its own name.',
          span: error.span,
        );
      }
    }
    return RouteSpec(
      name: name.value,
      method: method,
      path: path,
      doc: (yaml['doc']?.text() ?? '').trim(),
      input: input,
      output: output,
      errors: errors,
      isAsync: isAsync,
      headers: headers,
      query: query,
      redirect: redirect,
      status: status,
      statuses: statuses,
      rawInput: rawInput,
      streamed: items != null,
      span: name.span,
    );
  }

  /// The parameter of the client that gives the `content-type` of a raw
  /// body.
  static const rawContentType = 'contentType';

  /// Reads the `status` of the route at [at]: a redirect answers with one
  /// of [redirectStatuses], an object with a status of success.
  static int _status(
    String at,
    SpecNode node, {
    required bool redirect,
    required JsonSpec? output,
  }) {
    final code = switch (node) {
      SpecScalar(value: final int code) => code,
      _ => null,
    };
    if (redirect) {
      if (code == null || !redirectStatuses.contains(code)) {
        node.fail(
          '$at: a redirect answers with ${redirectStatuses.join(', ')}. '
          'Leave `status` out for 302.',
        );
      }
      return code;
    }
    if (output == null) {
      node.fail(
        '$at: a route with no `output` answers 204 with no body, so it takes '
        'no `status`. A redirect is `output: redirect`.',
      );
    }
    if (code == null || code < 200 || code > 299 || code == 204) {
      node.fail(
        '$at: an `output` goes with a status of success, 200 to 299 other '
        'than 204, which has no body. Leave `status` out for 200.',
      );
    }
    return code;
  }

  /// Reads a `status` that is a list at [at]: the statuses of success an
  /// object can answer with, of which the handler picks one.
  static List<int> _statuses(
    String at,
    SpecList list, {
    required JsonSpec? output,
  }) {
    if (output == null) {
      list.fail(
        '$at: a route with no `output` answers 204 with no body, so it takes '
        'no `status`.',
      );
    }
    final codes = <int>[];
    for (final item in list.items) {
      final code = switch (item) {
        SpecScalar(value: final int code) => code,
        _ => null,
      };
      if (code == null || code < 200 || code > 299 || code == 204) {
        item.fail(
          '$at: an `output` goes with statuses of success, 200 to 299 other '
          'than 204, which has no body.',
        );
      }
      if (codes.contains(code)) {
        item.fail('$at: the status $code is listed twice.');
      }
      codes.add(code);
    }
    if (codes.length < 2) {
      list.fail(
        '$at: a list of statuses names two or more; one status is written '
        'without a list, `status: ${codes.isEmpty ? 201 : codes.single}`.',
      );
    }
    return codes;
  }

  /// The statuses a redirect can answer with.
  static const redirectStatuses = [301, 302, 303, 307, 308];

  /// Reads what each part of an answer holds at [at]: the name of a struct,
  /// or a plain value.
  static JsonSpec _item(String at, SpecNode node) {
    final type = node.name();
    if (!isStructName(type) && !structScalars.containsKey(type)) {
      node.fail(
        '$at: a stream gives ${structScalars.keys.join(', ')} or objects of '
        'a struct, named in UpperCamelCase. `$type` is neither.',
      );
    }
    return JsonSpec(type: type, isList: false, span: node.span);
  }

  /// Reads what a route takes or answers at [at]: the name of a struct, or
  /// `{list: ...}` of structs or plain values.
  static JsonSpec value(String at, SpecNode node) {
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
            : '$at: `$type` is not the name of a struct. A route takes and '
                  'answers an object of a struct, or a list: '
                  '`{list: $type}`.',
      );
    }
    return JsonSpec(type: type, isList: isList, span: named.span);
  }

  /// The methods every client of a function has, which no route can be
  /// named as.
  static const clientMethods = {'getExecution', 'getExecutions'};

  /// The methods of HTTP a function can be called with.
  static const methods = [
    'GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS', 'HEAD', //
  ];

  /// What a method of the client takes besides the parameters of the path:
  /// no parameter can take such a name.
  static const reservedParameters = {'input', 'at'};

  /// The name of the method of the client.
  final String name;

  /// The method of HTTP.
  final String method;

  /// The path, with `$name` for each parameter.
  final String path;

  /// The doc comment of the method, or empty.
  final String doc;

  /// What the route takes, or null when it takes nothing.
  final JsonSpec? input;

  /// What the route answers with, or null when its answer carries nothing
  /// to read.
  final JsonSpec? output;

  /// The refusals the route answers with, by status.
  final List<RouteErrorSpec> errors;

  /// The headers the method sends, each a parameter of it.
  final List<HeaderSpec> headers;

  /// The parameters of the query string, each a parameter of the method.
  final List<QueryParamSpec> query;

  /// Whether the route only starts the function and returns at once.
  final bool isAsync;

  /// Whether the client tells how a run of the route has ended: it is
  /// [isAsync] and names its refusals.
  bool get hasOutcome => isAsync && errors.isNotEmpty;

  /// The method of the client that reads how a run has ended, when
  /// [hasOutcome].
  String get outcomeMethod => 'get${pascal(name)}Outcome';

  /// Whether the route takes its body as it comes (`input: raw`): the
  /// client sends a string with its `content-type`, the function reads
  /// `request.text`, `request.bytes` or `request.form`.
  final bool rawInput;

  /// Whether the route answers in parts (`output: {stream: ...}`): [output]
  /// is then what each part holds. The client calls it through the domain
  /// of the function.
  final bool streamed;

  /// Whether the route answers with a redirect (`output: redirect`): the
  /// function returns where to, the client reads it from `location`.
  final bool redirect;

  /// The status the route answers with when it succeeds, or null for the
  /// default: 302 for a redirect, 200 for an object, 204 for nothing.
  final int? status;

  /// The statuses of success the handler picks from, when `status` is a
  /// list; empty otherwise. The handler then returns `WithStatus`.
  final List<int> statuses;

  /// Where the route is declared in the spec file.
  final SourceSpan? span;

  /// The parameters of the path the call always has, in their order: not
  /// [optionalParameter].
  List<String> get parameters => [
    for (final segment in path.split('/'))
      if (segment.startsWith(r'$') && !segment.endsWith('?'))
        segment.substring(1),
  ];

  /// The parameter of the last segment when the path can go without it:
  /// `token` for `/leads/$token?`.
  String? get optionalParameter => switch (path.split('/').last) {
    final last when last.startsWith(r'$') && last.endsWith('?') =>
      last.substring(1, last.length - 1),
    _ => null,
  };

  /// The path without the segment of [optionalParameter], or [path] when
  /// it has none: `/leads` for `/leads/$token?`.
  String get requiredPath => optionalParameter == null
      ? path
      : switch (path.substring(0, path.lastIndexOf('/'))) {
          '' => '/',
          final shorter => shorter,
        };

  /// The paths the route is called with, with its parameters standing as
  /// `{}`: two routes with one pattern cannot be told apart.
  List<String> get pathPatterns => [
    if (optionalParameter != null) _pattern(requiredPath),
    _pattern(path.endsWith('?') ? path.substring(0, path.length - 1) : path),
  ];

  static String _pattern(String path) => path
      .split('/')
      .map((segment) => segment.startsWith(r'$') ? '{}' : segment)
      .join('/');

  /// The names the methods of the routes class of a function have already,
  /// which no route of a function with its own package can be named as.
  static const routesMembers = {'configure', 'env', 'envOf'};

  /// Fails when the generated function could not serve the route as the
  /// spec describes it. [at] names the function.
  ///
  /// The client takes more than the router of the function: a status of
  /// 1xx or 3xx, or a path the router reads otherwise.
  void checkServed(String at, {bool usesClients = false}) {
    final where = '$at, route `$name`';
    if (routesMembers.contains(name) || (usesClients && name == 'clients')) {
      throw GenerationException(
        '$where: every routes class of a function has `$name` already. '
        'Name the route otherwise.',
        span: span,
      );
    }
    for (final parameter in [
      ...parameters,
      ?optionalParameter,
      for (final header in headers) header.parameter,
      for (final parameter in query) parameter.parameter,
    ]) {
      if (parameter == 'request') {
        throw GenerationException(
          '$where: `\$request` is what every method of the routes class '
          'takes already. Name the parameter otherwise.',
          span: span,
        );
      }
    }
    for (final segment in path.split('/').skip(1)) {
      if (segment.startsWith(r'$')) continue;
      final problem = segment.isEmpty && path != '/'
          ? 'has an empty segment'
          : segment.contains(RegExp('[%*]'))
          ? 'has `%` or `*` in `$segment`'
          : segment.startsWith(':')
          ? 'has `$segment`, which the router reads as a parameter'
          : null;
      if (problem == null) continue;
      throw GenerationException(
        '$where: the path $problem, which the router of the function does '
        r'not take. A parameter is written `$name`.',
        span: span,
      );
    }
    for (final error in errors) {
      if (error.status < 400) {
        throw GenerationException(
          '$where, `errors`, `${error.status}`: the function refuses through '
          'appwrite_functions_router, which answers a refusal with a status '
          'from 400 to 599.',
          span: error.span,
        );
      }
      if (snake(error.name) == 'route_not_found') {
        throw GenerationException(
          '$where, `errors`, `${error.status}`: `route_not_found` is how the '
          'router answers a path it has no route for, and the client reads '
          'that as `UnknownStatus`. Name the refusal otherwise.',
          span: error.span,
        );
      }
    }
  }

  /// What the route takes and answers.
  Iterable<JsonSpec> get values => [
    ?input,
    ?output,
    for (final error in errors) ?error.body,
  ];
}

/// A header a route sends: a parameter of the method of the client.
class HeaderSpec {
  /// Creates a [HeaderSpec].
  const HeaderSpec({
    required this.header,
    required this.parameter,
    this.isRequired = true,
    this.span,
  });

  /// Reads the header [header] of the route at [at].
  ///
  /// Written as the parameter: `$name`, or `$?name` for one that may be left
  /// out, as in the filters of a query.
  factory HeaderSpec.read(String at, SpecText header, SpecNode node) {
    final where = '$at, header `$header`';
    if (!RegExp(r"^[A-Za-z0-9!#$%&'*+.^_`|~-]+$").hasMatch(header.value)) {
      throw GenerationException(
        '$where: `$header` is not the name of a header of HTTP.',
        span: header.span,
      );
    }
    final lower = header.value.toLowerCase();
    if (lower.startsWith('x-appwrite-') || lower == 'content-type') {
      throw GenerationException(
        lower == 'content-type'
            ? '$where: the client sets `content-type` itself, to JSON, when '
                  'the route has `input`.'
            : '$where: headers `x-appwrite-*` belong to Appwrite: it sets '
                  'them for the function itself, such as '
                  '`x-appwrite-user-id`.',
        span: header.span,
      );
    }
    final written = switch (node) {
      SpecScalar(:final String value) => value,
      _ => '',
    };
    final match = RegExp(
      r'^\$(\??)([a-z][A-Za-z0-9]*)$',
    ).firstMatch(written);
    if (match == null) {
      node.fail(
        '$where must be the parameter of the method that gives its value, in '
        r'lowerCamelCase: `$language`, or `$?language` for one that may be '
        'left out.',
        hint: RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(written)
            ? 'Write `\$$written`.'
            : null,
      );
    }
    final parameter = match[2]!;
    if (dartKeywords.contains(parameter)) {
      node.fail(
        '$where: `$parameter` is a word of Dart, so no parameter can have '
        'the name.',
      );
    }
    return HeaderSpec(
      header: header.value,
      parameter: parameter,
      isRequired: match[1]!.isEmpty,
      span: header.span,
    );
  }

  /// The name of the header as it is sent.
  final String header;

  /// The name of the parameter of the method that gives its value.
  final String parameter;

  /// Whether the method cannot be called without the header. Otherwise the
  /// parameter is an `Option` and the header is left out when it is `None`.
  final bool isRequired;

  /// Where the header is listed in the spec file.
  final SourceSpan? span;
}

/// A parameter of the query string of a route: `limit` in
/// `/reports?limit=20`.
class QueryParamSpec {
  /// Creates a [QueryParamSpec].
  const QueryParamSpec({
    required this.key,
    required this.parameter,
    required this.type,
    this.isRequired = false,
    this.defaultValue,
    this.span,
  });

  /// Reads the parameter [key] of the query of the route at [at], written as
  /// a variable of `env`: `string!`, `int`, or a mapping with `type`.
  factory QueryParamSpec.read(String at, SpecText key, SpecNode node) {
    final where = '$at, `query`, `$key`';
    // Characters that stand for themselves in a query.
    if (!RegExp(r'^[A-Za-z0-9._~-]+$').hasMatch(key.value)) {
      throw GenerationException(
        '$where: a parameter of the query is named with letters, digits, '
        '`-`, `_`, `.` and `~`.',
        span: key.span,
      );
    }
    final (:settings, :type, :isRequired, :defaultValue) = _readScalar(
      where,
      node,
      what: 'parameter',
      always: 'is always sent',
      keys: const {'type', 'required', 'default', 'name'},
    );
    final nameNode = settings?['name'];
    final name = nameNode?.name() ?? camel(key.value);
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name) ||
        dartKeywords.contains(name)) {
      throw GenerationException(
        '$where: the parameter of the method would be named `$name`, which is '
        'not a name a Dart parameter can have. Give it one: `{type: $type, '
        'name: ...}`.',
        span: nameNode?.span ?? key.span,
      );
    }
    return QueryParamSpec(
      key: key.value,
      parameter: name,
      type: type,
      isRequired: isRequired,
      defaultValue: defaultValue,
      span: key.span,
    );
  }

  /// The name as it is sent.
  final String key;

  /// The name of the parameter of the method that gives its value.
  final String parameter;

  /// The type in the spec: `string`, `int`, `double` or `bool`.
  final String type;

  /// Whether the method cannot be called without it.
  final bool isRequired;

  /// What is sent, and what the function takes, when the caller gives none.
  final Object? defaultValue;

  /// Where the parameter is listed in the spec file.
  final SourceSpan? span;

  /// The Dart type of a value.
  String get dartType => structScalars[type]!;

  /// The Dart constant of [defaultValue], or null.
  String? get defaultLiteral => scalarLiteral(type, defaultValue);
}

/// The Dart constant of [value] of the scalar [type] of the spec, or null
/// without one.
String? scalarLiteral(String type, Object? value) => switch (value) {
  null => null,
  final String value => literal(value),
  final num value when type == 'double' => '${value.toDouble()}',
  _ => '$value',
};

/// Reads a plain value at [where]: a type alone, with `!` when it is
/// required, or a mapping of [keys]. [what] it is and [always] are words of
/// the messages.
({SpecMap? settings, String type, bool isRequired, Object? defaultValue})
_readScalar(
  String where,
  SpecNode node, {
  required String what,
  required String always,
  required Set<String> keys,
}) {
  final settings = switch (node) {
    SpecScalar(value: String()) => null,
    SpecMap() => node.map(where)..keys(keys),
    _ => node.fail(
      '$where must be a type, as `string!`, or a mapping with `type`.',
    ),
  };
  final typeNode = settings == null
      ? node
      : settings.need('type', '$where needs `type`.');
  final written = typeNode.name();
  final isMarked = written.endsWith('!');
  if (isMarked && settings != null) {
    typeNode.fail(
      '$where: `!` goes with a type written alone. In a mapping the '
      '$what is marked by `required: true`.',
    );
  }
  final type = isMarked ? written.substring(0, written.length - 1) : written;
  if (!structScalars.containsKey(type)) {
    typeNode.fail(
      '$where: unknown type `$type`. Known types: '
      '${structScalars.keys.join(', ')}.',
      hint: didYouMean(type, structScalars.keys),
    );
  }
  final isRequired = isMarked || (settings?['required']?.boolean() ?? false);
  final defaultNode = settings?['default'];
  final defaultValue = switch (defaultNode) {
    null => null,
    SpecScalar(:final value?) => value,
    _ => defaultNode.fail('$where: the default must be a single value.'),
  };
  if (isRequired && defaultNode != null) {
    node.fail(
      '$where: `required` and `default` exclude each other: a required '
      '$what $always.',
    );
  }
  final fits = switch (type) {
    _ when defaultValue == null => true,
    'string' => defaultValue is String,
    'int' => defaultValue is int,
    'double' => defaultValue is num,
    _ => defaultValue is bool,
  };
  if (!fits) {
    defaultNode!.fail(
      '$where: the default `$defaultValue` is not a value of the type '
      '`$type`.',
    );
  }
  return (
    settings: settings,
    type: type,
    isRequired: isRequired,
    defaultValue: defaultValue,
  );
}

/// A refusal a route answers with: a status of the answer that the
/// application tells apart.
class RouteErrorSpec {
  /// Creates a [RouteErrorSpec].
  const RouteErrorSpec({
    required this.status,
    required this.name,
    this.doc = '',
    this.body,
    this.span,
  });

  /// Reads the status [status] of the route at [at].
  factory RouteErrorSpec.read(String at, SpecText status, SpecNode node) {
    final code = int.tryParse(status.value);
    if (code == null || code < 100 || code > 599 || (code ~/ 100) == 2) {
      throw GenerationException(
        '$at, `errors`: `$status` is not a status of a refusal. A key is a '
        'status of HTTP, 100 to 599, other than 2xx: those are success.',
        span: status.span,
      );
    }
    final where = '$at, `errors`, `$status`';
    final settings = switch (node) {
      SpecScalar(value: String()) => null,
      SpecMap() => node.map(where)..keys(const {'name', 'body', 'doc'}),
      _ => node.fail(
        '$where must be the name of the failure, or a mapping with `name` '
        'and `body`.',
      ),
    };
    final nameNode = settings == null
        ? node
        : settings.need('name', '$where needs `name`.');
    final name = nameNode.name();
    if (!isStructName(name)) {
      nameNode.fail(
        '$where: `$name` is not a name of a failure. It is written in '
        'UpperCamelCase, as `LimitReached`.',
      );
    }
    if (reserved.contains(name)) {
      nameNode.fail(
        '$where: `$name` is a failure every route has already: '
        '${reserved.join(', ')}. Name this one otherwise.',
      );
    }
    final body = switch (settings?['body']) {
      null => null,
      final node => RouteSpec.value('$where, `body`', node),
    };
    return RouteErrorSpec(
      status: code,
      name: name,
      doc: (settings?['doc']?.text() ?? '').trim(),
      body: body,
      span: status.span,
    );
  }

  /// The variants every route has, which no refusal of the spec can be
  /// named as.
  static const reserved = [
    'NoConnection', 'TimedOut', 'Unavailable', 'Forbidden', 'RateLimited',
    'Rejected', 'ServerError', 'DidNotFinish', 'UnknownStatus', 'Malformed',
    'Unexpected', //
  ];

  /// The status of the answer.
  final int status;

  /// The name of the variant, without the name of the route.
  final String name;

  /// The doc comment of the variant, or empty.
  final String doc;

  /// What the answer carries, or null when it carries nothing to read.
  final JsonSpec? body;

  /// Where the status is listed in the spec file.
  final SourceSpan? span;
}

/// The package of a function itself: `package` of a function in the spec.
class FunctionPackageSpec {
  /// Creates a [FunctionPackageSpec].
  const FunctionPackageSpec({
    required this.name,
    required this.description,
    required this.directory,
    this.span,
  });

  /// Reads `package` of the function [function].
  factory FunctionPackageSpec.read(String function, SpecNode node) {
    final at = 'Function `$function`, `package`';
    final settings = switch (node) {
      SpecScalar(value: null) => null,
      SpecMap() => node.map(at),
      _ => node.fail(
        '$at must be a mapping, as `{name: ${snake(function)}_function}`: '
        'the package of the function itself.',
      ),
    };
    settings?.keys(
      const {'name', 'description', 'directory'},
      hints: const {
        'router':
            'Where appwrite_functions_router is taken from is written in '
            'pubspec.yaml of the package, not in the spec.',
      },
    );
    final nameNode = settings?['name'];
    final name =
        nameNode?.name() ??
        '${snake(function).replaceAll(RegExp('[^a-z0-9_]'), '_')}_function';
    if (const {'main', 'routes'}.contains(name)) {
      throw GenerationException(
        '$at: a package named `$name` would put its library at '
        '`lib/$name.dart`, which the package keeps for something else. Name '
        'it otherwise.',
        span: nameNode?.span ?? node.span,
      );
    }
    if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name)) {
      throw GenerationException(
        '$at: `$name` is not the name of a package. The name of a package is '
        'lower case letters, digits and underscores, and starts with a '
        'letter.',
        span: nameNode?.span ?? node.span,
      );
    }
    return FunctionPackageSpec(
      name: name,
      description:
          settings?['description']?.text() ?? 'The `$function` function.',
      directory: settings?['directory']?.text() ?? name,
      span: node.span,
    );
  }

  /// The name of the package.
  final String name;

  /// The description of the package.
  final String description;

  /// The directory of the package, relative to the spec.
  final String directory;

  /// Where the package is described in the spec file.
  final SourceSpan? span;
}

/// A variable of the environment a function reads: a key of `env`.
class EnvVarSpec {
  /// Creates an [EnvVarSpec].
  const EnvVarSpec({
    required this.key,
    required this.name,
    required this.type,
    this.isRequired = false,
    this.defaultValue,
    this.isSecret = false,
    this.span,
  });

  /// Reads the variable [key] of the function at [at].
  ///
  /// Written as the field of a struct: `string!` for one the function
  /// cannot run without, `string` for one it may lack, or a mapping with
  /// `type`, `required`, `default` and `name`.
  factory EnvVarSpec.read(String at, SpecText key, SpecNode node) {
    final where = '$at, `env`, `$key`';
    if (!RegExp(r'^[A-Z][A-Z0-9_]*$').hasMatch(key.value)) {
      throw GenerationException(
        '$where: `$key` is not the name of a variable. A variable is named '
        'in upper case: `REPORTS_SECRET`.',
        span: key.span,
      );
    }
    if (key.value.startsWith('APPWRITE_')) {
      throw GenerationException(
        '$where: variables `APPWRITE_*` are set by Appwrite. Read them from '
        '`request.context`.',
        span: key.span,
      );
    }
    final (:settings, :type, :isRequired, :defaultValue) = _readScalar(
      where,
      node,
      what: 'variable',
      always: 'is always set',
      keys: const {'type', 'required', 'default', 'name', 'secret'},
    );
    final nameNode = settings?['name'];
    final name = nameNode?.name() ?? camel(key.value.toLowerCase());
    if (!RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(name) ||
        dartKeywords.contains(name) ||
        objectMembers.contains(name)) {
      throw GenerationException(
        '$where: the field of the variable would be named `$name`, which is '
        'not a name a Dart field can have. Give it one: `{type: ..., name: '
        '...}`.',
        span: nameNode?.span ?? key.span,
      );
    }
    return EnvVarSpec(
      key: key.value,
      name: name,
      type: type,
      isRequired: isRequired,
      defaultValue: defaultValue,
      isSecret: settings?['secret']?.boolean() ?? false,
      span: key.span,
    );
  }

  /// Whether the value is a secret: `awgen deploy` stores it so that the
  /// API does not give it back, and never prints it.
  final bool isSecret;

  /// The name of the variable.
  final String key;

  /// The name of the Dart field.
  final String name;

  /// A key of [structScalars].
  final String type;

  /// Whether the function cannot run without the variable.
  final bool isRequired;

  /// What the variable reads as when it is not set, or null.
  final Object? defaultValue;

  /// Where the variable is listed in the spec file.
  final SourceSpan? span;

  /// The Dart type of the field.
  String get dartType {
    final type = structScalars[this.type]!;
    return isRequired || defaultValue != null ? type : '$type?';
  }
}

/// How `awgen deploy` creates the function on the server: the `deploy` key
/// of a function with `package`.
class FunctionDeploySpec {
  /// Creates a [FunctionDeploySpec].
  const FunctionDeploySpec({
    this.name,
    this.runtime = defaultRuntime,
    this.timeout = 15,
    this.execute = const [],
    this.schedule,
    this.events = const [],
    this.logging = true,
    this.scopes = const [],
    this.commands = defaultCommands,
    this.description,
    this.interval,
    this.buildSpecification,
    this.runSpecification,
    this.deploymentRetention,
  });

  /// Reads the `deploy` key of the function at [at]: [node] is null when
  /// the key is not written, which deploys it with the defaults. Returns
  /// null for `deploy: false`.
  static FunctionDeploySpec? read(String at, SpecNode? node) {
    if (node == null) return const FunctionDeploySpec();
    if (node case SpecScalar(:final bool value)) {
      return value ? const FunctionDeploySpec() : null;
    }
    final where = '$at, `deploy`';
    final settings = node.map(where)
      ..keys(const {
        'name',
        'runtime',
        'timeout',
        'execute',
        'schedule',
        'events',
        'logging',
        'scopes',
        'commands',
        'description',
        'interval',
        'specification',
        'deploymentRetention',
      });
    final runtimeNode = settings['runtime'];
    final runtime = runtimeNode?.text() ?? defaultRuntime;
    final version = RegExp(r'^dart-(\d+)\.(\d+)$').firstMatch(runtime);
    if (version == null ||
        int.parse(version[1]!) * 100 + int.parse(version[2]!) < 308) {
      runtimeNode!.fail(
        '$where: `runtime` is a Dart runtime of Appwrite, `dart-3.8` or '
        'newer, as `$defaultRuntime`.',
      );
    }
    final timeoutNode = settings['timeout'];
    final timeout = switch (timeoutNode) {
      null => 15,
      SpecScalar(value: final int timeout) when timeout > 0 => timeout,
      _ => timeoutNode.fail(
        '$where: `timeout` is a number of seconds, as `15`.',
      ),
    };
    List<SpecText> texts(String key) =>
        settings[key]?.list().names() ?? const <SpecText>[];
    List<String> names(String key) => [
      for (final item in texts(key)) item.value,
    ];
    final execute = [
      for (final item in texts('execute'))
        ExecuteRole.parse(item.value) ??
            (throw GenerationException(
              '$where: `${item.value}` in `execute` is not a role of '
              'Appwrite.',
              span: item.span,
              hint:
                  'A role is `any`, `guests`, `users`, `users/verified`, '
                  '`users/unverified`, `user:<id>`, `user:<id>/verified`, '
                  '`team:<id>`, `team:<id>/<role>`, `member:<id>` or '
                  '`label:<label>`.',
            )),
    ];
    final scopes = [
      for (final item in texts('scopes'))
        KeyScope.parse(item.value) ??
            (throw GenerationException(
              '$where: `${item.value}` in `scopes` is not a scope of a key '
              'of Appwrite.',
              span: item.span,
              hint:
                  'Scopes are written as the server names them, such as '
                  '`users.read` or `files.write`.',
            )),
    ];
    final commandsNode = settings['commands'];
    final commands = commandsNode?.text() ?? defaultCommands;
    if (commands.trim().isEmpty) {
      commandsNode!.fail(
        '$where: `commands` builds the function, at least '
        '`$defaultCommands`.',
      );
    }
    int? whole(String key, int least, String what) => switch (settings[key]) {
      null => null,
      SpecScalar(:final int value) when value >= least => value,
      final node => node.fail('$where: `$key` is $what.'),
    };
    final interval = whole('interval', 1, 'a number of minutes, as `30`');
    if (interval != null && settings['schedule'] != null) {
      settings['interval']!.fail(
        '$where: a function runs by `schedule` or by `interval`, not by both.',
      );
    }
    final String? build;
    final String? run;
    switch (settings['specification']) {
      case null:
        build = run = null;
      case final SpecScalar node:
        build = run = node.name();
      case final node:
        final map = node.map('$where, `specification`')
          ..keys(const {'build', 'run'});
        build = map['build']?.name();
        run = map['run']?.name();
    }
    return FunctionDeploySpec(
      description: settings['description']?.text(),
      interval: interval,
      buildSpecification: build,
      runSpecification: run,
      deploymentRetention: whole(
        'deploymentRetention',
        0,
        'a number of days, as `30`; `0` keeps every deployment',
      ),
      name: settings['name']?.text(),
      runtime: runtime,
      timeout: timeout,
      execute: execute,
      schedule: settings['schedule']?.text(),
      events: names('events'),
      logging: settings['logging']?.boolean() ?? true,
      scopes: scopes,
      commands: commands,
    );
  }

  /// Whether the server starts the function without a call: on a schedule,
  /// or on an event of [events].
  bool get startsItself => isScheduled || events.isNotEmpty;

  /// Whether the server starts the function on a schedule.
  bool get isScheduled => schedule != null || interval != null;

  /// The runtime a function is deployed on when the spec names none.
  static const defaultRuntime = 'dart-3.11';

  /// What builds a function when the spec says nothing else: the models
  /// are generated and committed, so getting the packages is enough.
  static const defaultCommands = 'dart pub get';

  /// The file the runtime starts every generated function from.
  static const entrypoint = 'lib/main.dart';

  /// The name shown on the server, or null for the id of the function.
  final String? name;

  /// The runtime, such as `dart-3.11`.
  final String runtime;

  /// How many seconds an execution may take.
  final int timeout;

  /// Who may execute the function, as roles: `any`, `users`. Empty: only
  /// API keys.
  final List<ExecuteRole> execute;

  /// A CRON expression the function runs on, or null.
  final String? schedule;

  /// The events of the server that start the function.
  final List<String> events;

  /// Whether the server keeps the logs of executions.
  final bool logging;

  /// Scopes of the key of the execution besides those `uses` needs.
  final List<KeyScope> scopes;

  /// The commands that build the function on the server.
  final String commands;

  /// What the function is for. Null leaves it as it is on the server.
  final String? description;

  /// How many minutes are between two runs the server starts by itself, or
  /// null. It picks the moment in each of them.
  final int? interval;

  /// The processor and the memory of the builds, such as `s-1vcpu-512mb`.
  /// Null leaves them as they are on the server.
  final String? buildSpecification;

  /// The processor and the memory of the executions. Null leaves them as
  /// they are on the server.
  final String? runSpecification;

  /// How many days the server keeps the deployments that are not active, 0
  /// for ever. Null leaves it as it is on the server.
  final int? deploymentRetention;
}

/// What starts a function that has no routes and no row events.
enum ServerTrigger {
  /// `deploy.schedule` or `deploy.interval`.
  schedule('onSchedule'),

  /// An event of `deploy.events`.
  event('onEvent');

  const ServerTrigger(this.method);

  /// The method of the routes class it calls.
  final String method;
}

/// A role of Appwrite that may execute a function: `any`, `users`,
/// `team:<id>/<role>` and the like, as the server writes it.
extension type const ExecuteRole._(String value) {
  /// The role [value] names, or null when it is not a role of Appwrite.
  static ExecuteRole? parse(String value) =>
      _role.hasMatch(value) ? ExecuteRole._(value) : null;

  /// A role that is not empty and holds no `:` or `/` of its own in an id.
  static final _role = RegExp(
    '^(any|guests|users(/(verified|unverified))?'
    r'|user:[^:/\s]+(/(verified|unverified))?'
    r'|team:[^:/\s]+(/[^:/\s]+)?'
    r'|member:[^:/\s]+'
    r'|label:[^:/\s]+)$',
  );
}

/// The row events of one table that a function takes: an entry of
/// `events`, as `link_clicks: [create]`.
class TableEventsSpec {
  /// Creates a [TableEventsSpec].
  const TableEventsSpec({
    required this.table,
    required this.actions,
    this.span,
  });

  /// Reads the events of [table] of the function at [at].
  factory TableEventsSpec.read(String at, SpecText table, SpecNode node) {
    final where = '$at, `events.$table`';
    final listed = node.list().names();
    if (listed.isEmpty) {
      node.fail('$where lists no event: ${allActions.join(', ')}.');
    }
    final actions = <String>[];
    for (final action in listed) {
      if (!allActions.contains(action.value)) {
        throw GenerationException(
          '$where: `${action.value}` is not an event of a row. Known: '
          '${allActions.join(', ')}.',
          span: action.span,
          hint: didYouMean(action.value, allActions),
        );
      }
      if (actions.contains(action.value)) {
        throw GenerationException(
          '$where lists `${action.value}` twice.',
          span: action.span,
        );
      }
      actions.add(action.value);
    }
    return TableEventsSpec(
      table: table.value,
      actions: actions,
      span: table.span,
    );
  }

  /// What can happen to a row, as the last part of the name of its event.
  static const allActions = ['create', 'update', 'delete'];

  /// The id of the table.
  final String table;

  /// The events taken, of [allActions], in the order of the spec.
  final List<String> actions;

  /// Where the table is named under `events`.
  final SourceSpan? span;

  /// The events the function subscribes to on the server, in the database
  /// [database].
  ///
  /// The server names an event of a row after the type of its database:
  /// `tablesdb.…` for a database of TablesDB, `databases.…collections…`
  /// for one made through the legacy Databases API, and adds aliases to
  /// both. `databases.<db>.tables.<table>.rows.…` is among the names of
  /// either, so a function subscribed with it runs whatever the type;
  /// `tablesdb.…` alone would miss a legacy database.
  List<String> subscriptions(String database) => [
    for (final action in actions)
      'databases.$database.tables.$table.rows.*.$action',
  ];

  /// The patterns of the router for [action]. The function is told the
  /// first name of the event: `tablesdb.…` for a database of TablesDB,
  /// `databases.…collections…documents…` for a legacy one. The third,
  /// `databases.…tables…rows…`, is an alias the server does not put first
  /// today; it is matched so that a change of the order does not lose an
  /// event.
  List<String> patterns(String action) => [
    'tablesdb.*.tables.$table.rows.*.$action',
    'databases.*.collections.$table.documents.*.$action',
    'databases.*.tables.$table.rows.*.$action',
  ];

  /// The past tense of [action] in a name: `Created`.
  static String pastOf(String action) => switch (action) {
    'create' => 'Created',
    'update' => 'Updated',
    _ => 'Deleted',
  };
}

/// Which web pages may call a function from a browser: the `cors` key of a
/// function with `package`.
class CorsSpec {
  /// Creates a [CorsSpec].
  const CorsSpec({required this.origins, this.headers = const []});

  /// Reads the `cors` key of the function at [at].
  factory CorsSpec.read(String at, SpecNode node) {
    final where = '$at, `cors`';
    final yaml = node.map(where)..keys(const {'origins', 'headers'});
    final originsNode = yaml.need(
      'origins',
      '$where needs `origins`: the origins of the pages that call the '
          "function, as `[https://example.com]`, or `['*']` for any.",
    );
    final origins = originsNode.list().names();
    if (origins.isEmpty) {
      originsNode.fail('$where, `origins` names no origin.');
    }
    for (final origin in origins) {
      final uri = Uri.tryParse(origin.value);
      final valid =
          origin.value == '*' ||
          (uri != null &&
              (uri.scheme == 'http' || uri.scheme == 'https') &&
              uri.host.isNotEmpty &&
              uri.path.isEmpty &&
              !uri.hasQuery &&
              !uri.hasFragment);
      if (!valid) {
        throw GenerationException(
          '$where: `${origin.value}` is not an origin. An origin is a scheme '
          'and a host, and a port when it is not the default: '
          '`https://example.com`. `*` stands for any.',
          span: origin.span,
        );
      }
    }
    if (origins.length > 1 && origins.any((origin) => origin.value == '*')) {
      originsNode.fail(
        '$where: `*` stands for any origin, so it is listed alone.',
      );
    }
    final headers = [
      for (final header
          in yaml['headers']?.list().names() ?? const <SpecText>[])
        header.value,
    ];
    return CorsSpec(
      origins: [for (final origin in origins) origin.value],
      headers: headers,
    );
  }

  /// The origins that may call the function, or `['*']` for any.
  final List<String> origins;

  /// The headers a page may send besides those of the routes and
  /// `content-type`.
  final List<String> headers;

  /// Whether any origin may call the function.
  bool get anyOrigin => origins.length == 1 && origins.single == '*';
}
