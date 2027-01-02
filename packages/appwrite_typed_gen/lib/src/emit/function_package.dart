import 'dart:convert';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:appwrite_typed_gen/src/taken_names.dart';

/// The directory of a function package that a run of the generator owns:
/// it empties it and writes it anew.
const functionGeneratedDir = 'lib/src/generated';

/// The first line of a file the generator creates once and leaves to the
/// user.
const scaffoldHeader =
    '// Created by appwrite_typed_gen. This file is yours: the generator does '
    'not write it again.\n';

/// A client of what a function uses: what it is the client of, as a phrase,
/// the field of the holder, its class, its file (null for a client of
/// appwrite_typed_server), the services of the SDK it is made over, whether
/// it takes a policy of repeats and a time limit of transfers, and whether
/// it takes the time limit of the holder.
typedef UsedClient = ({
  String what,
  String field,
  String client,
  String? path,
  List<String> services,
  bool retries,
  bool transfers,
  bool timeout,
});

/// The clients of what a function uses, generated as for a package with
/// `target: server`.
final class UsedClients {
  /// Creates the [UsedClients].
  const UsedClients({
    required this.files,
    required this.clients,
    required this.database,
    required this.dependencies,
    this.functions = const [],
    this.eventRows = const {},
  });

  /// The functions of `uses.functions`: their routes take and answer
  /// structs of the models of the function package.
  final List<FunctionSpec> functions;

  /// The tables of `events` of the function by id: the name of their row
  /// in the names of the methods, as `LinkClick`, and the model an event
  /// carries the row in.
  final Map<String, ({String model, String row})> eventRows;

  /// The files of the clients and their models, formatted: path in the
  /// package of the function to content.
  final Map<String, String> files;

  /// A client of each table, bucket and service of `uses`.
  final List<UsedClient> clients;

  /// The id of the database the clients of the tables default to, or null
  /// when the function uses no table.
  final String? database;

  /// The lines of `dependencies` of the pubspec the clients need.
  final String dependencies;
}

/// A row event a function takes: a method of the routes class.
typedef _EventHandler = ({
  String method,
  String row,
  String table,
  String action,
  TableEventsSpec events,
});

/// The methods of the row events of [function], named after the rows of
/// [clients].
List<_EventHandler> _eventHandlers(
  FunctionSpec function,
  UsedClients? clients,
) {
  final handlers = <_EventHandler>[];
  for (final events in function.events) {
    final (:model, :row) = clients!.eventRows[events.table]!;
    for (final action in events.actions) {
      final method = 'on$model${TableEventsSpec.pastOf(action)}';
      final route = function.routes
          .where((route) => route.name == method)
          .firstOrNull;
      if (route != null || RouteSpec.routesMembers.contains(method)) {
        throw GenerationException(
          'Function `${function.id}`: the events of `${events.table}` would '
          'be the method `$method`, which the routes class already has. '
          'Name the route otherwise.',
          span: route?.span ?? events.span,
        );
      }
      handlers.add((
        method: method,
        row: row,
        table: events.table,
        action: action,
        events: events,
      ));
    }
  }
  return handlers;
}

String _eventDoc(_EventHandler handler) => docComment(
  'Called when a row of `${handler.table}` is '
  '${TableEventsSpec.pastOf(handler.action).toLowerCase()}, with the row '
  'the event carries: the event '
  '`${handler.events.patterns(handler.action).first}`, or its name in the '
  'Databases API.',
  indent: 2,
);

String _eventSignature(_EventHandler handler) {
  final parameters = 'RouteRequest request, ${handler.row} row';
  return 'FutureOr<void> ${handler.method}($parameters)';
}

String _triggerDoc(FunctionSpec function, ServerTrigger trigger) => docComment(
  switch (trigger) {
    ServerTrigger.schedule =>
      'Called when the server starts the function on its schedule.',
    ServerTrigger.event =>
      'Called when one of the events of `deploy` starts the function: '
          '${function.deploy!.events.map((event) => '`$event`').join(', ')}. '
          'The name of the event is `request.event`, and what it is about '
          '`request.jsonMap`.',
  },
  indent: 2,
);

String _triggerSignature(ServerTrigger trigger) =>
    'FutureOr<void> ${trigger.method}(RouteRequest request)';

/// The variable of the environment of a function that names the database of
/// its tables, when it is not the one of the spec.
const databaseVariable = 'APPWRITE_TYPED_DATABASE_ID';

/// The package of [function] itself: what the generator writes every time,
/// and what it creates once for the user.
///
/// [structs] are the structs of the spec by name. [clients] are the clients
/// of `uses`, when it names any.
({Map<String, String> files, Map<String, String> scaffold}) emitFunctionPackage(
  FunctionSpec function,
  Map<String, StructIR> structs, {
  UsedClients? clients,
}) {
  final served = function.package!;
  final package = served.name;
  final generated = 'package:$package/src/generated';
  final models = structsOf(
    const [],
    roots: [
      for (final value in [
        ...function.values,
        for (final called in clients?.functions ?? const <FunctionSpec>[])
          ...called.values,
      ])
        if (value.struct case final name?) structs[name]!,
    ],
  );
  final hasErrors = function.routes.any((route) => route.errors.isNotEmpty);
  final files = <String, String>{
    for (final struct in models) ...{
      '$functionGeneratedDir/models/${struct.file}.dart': _emitStruct(
        struct,
        generated,
      ),
      for (final field in struct.fields)
        if (field.isEnum)
          '$functionGeneratedDir/models/${snake(field.enumName)}.dart':
              _emitEnum(field),
    },
  };
  if (models.isNotEmpty) {
    files['$functionGeneratedDir/models/models.dart'] = _exports(
      files.keys.where((path) => path.contains('/models/')),
      from: '$functionGeneratedDir/models',
    );
  }
  if (hasErrors) {
    files['$functionGeneratedDir/errors.dart'] = _emitErrors(
      function,
      generated,
      hasModels: models.isNotEmpty,
    );
  }
  if (function.env.isNotEmpty) {
    files['$functionGeneratedDir/env.dart'] = _emitEnv(function);
  }
  if (clients != null) {
    files['$functionGeneratedDir/clients.dart'] = _emitClients(
      function,
      clients,
      package,
    );
  }
  final events = _eventHandlers(function, clients);
  files['$functionGeneratedDir/routes.dart'] = _emitRoutes(
    function,
    generated,
    hasModels: models.isNotEmpty,
    hasClients: clients != null,
    events: events,
  );
  files['$functionGeneratedDir/router.dart'] = _emitRouter(
    function,
    generated,
    hasModels: models.isNotEmpty,
    events: events,
  );
  _checkNames(function, {
    ...files,
    ...?clients?.files,
  }, usesClients: clients != null);
  const clientsDir = '$functionGeneratedDir/clients/';
  files['lib/$package.dart'] = [
    docComment(served.description),
    'library;',
    '',
    "export 'package:appwrite_functions_router/appwrite_functions_router.dart';",
    if (clients != null) ...[
      "export 'package:appwrite_typed_server/appwrite_typed_server.dart';",
      // What the `permissions` of a create or an update are built with.
      "export 'package:dart_appwrite/dart_appwrite.dart' show ID, Permission, Role;",
      // The clients answer with these: a file of the function needs no
      // import of its own for them. Without clients fpdart is not a
      // dependency of the package.
      "export 'package:fpdart/fpdart.dart' show $_fpdartShown;",
    ],
    for (final path in [
      for (final path in [...files.keys, ...?clients?.files.keys])
        if (!path.startsWith(clientsDir)
            ? !path.contains('/models/') || path.endsWith('/models.dart')
            : !path.substring(clientsDir.length).contains('/') ||
                  path.endsWith('/models.dart') ||
                  path.endsWith('/exceptions.dart'))
          path.substring('lib/'.length),
    ]..sort())
      "export '$path';",
  ].join('\n');
  files['lib/main.dart'] =
      '''
import 'package:$package/$package.dart';
import 'package:$package/routes.dart';

final FunctionRouter _router = ${function.buildRouter}(${function.routesImpl}());

/// The entry point Appwrite runs.
Future<dynamic> main(dynamic context) => _router.handle(context);
''';
  return (
    files: files,
    scaffold: {
      'lib/routes.dart': scaffoldHeader + _emitImpl(function, events),
      'pubspec.yaml': _pubspec(served, clients?.dependencies ?? ''),
      'analysis_options.yaml': _analysisOptions,
    },
  );
}

/// Fails when two classes of the package, or one of the package and one of
/// the router, would have one name: the barrel exports them all.
void _checkNames(
  FunctionSpec function,
  Map<String, String> files, {
  required bool usesClients,
}) {
  final declared = RegExp(
    '^(?:abstract |final |sealed |base )*'
    '(?:class|enum|mixin|extension type const|extension type|typedef) '
    r'(\w+)',
    multiLine: true,
  );
  final owners = <String, String>{};
  for (final MapEntry(key: path, value: source) in files.entries) {
    for (final match in declared.allMatches(source)) {
      final name = match[1]!;
      final clash = [name, '${name}Mapper']
          .where(
            functionRuntimeNames.contains,
          )
          .firstOrNull;
      final serverClash = usesClients
          ? [
              name,
              '${name}Mapper',
            ].where(serverRuntimeNames.contains).firstOrNull
          : null;
      final other = owners[name];
      if (clash == null &&
          serverClash == null &&
          (other == null || other == path)) {
        owners[name] = path;
        continue;
      }
      final where = switch ((clash, serverClash)) {
        (final clash?, _) => 'next to `$clash` of appwrite_functions_router',
        (_, final clash?) => 'next to `$clash` of appwrite_typed_server',
        _ => 'twice',
      };
      throw GenerationException(
        'Function `${function.id}`: its package would declare `$name` '
        '$where. Rename the struct, give the function another `name`'
        '${usesClients ? _anotherModel : ''}.',
        span: function.span,
      );
    }
  }
}

const _anotherModel =
    ', or give the table or bucket of `uses` another '
    '`model`';

/// `export` lines for the files at [paths], relative to [from].
String _exports(Iterable<String> paths, {required String from}) =>
    (paths.map((path) => path.substring(from.length + 1)).toList()..sort())
        .map((file) => "export '$file';")
        .join('\n');

/// The Dart type of what a route takes or answers.
String _type(JsonSpec value) {
  final element = structScalars[value.type] ?? value.type;
  return value.isList ? 'List<$element>' : element;
}

/// The Dart that reads [value] from the body of `request`.
String _read(JsonSpec value) => switch (value) {
  JsonSpec(isList: false, :final type) => '$type.fromMap(request.jsonMap)',
  JsonSpec(isList: true, struct: final struct?) =>
    '[for (final item in request.jsonList) $struct.fromMap(_object(item))]',
  _ => 'MapperContainer.globals.fromValue<${_type(value)}>(request.jsonList)',
};

/// The Dart that turns [value], held by [variable], into what `jsonEncode`
/// takes.
String _write(JsonSpec value, String variable) => switch (value) {
  JsonSpec(isList: false) => '$variable.toMap()',
  JsonSpec(isList: true, struct: _?) =>
    '[for (final item in $variable) item.toMap()]',
  _ => variable,
};

/// The Dart that turns `item`, one part of an answer, into what
/// `jsonEncode` takes.
String _writeItem(JsonSpec value) =>
    value.struct == null ? 'item' : 'item.toMap()';

/// What a route is called by in the docs: `POST /reports`.
String _call(RouteSpec route) => '`${route.method} ${route.path}`';

/// The name of the error class of [route].
String _errorClass(RouteSpec route) => '${pascal(route.name)}Error';

/// The named parameters of the method of [route], with their types.
List<String> _parameters(RouteSpec route) => [
  if (route.input case final input?) 'required ${_type(input)} input',
  for (final parameter in route.parameters) 'required String $parameter',
  if (route.optionalParameter case final name?) 'String? $name',
  for (final header in route.headers)
    if (header.isRequired)
      'required String ${header.parameter}'
    else
      'String? ${header.parameter}',
  for (final parameter in route.query)
    if (parameter.isRequired || parameter.defaultValue != null)
      'required ${parameter.dartType} ${parameter.parameter}'
    else
      '${parameter.dartType}? ${parameter.parameter}',
];

String _signature(RouteSpec route) {
  final output = route.redirect
      ? 'Uri'
      : route.output == null
      ? 'void'
      : route.statuses.isNotEmpty
      ? 'WithStatus<${_type(route.output!)}>'
      : _type(route.output!);
  final named = _parameters(route);
  final returns = route.streamed ? 'Stream<$output>' : 'FutureOr<$output>';
  return '$returns ${route.name}(RouteRequest request'
      '${named.isEmpty ? '' : ', {${named.join(', ')},}'})';
}

String _routeDoc(RouteSpec route) {
  final lines = [
    if (route.doc.isNotEmpty) route.doc,
    if (route.isAsync)
      '${_call(route)}. Started without waiting: the caller does not read the '
          'answer.'
    else if (route.streamed)
      '${_call(route)}. Answers in parts: each value of the stream is sent as '
          'it comes to a caller on the domain of the function, for 60 seconds '
          'at most. An error after the first value breaks the answer off.'
    else if (route.redirect)
      '${_call(route)}. Answers ${route.status ?? 302}, a redirect to what it '
          'returns.'
    else if (route.statuses.isNotEmpty)
      '${_call(route)}. Answers with the status it returns, one of '
          '${route.statuses.join(', ')}.'
    else
      '${_call(route)}.',
    if (route.errors.isNotEmpty)
      [
        'Refuses by throwing [${_errorClass(route)}]',
        if (route.streamed) ' before the first value',
        '.',
      ].join(),
  ];
  return docComment(lines.join('\n\n'), indent: 2);
}

String _emitRoutes(
  FunctionSpec function,
  String generated, {
  required bool hasModels,
  required bool hasClients,
  required List<_EventHandler> events,
}) {
  final hasEnv = function.env.isNotEmpty;
  final clientsClass = function.clientsClass;
  final uris = {
    'dart:async',
    'package:appwrite_functions_router/appwrite_functions_router.dart',
    if (hasModels &&
        function.routes.any(
          (route) =>
              route.input?.struct != null || route.output?.struct != null,
        ))
      '$generated/models/models.dart',
    if (hasEnv) '$generated/env.dart',
    if (hasClients) '$generated/clients.dart',
    if (events.isNotEmpty) '$generated/clients/models/models.dart',
  };
  final constructorDoc = switch ((hasEnv, hasClients)) {
    (true, true) =>
      'Routes that take the variables of the environment from [env], or '
          'from the execution when it is null, and make the clients of '
          '`uses` with [clients], or with the key of each execution when it '
          'is null.',
    (true, false) =>
      'Routes that take the variables of the environment from [env], or '
          'from the execution when it is null.',
    _ =>
      'Routes that make the clients of `uses` with [clients], or with the '
          'key of each execution when it is null.',
  };
  final constructor = hasEnv || hasClients
      ? '''
  ${docComment(constructorDoc, indent: 2)}
  ${function.routesClass}({${[if (hasEnv) '${function.envClass}? env', if (hasClients) '$clientsClass Function(RouteRequest request)? clients'].join(', ')}})
      : ${[if (hasEnv) '_env = env', if (hasClients) '_clients = clients ?? $clientsClass.forExecution'].join(', ')};

'''
      : '';
  final clientsMembers = hasClients
      ? '''
  final $clientsClass Function(RouteRequest request) _clients;

  /// The clients of what the function uses, made once for the execution of
  /// [request], with the key Appwrite gave it.
  ///
  /// Throws [ServerSetupFailure] when the execution has no key, or the
  /// environment is not that of a function of Appwrite; the router answers
  /// it with 500.
  $clientsClass clients(RouteRequest request) =>
      request.attributes.putIfAbsent(
            '$clientsClass',
            () => _clients(request),
          )
          as $clientsClass;

'''
      : '';
  final env = hasEnv
      ? '''
  ${function.envClass}? _env;

  /// The variables of the environment the spec lists, as the router read
  /// them from the first execution: see [envOf]. Read before that, they come
  /// from the environment of the process.
  ///
  /// Throws [StateError] naming a variable that is not set or does not read;
  /// never its value.
  ${function.envClass} get env =>
      _env ??= ${function.envClass}.read(const AppwriteEnvironment());

  /// The variables of the environment the spec lists, read once from the
  /// environment of the execution of [request]. The router calls it before
  /// every route, so a variable that is not set fails every route, not only
  /// the routes that read it.
  ///
  /// Throws [StateError] naming a variable that is not set or does not read;
  /// never its value.
  ${function.envClass} envOf(RouteRequest request) =>
      _env ??= ${function.envClass}.read(request.context.env);

'''
      : '';
  return '''
${imports(uris)}

${function.triggers.isEmpty ? _routesClassDoc(function) : _triggersClassDoc(function)}
abstract class ${function.routesClass} {
$constructor$env$clientsMembers  ${function.triggers.isEmpty ? _configureDoc : _configureTriggersDoc}
  void configure(FunctionRouter router) {}

${[for (final route in function.routes) '${_routeDoc(route)}\n  ${_signature(route)};', for (final event in events) '${_eventDoc(event)}\n  ${_eventSignature(event)};', for (final trigger in function.triggers) '${_triggerDoc(function, trigger)}\n  ${_triggerSignature(trigger)};'].join('\n\n')}
}
${function.routes.any((route) => route.statuses.isNotEmpty) ? _withStatus : ''}''';
}

String _triggersRouterDoc(FunctionSpec function) =>
    '''
/// The router of the function `${function.id}`, which only the server starts:
/// a run goes to [routes], and a call is answered 404.''';

String _routesClassDoc(FunctionSpec function) =>
    '''
/// The routes of the function `${function.id}`: a method per route of the
/// spec.
///
/// Implement it in `lib/routes.dart`. A route of the spec that is not
/// implemented there stops the package from compiling.''';

String _triggersClassDoc(FunctionSpec function) =>
    '''
/// What the function `${function.id}` does when the server starts it. No
/// application calls it: the spec gives it no routes.
///
/// Implement it in `lib/routes.dart`. A method that is not implemented there
/// stops the package from compiling. Once the spec gives the function a route
/// or a row event, the handlers move to [configure].''';

const _configureDoc = '''
/// Called once with the router, after the routes are added: add
  /// middleware with `use`, `beforeSend`, `onSchedule` and `onEvent` here.''';

const _configureTriggersDoc = '''
/// Called once with the router, after the handlers are added: add
  /// `beforeSend` here.''';

/// The status a route whose `status` is a list answers with.
const _answerStatus = 'status: answer.status';

/// What a route whose `status` is a list returns: the status it answers
/// with, and the body.
const _withStatus = '''

/// What a route whose `status` is a list returns: the [status] of success
/// it answers with, one of those the spec lists, and the [body].
final class WithStatus<T> {
  /// Answers with [status] and [body].
  const WithStatus(this.status, this.body);

  /// The status of the answer.
  final int status;

  /// What the route answers with.
  final T body;
}
''';

String _emitImpl(FunctionSpec function, List<_EventHandler> events) {
  final package = function.package!.name;
  final parameters = [
    if (function.env.isNotEmpty) 'super.env',
    if (function.hasClients) 'super.clients',
  ];
  final constructor = parameters.isEmpty
      ? ''
      : '  /// Routes ${[if (function.env.isNotEmpty) 'that read the environment from [env], or from the process', if (function.hasClients) 'with the clients of `uses` from [clients], or from the key of each execution'].join(', and ')}.\n'
            '  ${function.routesImpl}({${parameters.join(', ')}});\n\n';
  return '''
import 'dart:async';

import 'package:$package/$package.dart';

/// ${function.triggers.isEmpty ? 'The routes of the function `${function.id}`: what each route does.' : 'What the function `${function.id}` does when the server starts it.'}
class ${function.routesImpl} extends ${function.routesClass} {
$constructor${[
    for (final route in function.routes) '''
  @override
  ${_signature(route)} {
    // ${route.method} ${route.path}
    throw UnimplementedError('${route.name}');
  }''',
    for (final event in events) '''
  @override
  ${_eventSignature(event)} {
    // ${event.table}: ${event.action}
    throw UnimplementedError('${event.method}');
  }''',
    for (final trigger in function.triggers) '''
  @override
  ${_triggerSignature(trigger)} {
    throw UnimplementedError('${trigger.method}');
  }''',
  ].join('\n\n')}
}
''';
}

String _emitRouter(
  FunctionSpec function,
  String generated, {
  required bool hasModels,
  required List<_EventHandler> events,
}) {
  final hasEnv = function.env.isNotEmpty;
  final readsBody =
      function.routes.any((route) => route.input != null) || events.isNotEmpty;
  final readsObjects = function.routes.any(
    (route) => route.input?.struct != null && route.input!.isList,
  );
  final hasRequiredHeader = function.routes.any(
    (route) => route.headers.any((header) => header.isRequired),
  );
  final uris = {
    if (function.streams) ...{'dart:async', 'dart:convert'},
    'package:appwrite_functions_router/appwrite_functions_router.dart',
    if (readsBody) 'package:dart_mappable/dart_mappable.dart',
    // The router names a model only to read it from the body.
    if (hasModels &&
        function.routes.any((route) => route.input?.struct != null))
      '$generated/models/models.dart',
    if (events.isNotEmpty) '$generated/clients/models/models.dart',
    '$generated/routes.dart',
  };
  String eventHandler(_EventHandler event) => [
    for (final pattern in event.events.patterns(event.action))
      '..onEvent(${literal(pattern)}, ${event.method})',
  ].join('\n    ');
  final eventFunctions = [
    for (final event in events)
      '''
  // A row of `${event.table}` ${TableEventsSpec.pastOf(event.action).toLowerCase()}.
  Future<RouteResponse> ${event.method}(RouteRequest request) async {
    final row = _read(() => ${event.row}.fromMap(request.jsonMap));
    await routes.${event.method}(request, row);
    return const RouteResponse.empty();
  }
''',
  ].join('\n');
  String pathOf(String path) => [
    for (final segment in path.split('/'))
      if (segment.startsWith(r'$'))
        ':${segment.substring(1).replaceAll('?', '')}'
      else
        segment,
  ].join('/');
  // A route whose last segment can be left out is served on both paths by
  // one function.
  final twoPaths = [
    for (final route in function.routes)
      if (route.optionalParameter != null) route,
  ];
  String handler(RouteSpec route) {
    final method = route.method.toLowerCase();
    if (route.optionalParameter != null) {
      final serve = 'serve${pascal(route.name)}';
      return [
        '..$method(${literal(pathOf(route.requiredPath))}, $serve)',
        '..$method(${literal(pathOf(route.path))}, $serve)',
      ].join('\n    ');
    }
    return '..$method(${literal(pathOf(route.path))}, '
        '(request) async {\n${_handlerBodyOf(route)}\n})';
  }

  String triggerHandler(ServerTrigger trigger) {
    // Middleware of `use` does not run for what the server starts.
    final checkEnv = hasEnv ? 'routes.envOf(request);\n' : '';
    final body =
        '(request) async {\n$checkEnv'
        'await routes.${trigger.method}(request);\n'
        'return const RouteResponse.empty();\n}';
    return switch (trigger) {
      ServerTrigger.schedule => '..onSchedule($body)',
      // An event with several names may come under another one than the
      // function is subscribed by, so every event is taken.
      ServerTrigger.event => "..onEvent('*', $body)",
    };
  }

  final routeFunctions = [
    for (final route in twoPaths)
      '''
  // ${route.method} ${route.path}, with or without its last segment.
  Future<RouteResponse> serve${pascal(route.name)}(RouteRequest request) async {
${_handlerBodyOf(route)}
  }
''',
  ].join('\n');
  final cors = function.cors;
  final preflights = <String, String>{};
  if (cors != null) {
    final answered = {
      for (final route in function.routes)
        if (route.method == 'OPTIONS') ...route.pathPatterns,
    };
    for (final route in function.routes) {
      for (final (index, pattern) in route.pathPatterns.indexed) {
        if (answered.contains(pattern)) continue;
        final path = route.optionalParameter != null && index == 0
            ? route.requiredPath
            : route.path;
        preflights.putIfAbsent(pattern, () => pathOf(path));
      }
    }
  }
  return _routerSource(
    function,
    uris: uris,
    events: events,
    cors: cors == null
        ? null
        : (
            handlers: [
              _corsHook,
              for (final path in preflights.values)
                '..options(${literal(path)}, _preflight)',
            ],
            helpers: _corsHelpers(function, cors),
          ),
    eventFunctions: [
      routeFunctions,
      eventFunctions,
    ].where((part) => part.isNotEmpty).join('\n'),
    handlers: [
      ...function.routes.map(handler),
      ...events.map(eventHandler),
      for (final trigger in function.triggers) triggerHandler(trigger),
    ],
    hasEnv: hasEnv,
    readsBody: readsBody,
    readsObjects: readsObjects,
    hasRequiredHeader: hasRequiredHeader,
  );
}

String _handlerBodyOf(RouteSpec route) {
  final arguments = [
    if (route.input != null) 'input: input',
    for (final parameter in route.parameters)
      "$parameter: request.param('$parameter')",
    if (route.optionalParameter case final name?)
      "$name: request.params['$name']",
    for (final header in route.headers)
      if (header.isRequired)
        '${header.parameter}: _header(request, ${literal(header.header)})'
      else
        '${header.parameter}: request.header(${literal(header.header)})',
    for (final parameter in route.query)
      if (parameter.isRequired)
        '${parameter.parameter}: '
            '_queryNeed(query, ${literal(parameter.key)}, '
            '_query${pascal(parameter.type)})'
      else
        [
          '${parameter.parameter}: ',
          '_queryMaybe(query, ${literal(parameter.key)}, ',
          '_query${pascal(parameter.type)})',
          if (parameter.defaultLiteral case final value?) ' ?? $value',
        ].join(),
  ];
  final call = arguments.isEmpty
      ? 'routes.${route.name}(request)'
      : 'routes.${route.name}(request, ${arguments.join(', ')})';
  final status = route.status == null ? '' : ', status: ${route.status}';
  final body = [
    if (route.input case final input?)
      'final input = _read(() => ${_read(input)});',
    if (route.query.isNotEmpty) 'final query = _query(request);',
    if (route.streamed)
      'return _parts($call, (item) => ${_writeItem(route.output!)});'
    else if (route.redirect) ...[
      'final location = await $call;',
      'return RouteResponse.redirect(location.toString()$status);',
    ] else if (route.output case final output?
        when route.statuses.isNotEmpty) ...[
      'final answer = await $call;',
      'if (!const ${route.statuses}.contains(answer.status)) {',
      '  throw StateError(',
      "    '${route.name} answered \${answer.status}, which the spec does '",
      "    'not list: ${route.statuses.join(', ')}.',",
      '  );',
      '}',
      'final output = answer.body;',
      'return RouteResponse.json(${_write(output, 'output')}, $_answerStatus);',
    ] else if (route.output case final output?) ...[
      'final output = await $call;',
      'return RouteResponse.json(${_write(output, 'output')}$status);',
    ] else ...[
      'await $call;',
      'return const RouteResponse.empty();',
    ],
  ];
  return body.join('\n');
}

String _routerSource(
  FunctionSpec function, {
  required Set<String> uris,
  required List<_EventHandler> events,
  required ({List<String> handlers, String helpers})? cors,
  required String eventFunctions,
  required List<String> handlers,
  required bool hasEnv,
  required bool readsBody,
  required bool readsObjects,
  required bool hasRequiredHeader,
}) {
  return '''
${imports(uris)}

${function.triggers.isNotEmpty ? _triggersRouterDoc(function) : '''
/// The router of the function `${function.id}`: each route of the spec${events.isEmpty ? ',' : '\n/// and each row event it takes,'}
/// served by [routes].
///
/// A body that does not read as the route takes it, or a required header
/// that is missing, is answered 400 before [routes] is called.${function.routes.any((route) => route.query.isNotEmpty) ? '\n/// So is a parameter of the query that is missing or does not read.' : ''}'''}${events.isEmpty ? '' : '\n/// So is an event whose row does not read as the model of its table.'}${cors == null ? '' : '\n///\n/// Every answer carries the CORS headers of `cors` of the spec, and an\n/// OPTIONS request to a path of a route is answered 204: the preflight of\n/// a browser.'}
FunctionRouter ${function.buildRouter}(${function.routesClass} routes) {
$eventFunctions${eventFunctions.isEmpty ? '' : '\n'}  final router = FunctionRouter(logRequests: ${function.logsRequests})
${hasEnv && function.triggers.isEmpty ? _checkEnv : ''}
    ${[...?cors?.handlers, ...handlers].join('\n    ')};
  routes.configure(router);
  return router;
}
${cors?.helpers ?? ''}${readsBody ? _readBody : ''}${readsObjects ? _readObject : ''}${hasRequiredHeader ? _readHeader : ''}${_queryHelpers(function)}${function.streams ? _sendParts : ''}''';
}

const _checkEnv = '''
    // A variable that is not set fails every route, not only the routes that
    // read it.
    ..use(
      (next) => (request) {
        routes.envOf(request);
        return next(request);
      },
    )''';

const _readBody = r'''

/// What [read] reads from the body, or a refusal with 400 when the body does
/// not read so.
T _read<T>(T Function() read) {
  try {
    return read();
  } on MapperException catch (error) {
    throw RouteError.badRequest('The body does not read: $error');
  }
}
''';

const _readObject = '''

/// [value] when it is a JSON object, or a refusal with 400.
Map<String, dynamic> _object(Object? value) => value is Map<String, dynamic>
    ? value
    : throw const RouteError.badRequest(
        'The body holds a value that is not an object.',
      );
''';

const _sendParts = '''

/// The answer whose parts are [items], as events with the JSON of each. The
/// last event says that the answer is whole: a connection can close before
/// it as if all were well.
RouteResponse _parts<T>(Stream<T> items, Object? Function(T item) toJson) =>
    RouteResponse.events(
      items.transform(
        StreamTransformer.fromHandlers(
          handleData: (item, sink) =>
              sink.add(ServerEvent(jsonEncode(toJson(item)))),
          handleDone: (sink) => sink
            ..add(ServerEvent('', event: 'end'))
            ..close(),
        ),
      ),
    );
''';

const _readHeader = r'''

/// The header [name] of [request], or a refusal with 400 when it is not
/// there.
String _header(RouteRequest request, String name) =>
    request.header(name) ??
    (throw RouteError.badRequest('The header `$name` is required.'));
''';

/// What reads the parameters of the query of [function], and a reader of
/// each type they have. A refusal names the parameter, never its value.
String _queryHelpers(FunctionSpec function) {
  final parameters = [for (final route in function.routes) ...route.query];
  if (parameters.isEmpty) return '';
  final types = {for (final parameter in parameters) parameter.type};
  return [
    _readQuery,
    if (parameters.any((parameter) => parameter.isRequired)) _needQuery,
    for (final type in types) _queryParsers[type]!,
  ].join();
}

const _readQuery = '''

/// The parameters of the query of [request], or a refusal with 400 when it
/// is not encoded as one.
Map<String, String> _query(RouteRequest request) {
  try {
    return Uri.splitQueryString(request.context.req.queryString);
  } on Object {
    throw const RouteError.badRequest('The query does not read.');
  }
}

T? _queryMaybe<T extends Object>(
  Map<String, String> query,
  String key,
  T Function(String key, String value) parse,
) => switch (query[key]) {
  null => null,
  final value => parse(key, value),
};
''';

const _needQuery = r'''

T _queryNeed<T extends Object>(
  Map<String, String> query,
  String key,
  T Function(String key, String value) parse,
) =>
    _queryMaybe(query, key, parse) ??
    (throw RouteError.badRequest('`$key` is required in the query.'));
''';

/// The functions that read a parameter of the query of each type.
const _queryParsers = {
  'string': '''

String _queryString(String key, String value) => value;
''',
  'int': r'''

int _queryInt(String key, String value) =>
    int.tryParse(value) ??
    (throw RouteError.badRequest('`$key` of the query is not an int.'));
''',
  'double': r'''

double _queryDouble(String key, String value) =>
    switch (double.tryParse(value)) {
      final number? when number.isFinite => number,
      _ => throw RouteError.badRequest(
        '`$key` of the query is not a number.',
      ),
    };
''',
  'bool': r'''

bool _queryBool(String key, String value) => switch (value) {
  'true' => true,
  'false' => false,
  _ => throw RouteError.badRequest(
    '`$key` of the query is not true or false.',
  ),
};
''',
};

String _emitErrors(
  FunctionSpec function,
  String generated, {
  required bool hasModels,
}) {
  final uris = {
    'package:appwrite_functions_router/appwrite_functions_router.dart',
    if (hasModels &&
        function.routes.any(
          (route) => route.errors.any((error) => error.body?.struct != null),
        ))
      '$generated/models/models.dart',
  };
  String constructorOf(RouteSpec route, RouteErrorSpec error) {
    final name = camel(error.name);
    if (dartKeywords.contains(name)) {
      throw GenerationException(
        'Function `${function.id}`, route `${route.name}`: the refusal '
        '`${error.name}` would be the constructor `$name`, a word of Dart. '
        'Name it otherwise.',
        span: error.span,
      );
    }
    final doc = docComment(
      [
        '${error.status}.',
        if (error.doc.isNotEmpty) error.doc,
      ].join(' '),
      indent: 2,
    );
    final type = _errorClass(route);
    return switch (error.body) {
      final body? =>
        '$doc\n  $type.$name(${_type(body)} body)\n'
            '    : super(${error.status}, body: ${_write(body, 'body')});',
      null =>
        '$doc\n  const $type.$name([String? message])\n'
            "    : super(${error.status}, type: '${snake(error.name)}', "
            'message: message);',
    };
  }

  return '''
${imports(uris)}

${[
    for (final route in function.routes)
      if (route.errors.isNotEmpty) '''
/// What `${route.name}` refuses with: throw one of these from its method.
final class ${_errorClass(route)} extends RouteError {
${route.errors.map((error) => constructorOf(route, error)).join('\n\n')}
}''',
  ].join('\n\n')}
''';
}

String _emitEnv(FunctionSpec function) {
  final name = function.envClass;
  String read(EnvVarSpec variable) {
    final parse = '_${variable.type}';
    final key = literal(variable.key);
    return switch (variable) {
      EnvVarSpec(isRequired: true) =>
        '${variable.name}: _need(environment, $key, $parse),',
      EnvVarSpec(defaultValue: final value?) =>
        '${variable.name}: _maybe(environment, $key, $parse) ?? '
            '${scalarLiteral(variable.type, value)},',
      _ => '${variable.name}: _maybe(environment, $key, $parse),',
    };
  }

  String parameter(EnvVarSpec variable) => switch (variable) {
    EnvVarSpec(isRequired: true) => 'required this.${variable.name},',
    EnvVarSpec(defaultValue: final value?) =>
      'this.${variable.name} = ${scalarLiteral(variable.type, value)},',
    _ => 'this.${variable.name},',
  };
  final types = {for (final variable in function.env) variable.type};
  final needs = function.env.any((variable) => variable.isRequired);
  return '''
import 'package:appwrite_functions_router/appwrite_functions_router.dart';

/// The variables of the environment of the function `${function.id}`.
final class $name {
  /// Variables with the given values.
  const $name({
    ${function.env.map(parameter).join('\n')}
  });

  /// Reads the variables from [environment]: `request.context.env` in a
  /// route. A variable set to an empty value is not set.
  ///
  /// Throws [StateError] naming a variable that is required and not set, or
  /// does not read as its type; the message never holds a value.
  factory $name.read(AppwriteEnvironment environment) => $name(
    ${function.env.map(read).join('\n')}
  );

${[
    for (final variable in function.env) '  /// `${variable.key}`.\n  final ${variable.dartType} ${variable.name};',
  ].join('\n\n')}
}
${needs ? _need : ''}
T? _maybe<T extends Object>(
  AppwriteEnvironment environment,
  String key,
  T Function(String key, String value) parse,
) => switch (environment.variable(key)) {
  null => null,
  final value => parse(key, value),
};
${types.map((type) => _parsers[type]).join()}''';
}

/// Reads a variable that must be set.
const _need = r'''

T _need<T extends Object>(
  AppwriteEnvironment environment,
  String key,
  T Function(String key, String value) parse,
) =>
    _maybe(environment, key, parse) ??
    (throw StateError('The variable $key is not set.'));
''';

/// The functions that read a variable of each type.
const _parsers = {
  'string': '''

String _string(String key, String value) => value;
''',
  'int': r'''

int _int(String key, String value) =>
    int.tryParse(value.trim()) ??
    (throw StateError('The variable $key is not an int.'));
''',
  'double': r'''

double _double(String key, String value) =>
    double.tryParse(value.trim()) ??
    (throw StateError('The variable $key is not a number.'));
''',
  'bool': r'''

bool _bool(String key, String value) => switch (value.trim().toLowerCase()) {
  'true' || '1' => true,
  'false' || '0' => false,
  _ => throw StateError('The variable $key is not true or false.'),
};
''',
};

/// The class of the JSON objects of [struct] in a function package.
String _emitStruct(StructIR struct, String generated) {
  final name = struct.name;
  final fields = [
    ...struct.fields.where((field) => field.spec.isRequired),
    ...struct.fields.where((field) => !field.spec.isRequired),
  ];
  final uris = {
    'package:dart_mappable/dart_mappable.dart',
    for (final nested in struct.nested) '$generated/models/${nested.file}.dart',
    for (final field in fields)
      if (field.isEnum) '$generated/models/${snake(field.enumName)}.dart',
  }..remove('$generated/models/${struct.file}.dart');
  String valueType(StructFieldIR field) =>
      field.struct?.name ??
      (field.isEnum ? field.enumName : structScalars[field.spec.type]!);
  String type(StructFieldIR field) => field.spec.isList
      ? 'List<${valueType(field)}>'
      : field.spec.isRequired || field.spec.defaultValue != null
      ? valueType(field)
      : '${valueType(field)}?';
  String parameter(StructFieldIR field) => field.spec.isList
      ? 'this.${field.name} = const [],'
      : field.spec.isRequired
      ? 'required this.${field.name},'
      : switch (field.spec.defaultValue) {
          null => 'this.${field.name},',
          final String value when field.isEnum =>
            'this.${field.name} = '
                '${field.enumName}.${enumConstants(field.spec.values)[value]},',
          final String value => 'this.${field.name} = ${literal(value)},',
          final num value when field.spec.type == 'double' =>
            'this.${field.name} = ${value.toDouble()},',
          final value => 'this.${field.name} = $value,',
        };
  String member(StructFieldIR field) {
    final what = field.spec.isList
        ? 'A key that is not there reads as an empty list.'
        : field.spec.isRequired
        ? 'An object without it does not read.'
        : field.spec.defaultValue != null
        ? 'Reads as its default when the key is not there.'
        : 'Null when the key is not there; left out when null.';
    final key = field.key == field.name
        ? ''
        : '@MappableField(key: ${literal(field.key)})\n';
    return '/// `${field.key}`. $what\n'
        '$key'
        'final ${type(field)} ${field.name};';
  }

  return '''
${imports(uris)}

part '${struct.file}.mapper.dart';

/// An object of the struct `$name` of the spec.
@MappableClass(ignoreNull: true)
class $name with ${name}Mappable {
  /// Creates ${article(name)} [$name].
  const $name(${fields.isEmpty ? '' : '{${fields.map(parameter).join('\n')}}'});

  /// Reads an object from decoded JSON. Throws [MapperException] when it
  /// does not read.
  static const $name Function(Map<String, dynamic>) fromMap =
      ${name}Mapper.fromMap;

  ${fields.map(member).join('\n\n')}
}
''';
}

/// The enum of the field [field] of a struct in a function package. A value
/// it does not list does not read.
String _emitEnum(StructFieldIR field) {
  final constants = enumConstants(field.spec.values);
  return '''
import 'package:dart_mappable/dart_mappable.dart';

part '${snake(field.enumName)}.mapper.dart';

/// The values of the `${field.key}` key of the struct `${field.owner.name}`.
@MappableEnum()
enum ${field.enumName} {
  ${[for (final value in field.spec.values) "/// `$value`\n  @MappableValue(${literal(value)})\n  ${constants[value]}"].join(',\n\n  ')};
}
''';
}

/// The versions of appwrite_functions_router the generated code is written
/// for.
const routerConstraint = '^0.5.0';

String _pubspec(FunctionPackageSpec package, String dependencies) =>
    '''
name: ${package.name}
description: ${jsonEncode(package.description)}
version: 0.1.0
publish_to: none

# Appwrite's Dart runtimes are older than the SDK of the client: the floor is
# the one appwrite_functions_router has.
environment:
  sdk: ^3.8.0

dependencies:
  appwrite_functions_router: $routerConstraint
$dependencies  dart_mappable: ^4.10.0

# The build on the server runs `dart pub get`, which resolves these too, on
# the SDK of the runtime: their floors let it pick versions for Dart 3.8.
dev_dependencies:
  build_runner: ^2.4.0
  dart_mappable_builder: ^4.6.0
  lints: ^6.0.0
  test: ^1.25.0
''';

const _analysisOptions = '''
include: package:lints/recommended.yaml

analyzer:
  exclude:
    - "**/*.mapper.dart"
  language:
    strict-casts: true
    strict-raw-types: true
''';

String _emitClients(
  FunctionSpec function,
  UsedClients used,
  String package,
) {
  final name = function.clientsClass;
  final prefix = camel(function.name);
  final clients = used.clients;
  final retries = clients.any((client) => client.retries);
  final transfers = clients.any((client) => client.transfers);
  final database = used.database;
  final hasTables = database != null;
  final hasCaller = clients.any(
    (client) => client.client == 'ProjectUsersClient',
  );
  final reserved = {
    if (hasTables) ...{'transactions', 'databaseId'},
    if (hasCaller) 'caller',
  };
  final fields = <String, UsedClient>{};
  for (final client in clients) {
    final other = fields[client.field];
    if (reserved.contains(client.field) || other != null) {
      final holds = other == null
          ? 'holds something else'
          : 'holds the client of ${other.what}';
      throw GenerationException(
        'Function `${function.id}`: the client of ${client.what} would be '
        'the field `${client.field}` of $name, which $holds. '
        'Give the table or the bucket another `model` or `plural`, or the '
        'function another `name`.',
        span: function.span,
      );
    }
    fields[client.field] = client;
  }
  // The services of the SDK, in the order of their first client.
  final services = {
    for (final client in clients) ...client.services,
  }.toList();
  String typeOf(String service) => switch (service) {
    'tablesDB' => 'TablesDB',
    final other => '${other[0].toUpperCase()}${other.substring(1)}',
  };
  final scopes = function.scopes
      .map((scope) => 'ProjectKeyScopes.${scope.name}')
      .join(', ');
  final uris = {
    'package:appwrite_functions_router/appwrite_functions_router.dart',
    'package:appwrite_typed_server/appwrite_typed_server.dart',
    'package:dart_appwrite/dart_appwrite.dart',
    'package:dart_appwrite/enums.dart',
    'package:fpdart/fpdart.dart',
    for (final client in clients)
      if (client.path case final path?)
        'package:$package/${path.substring('lib/'.length)}',
    if (hasCaller)
      'package:$package/src/generated/clients/caller_account_client.dart',
  };
  String arguments(UsedClient client) => [
    for (final service in client.services) '$service: _$service,',
    if (client.services.contains('tablesDB')) 'databaseId: databaseId,',
    'observer: _observer,',
    if (client.timeout) 'timeout: _timeout,',
    if (client.transfers) 'transferTimeout: _transferTimeout,',
    if (client.retries) 'retry: _retry,',
  ].join('\n    ');
  return '''
${imports(uris)}

/// The scopes the key of the function `${function.id}` needs for what it
/// uses, and no more: what the operations of `uses` read and write.
const ${prefix}Scopes = [$scopes];

${hasTables ? '''
/// The id of the database of the tables, when the variable
/// `$databaseVariable` of the function does not name another.
const ${prefix}DatabaseId = ${literal(database)};
''' : ''}
/// The clients of what the function `${function.id}` uses: `uses` of its
/// spec, each with the operations it lists.
final class $name {
  ${docComment('The clients over the services of the SDK${hasTables ? ', the clients of the tables in the database [databaseId]' : ''}.', indent: 2)}
  $name({
    ${[for (final service in services) 'required ${typeOf(service)} $service,', if (hasTables) 'required this.databaseId,', if (hasCaller) 'Option<Account> callerAccount = const Option.none(),', 'Option<ClientObserver> observer = const Option.none(),', 'Option<Duration> timeout = const Some(defaultCallTimeout),', if (transfers) 'Option<Duration> transferTimeout = const Option.none(),', if (retries) 'Option<RetryPolicy> retry = const Option.none(),'].join('\n    ')}
  }) : ${[for (final service in services) '_$service = $service', if (hasCaller) '_callerAccount = callerAccount', '_observer = observer', '_timeout = timeout', if (transfers) '_transferTimeout = transferTimeout', if (retries) '_retry = retry'].join(',\n       ')};

  /// The clients of the execution of [request]: with the key Appwrite gave
  /// it, on the server and in the project of its environment${hasTables ? ', in the\n  /// database `$databaseVariable` names, or in [${prefix}DatabaseId]' : ''}.
  ///
  /// [observer] hears every call of the clients. Without one, the calls go
  /// to the log of the execution, and the failed ones to its errors, unless
  /// [logCalls] is false.
  ///
  /// Throws [ServerSetupFailure] when the execution has no key, or the
  /// environment has no endpoint or project of a function.${hasCaller ? '\n  ///\n  /// When a signed-in user called the function, [caller] acts as them with\n  /// the token Appwrite gives the function, or the one the caller sent in\n  /// `authorization: Bearer` through the domain of the function: a call made\n  /// with it fails when the token is not good.' : ''}
  factory $name.forExecution(
    RouteRequest request, {
    Option<ClientObserver> observer = const Option.none(),
    bool logCalls = true,
  }) {
    final context = request.context;
    final server = AppwriteServer.forExecution(
      endpoint: context.env.apiEndpoint,
      project: context.env.projectId,
      apiKey: context.req.headers.apiKey,${hasCaller ? '\n      userJwt: Option.fromNullable(request.callerJwt),' : ''}
    ).fold((failure) => throw failure, (server) => server);
    return $name(
      ${[for (final service in services) '$service: ${typeOf(service)}(server.client),', if (hasCaller) 'callerAccount: server.asUser.map(Account.new),'].join('\n      ')}
      ${hasTables ? "databaseId:\n          context.env.variable('$databaseVariable') ?? ${prefix}DatabaseId," : ''}
      observer: observer.alt(
        () => logCalls
            ? Some(LineObserver(context.log, writeFailure: context.error))
            : const Option.none(),
      ),
    );
  }

  ${[for (final service in services) 'final ${typeOf(service)} _$service;', if (hasCaller) 'final Option<Account> _callerAccount;'].join('\n  ')}
${hasTables ? '''
  /// The id of the database the clients of the tables work in.
  final String databaseId;
''' : ''}
  ${['final Option<ClientObserver> _observer;', 'final Option<Duration> _timeout;', if (transfers) 'final Option<Duration> _transferTimeout;', if (retries) 'final Option<RetryPolicy> _retry;'].join('\n  ')}
${hasTables ? '''
  /// Runs the writes of the clients of the tables as one transaction: their
  /// `operations` with `commit`, their `staged` calls with `run`. With the
  /// same key, observer and time limit as the clients.
  late final TransactionsClient transactions = TransactionsClient(
    tablesDB: _tablesDB,
    observer: _observer,
    timeout: _timeout,
    ${retries ? 'retry: _retry,' : ''}
  );
''' : ''}
${[
    for (final client in clients) '''
  /// The client of ${client.what}.
  late final ${client.client} ${client.field} = ${client.client}(
    ${arguments(client)}
  );''',
  ].join('\n\n')}
${hasCaller ? '''

  /// The account of the user who called the function, acting as them:
  /// `None` when nobody signed in called it.
  late final Option<CallerAccountClient> caller = _callerAccount.map(
    (account) => CallerAccountClient(
      account: account,
      observer: _observer,
      timeout: _timeout,
      ${retries ? 'retry: _retry,' : ''}
    ),
  );''' : ''}
}
''';
}

/// What the package of a function re-exports of fpdart: what the generated
/// code answers with, and the extensions that give `Option`, `Either` and
/// the lists their methods (`getOrElse`, `traverseOption`...). A class of
/// the spec cannot take one of these names.
const _fpdartShown =
    'Either, IO, Left, None, Option, Right, Some, Task, TaskEither, '
    'TaskOption, Unit, unit, '
    'CompositionEitherExtension, CompositionOptionExtension, '
    'FpdartOnIterable, FpdartOnIterableOfIterable, FpdartOnList, FpdartOnMap, '
    'FpdartOnOption, FpdartOnOptionMap, FpdartOnString, '
    'FpdartSequenceIterableEither, FpdartSequenceIterableOption, '
    'FpdartSequenceIterableTask, FpdartSequenceIterableTaskEither, '
    'FpdartSequenceIterableTaskOption, FpdartTraversableIterable';

/// The helpers of the router of [function] for [cors]: the headers every
/// answer carries, and the answer to a preflight.
String _corsHelpers(FunctionSpec function, CorsSpec cors) {
  final methods = {
    for (final route in function.routes) route.method,
    'OPTIONS',
  }.toList()..sort();
  final headers = {
    'content-type',
    // The token of the caller of a route in parts.
    if (function.streams) 'authorization',
    for (final route in function.routes)
      for (final header in route.headers) header.header.toLowerCase(),
    for (final header in cors.headers) header.toLowerCase(),
  }.toList()..sort();
  final allow = [
    "'access-control-allow-methods': ${literal(methods.join(', '))},",
    "'access-control-allow-headers': ${literal(headers.join(', '))},",
    "'access-control-max-age': '86400',",
    // The client reads it to tell an answer of the function from a page of
    // Appwrite.
    if (function.streams)
      "'access-control-expose-headers': 'x-appwrite-execution-id',",
  ].join('\n    ');
  final origin = cors.anyOrigin
      ? "'access-control-allow-origin': '*',"
      : [
          _corsOriginCheck,
          "  'access-control-allow-origin': origin,",
          "'vary': 'origin',",
        ].join('\n    ');
  final origins = cors.anyOrigin
      ? ''
      : '''

/// The origins of the pages that may call the function.
const _corsOrigins = {${cors.origins.map(literal).join(', ')}};''';
  return '''
$origins

/// The CORS headers of the answer to [request].
Map<String, String> _cors(RouteRequest request) => {
    $origin
    $allow
  };

/// The answer to the preflight of a browser: the headers come from
/// [_cors].
RouteResponse _preflight(RouteRequest request) => const RouteResponse.empty();
''';
}

const _corsHook =
    '..beforeSend((request, response) => '
    'response.withHeaders(_cors(request)))';

const _corsOriginCheck =
    "if (request.header('origin') case final origin? "
    'when _corsOrigins.contains(origin))';
