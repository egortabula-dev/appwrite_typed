import 'package:appwrite_typed_gen/src/emit/failure_kinds.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/observe.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// The files of the client of the function [function], path to source.
///
/// The client has a method per route, and each route a sealed family of its
/// failures: the refusals the spec names, and what any execution can meet.
/// The running of the function and the reading of an execution are the
/// runtime package's.
///
/// For a package with `target: server` when [server]: the client then
/// reads every execution, whoever started it, and deletes them.
///
/// A client inside a function knows no domain of another, so there
/// [streams] is false and the routes that answer in parts are left out.
Map<String, String> emitFunction(
  FunctionSpec function,
  String package, {
  bool server = false,
  bool streams = true,
}) => {
  for (final route in _routesOf(function, streams: streams))
    'lib/src/exceptions/${snake(route.name)}_exception.dart': _emitFamily(
      function,
      route,
      package,
    ),
  'lib/src/${snake(function.client)}.dart': observe(
    _emitClient(
      function,
      package,
      server: server,
      routes: _routesOf(function, streams: streams),
    ),
    clients: {
      function.client: ObservedTarget(
        kind: 'function',
        id: function.id,
        defaultTimeout: 'defaultExecutionTimeout',
      ),
    },
    publicNamed: server,
  ),
};

List<RouteSpec> _routesOf(FunctionSpec function, {required bool streams}) => [
  for (final route in function.routes)
    if (streams || !route.streamed) route,
];

/// The names of the classes the family of [route] declares.
List<String> familyNames(RouteSpec route) {
  final family = pascal(route.name);
  return [
    '${family}Exception',
    for (final variant in _Variant.of(route)) '$family${variant.name}',
    if (route.hasOutcome) ...[
      '${family}Outcome',
      '${family}OutcomeException',
      for (final variant in _Variant.ofOutcome(route))
        '${family}Outcome${variant.name}',
    ],
  ];
}

/// The Dart type of what a route takes or answers.
String dartType(JsonSpec value) {
  final element = structScalars[value.type] ?? value.type;
  return value.isList ? 'List<$element>' : element;
}

/// The Dart that reads [value] from the decoded JSON `json`.
String _decode(JsonSpec value) => switch (value) {
  JsonSpec(isList: false, struct: _?, :final type) =>
    '$type.fromMap(json! as Map<String, dynamic>)',
  JsonSpec(isList: true, struct: final struct?) =>
    '[for (final item in json! as List<Object?>) '
        '$struct.fromMap(item! as Map<String, dynamic>)]',
  // Plain values are read the way the values of a struct are: "42" where a
  // number is expected reads as 42.
  _ => 'MapperContainer.globals.fromValue<${dartType(value)}>(json)',
};

/// The Dart that turns [value], held by the variable `input`, into what
/// `jsonEncode` takes.
String _encode(JsonSpec value) => switch (value) {
  JsonSpec(isList: false) => 'input.toMap()',
  JsonSpec(isList: true, struct: _?) =>
    '[for (final item in input) item.toMap()]',
  _ => 'input',
};

/// The Dart string of the path of [route], with its parameters put in.
String _path(RouteSpec route) {
  final optional = switch (route.optionalParameter) {
    null => '',
    final name =>
      "\${switch ($name) {Some(:final value) => '/\${Uri.encodeComponent(value)}', None() => ''}}",
  };
  final path = route.optionalParameter == null
      ? route.path
      : route.path.substring(0, route.path.lastIndexOf('/'));
  if (path.isEmpty) return "'$optional'";
  final segments = [
    for (final segment in path.split('/'))
      if (segment.startsWith(r'$'))
        '\${Uri.encodeComponent(${segment.substring(1)})}'
      else
        segment
            .replaceAll(r'\', r'\\')
            .replaceAll("'", r"\'")
            .replaceAll(r'$', r'\$'),
  ];
  return "'${segments.join('/')}$optional'";
}

/// What a route is called by in the docs: `POST /reports`.
String _call(RouteSpec route) => '`${route.method} ${route.path}`';

/// One variant of the family of a route.
final class _Variant {
  const _Variant(
    this.name, {
    required this.doc,
    this.fields = const [],
    this.interface,
    this.status,
    this.body,
  });

  /// The variants of the family of [route]: what the spec names first, then
  /// what every route has.
  static List<_Variant> of(RouteSpec route) {
    final decodes =
        route.output != null || route.errors.any((e) => e.body != null);
    final brokeOff = route.streamed ? ', or its answer broke off' : '';
    final lost = route.streamed ? ', or the connection was lost' : '';
    return [
      // The refusals of a run nobody waits for are told by its outcome.
      if (!route.isAsync) ..._refusals(route),
      const _Variant(
        'NoConnection',
        doc:
            'The server could not be reached: no network, a refused or '
            'broken connection, or one that was not made in time. Nothing '
            'says whether the request got through.',
        interface: 'NoConnectionFailure',
      ),
      const _Variant(
        'TimedOut',
        doc:
            'No answer came in time: within the limit of the client, or in '
            'the 30 seconds the server waits for a function. The request '
            'has most likely reached the server: the function may have run.',
        interface: 'TimedOutFailure',
      ),
      const _Variant(
        'Unavailable',
        doc:
            'The function is not there to run: there is no such function on '
            'the server, it is turned off, or it has no build ready, as '
            'while it is being deployed.',
      ),
      const _Variant(
        'Forbidden',
        doc:
            'The user may not run the function: the roles that may execute '
            'it do not include the user, or a guest.',
        interface: 'ForbiddenFailure',
      ),
      const _Variant(
        'RateLimited',
        doc: 'Too many requests: the rate limit of the endpoint is exceeded.',
        interface: 'RateLimitedFailure',
      ),
      const _Variant(
        'Rejected',
        doc:
            'The server refused the request as malformed, before the '
            'function saw it.',
        fields: [
          (
            type: 'Option<String>',
            name: 'message',
            doc: 'The reason reported by the server.',
          ),
        ],
      ),
      const _Variant(
        'ServerError',
        doc:
            'The server answered that it failed: a status code of 500 or '
            'above, other than 501. The fault is not in the request.',
        interface: 'ServerErrorFailure',
        fields: [(type: 'int', name: 'statusCode', doc: null)],
      ),
      if (!route.isAsync) ...[
        _Variant(
          'DidNotFinish',
          doc:
              'The function did not answer$brokeOff: it threw, or it ran out '
              'of its time$lost. What went wrong is in the logs of the '
              'execution, which '
              'only the console and a server key see.',
          fields: const [
            (
              type: 'ExecutionId',
              name: 'executionId',
              doc: 'The execution, to find in the console.',
            ),
          ],
        ),
        const _Variant(
          'UnknownStatus',
          doc:
              'The function answered with a status the spec does not name: '
              'neither a success nor one of the refusals of the route. A '
              '404 of `appwrite_functions_router` for a path it has no route '
              'for comes here too, whatever the spec says of 404: the '
              'deployed function does not have the route.',
          fields: [
            (
              type: 'int',
              name: 'statusCode',
              doc: 'The status of the answer.',
            ),
            (
              type: 'String',
              name: 'body',
              doc:
                  'The body of the answer as it came. It may hold personal '
                  'data: do not write it to a log as it is.',
            ),
          ],
        ),
        if (decodes)
          const _Variant(
            'Malformed',
            doc:
                'The answer did not read as the spec describes it: the '
                'function and this build disagree.',
            interface: 'MalformedFailure',
            fields: [(type: 'MappingFailure', name: 'failure', doc: null)],
          ),
      ],
      const _Variant(
        'Unexpected',
        doc: 'Anything else.',
        interface: 'UnexpectedFailure',
        fields: [
          (type: 'Object', name: 'error', doc: 'The original error object.'),
          (
            type: 'StackTrace',
            name: 'stackTrace',
            doc: 'The stack trace of the error.',
          ),
        ],
      ),
    ];
  }

  /// The refusals the spec names.
  static List<_Variant> _refusals(RouteSpec route) => [
    for (final error in route.errors)
      _Variant(
        error.name,
        doc: error.doc.isNotEmpty
            ? error.doc
            : 'The function refused with the status ${error.status}.',
        status: error.status,
        body: error.body,
        fields: [
          if (error.body case final body?)
            (
              type: dartType(body),
              name: 'body',
              doc: 'What the function answered with.',
            ),
        ],
      ),
  ];

  /// The variants of how a run of [route], which the caller did not wait
  /// for, has failed.
  static List<_Variant> ofOutcome(RouteSpec route) => [
    ..._refusals(route),
    const _Variant(
      'DidNotFinish',
      doc:
          'The function threw, ran out of its time, or answered 500, which '
          'the server keeps alike. What went wrong is in the logs of the '
          'execution, which only the console and a server key see.',
      fields: [
        (
          type: 'ExecutionId',
          name: 'executionId',
          doc: 'The execution, to find in the console.',
        ),
      ],
    ),
    const _Variant(
      'UnknownStatus',
      doc:
          'The function answered with a status the spec does not name: '
          'neither a success nor one of the refusals of the route.',
      fields: [
        (type: 'int', name: 'statusCode', doc: 'The status of the answer.'),
      ],
    ),
  ];

  final String name;
  final String doc;
  final List<({String type, String name, String? doc})> fields;
  final String? interface;
  final int? status;
  final JsonSpec? body;

  /// The `FailureKind` of the variant: a refusal the spec names has that of
  /// its status.
  String get kind => switch (status) {
    final status? => kindOfStatus(status),
    null => kindOfVariant[name]!,
  };

  String emit(String family) {
    final type = '$family$name';
    final interface = this.interface ?? interfaceOfKind(kind);
    final interfaceFields = interface == null
        ? const <String>{}
        : {'statusCode', 'failure', 'error', 'stackTrace'};
    final declared = [
      for (final field in fields)
        [
          if (field.doc case final doc?) docComment(doc, indent: 2),
          if (interfaceFields.contains(field.name)) '@override',
          'final ${field.type} ${field.name};',
        ].join('\n'),
    ].join('\n\n');
    // Only what is safe in a log is written: no body, no message of an
    // error, which can quote a value.
    final shown = [
      for (final field in fields)
        if (field.name == 'statusCode')
          r'statusCode: $statusCode'
        else if (field.name == 'executionId')
          r'executionId: ${executionId.value}'
        else if (field.name == 'message')
          r'message: $message'
        else if (field.name == 'failure')
          r'failure: $failure'
        else if (field.name == 'error')
          r'error: $error',
    ].join(', ');
    final parameters = fields.map((field) => 'this.${field.name}').join(', ');
    return '''
${docComment(doc)}
final class $type extends ${family}Exception${interface == null ? '' : ' implements $interface'} {
  /// Creates ${article(type)} [$type].
  const $type($parameters);
${declared.isEmpty ? '' : '\n$declared\n'}
  @override
  String toString() => '$type($shown)';
}
''';
  }
}

String _emitFamily(FunctionSpec function, RouteSpec route, String package) {
  final family = pascal(route.name);
  final variants = _Variant.of(route);
  final decodesPlain = [
    ?route.output,
    for (final error in route.errors) ?error.body,
  ].any((value) => value.struct == null);
  final usesStructs = [
    ?route.output,
    for (final error in route.errors) ?error.body,
  ].any((value) => value.struct != null);
  final output = route.redirect
      ? 'Uri'
      : route.output == null
      ? 'Unit'
      : dartType(route.output!);

  String decoder(String name, JsonSpec value) =>
      '  static ${dartType(value)} $name(Object? json) => ${_decode(value)};';

  final success = switch (route.output) {
    null => 'const Right(unit)',
    // Not the stream the route answers with: the function is another one.
    _ when route.streamed =>
      'Left(${family}UnknownStatus(response.statusCode, response.body))',
    _ => 'response.decode(_output).mapLeft(${family}Malformed.new)',
  };
  final refusals = [
    for (final error in route.errors)
      switch (error.body) {
        null =>
          'FunctionResponse(statusCode: ${error.status}) => '
              'const Left($family${error.name}()),',
        _ => [
          'FunctionResponse(statusCode: ${error.status}) => Left(',
          'response.decode(_${camel(error.name)})',
          '.match<${family}Exception>(',
          '${family}Malformed.new, $family${error.name}.new,),),',
        ].join(),
      },
  ];
  // Only a route that names 404 could take the refusal of the router for
  // its own; without it, a 404 is an unknown status anyway.
  final routeMissing = route.errors.any((error) => error.status == 404)
      ? [
          'FunctionResponse(routeNotFound: true) => Left(',
          '      ${family}UnknownStatus(response.statusCode, response.body),',
          '    ),',
          '    ',
        ].join('\n')
      : '';
  // A redirect is read from where it sends the caller; one without a
  // `location` is a status the client cannot read.
  final successCase = route.redirect
      ? 'FunctionResponse(statusCode: >= 300 && < 400, :final location?) => '
            'Right(location)'
      : 'FunctionResponse(statusCode: >= 200 && < 300) => $success';
  final fromPart = !route.streamed
      ? ''
      : '''

  /// Reads one part of the answer of the function: an item, or why there are
  /// no more.
  static Either<${family}Exception, $output> fromPart(FunctionPart part) =>
      switch (part) {
        final FunctionItem item =>
          item.decode(_output).mapLeft(${family}Malformed.new),
        FunctionAnswered(:final response) => fromResponse(response),
        FunctionBrokeOff(:final executionId) => Left(
          ${family}DidNotFinish(executionId),
        ),
        FunctionNotAsked(:final failure) => Left(fromFailure(failure)),
      };
''';
  final fromResponse = route.isAsync
      ? ''
      : '''
$fromPart
  /// Reads the answer of the function: what it returned, or the refusal its
  /// status stands for.
  static Either<${family}Exception, $output> fromResponse(
    FunctionResponse response,
  ) => switch (response) {
    FunctionResponse(finished: false) => Left(
      ${family}DidNotFinish(response.executionId),
    ),
    $routeMissing$successCase,
    ${refusals.join('\n    ')}
    FunctionResponse(:final statusCode) => Left(
      ${family}UnknownStatus(statusCode, response.body),
    ),
  };

${[if (route.output case final value?) decoder('_output', value), for (final error in route.errors)
          if (error.body case final body?) decoder('_${camel(error.name)}', body)].join('\n')}''';

  return '''
${imports([
    'package:appwrite_typed/appwrite_typed.dart',
    'package:fpdart/fpdart.dart',
    if (decodesPlain) 'package:dart_mappable/dart_mappable.dart',
    if (usesStructs) 'package:$package/src/models/models.dart',
  ])}

/// The ways `${route.name}`, ${_call(route)} of the function `${function.id}`,
/// can fail.
sealed class ${family}Exception implements ClientFailure {
  const ${family}Exception();

  /// What [failure], which kept the function from being asked, is for this
  /// route.
  static ${family}Exception fromFailure(ExecutionFailure failure) =>
      switch (failure) {
        ExecutionNoConnection() => const ${family}NoConnection(),
        ExecutionTimedOut() => const ${family}TimedOut(),
        ExecutionUnavailable() => const ${family}Unavailable(),
        ExecutionForbidden() => const ${family}Forbidden(),
        ExecutionRateLimited() => const ${family}RateLimited(),
        ExecutionRejected(:final message) => ${family}Rejected(message),
        ExecutionServerError(:final statusCode) =>
          ${family}ServerError(statusCode),
        ExecutionUnexpected(:final error, :final stackTrace) =>
          ${family}Unexpected(error, stackTrace),
      };$fromResponse

${failureMembers({for (final variant in variants) '$family${variant.name}': variant.kind}, writes: true)}
}

${[for (final variant in variants) variant.emit(family)].join('\n')}${route.hasOutcome ? _emitOutcome(function, route) : ''}''';
}

/// The family of how a run of [route], started without waiting, has ended.
String _emitOutcome(FunctionSpec function, RouteSpec route) {
  final family = '${pascal(route.name)}Outcome';
  final variants = _Variant.ofOutcome(route);
  return '''

/// How a run of `${route.name}`, ${_call(route)} of the function
/// `${function.id}`, has ended.
typedef $family = AsyncOutcome<${family}Exception>;

/// The ways a run of `${route.name}` can fail after it has started.
sealed class ${family}Exception implements ClientFailure {
  const ${family}Exception();

  /// How [execution] has ended, or `None` when it is a run of another route:
  /// for an execution of a list, or of an event of `watchExecution`.
  static Option<$family> outcomeOf(FunctionExecution execution) {
    final isOfRoute =
        isPathOfRoute(execution.path, ${literal(route.path)}) &&
        execution.method.match(
          () => true,
          (method) => method.value == ${literal(route.method)},
        );
    if (!isOfRoute) return const Option.none();
    return Option.of(switch (execution) {
      FunctionExecution(
        state: final state &&
            (ExecutionState.waiting ||
                ExecutionState.processing ||
                ExecutionState.scheduled),
      ) =>
        AsyncPending(state),
      FunctionExecution(statusCode: Some(value: >= 200 && < 300)) =>
        const AsyncSucceeded(),
      ${[for (final error in route.errors) 'FunctionExecution(statusCode: Some(value: ${error.status})) => const AsyncFailed($family${error.name}()),'].join('\n      ')}
      FunctionExecution(statusCode: Some(value: final status)) when status != 500 =>
        AsyncFailed(${family}UnknownStatus(status)),
      FunctionExecution(:final id) => AsyncFailed(${family}DidNotFinish(id)),
    });
  }

${failureMembers({for (final variant in variants) '$family${variant.name}': variant.kind}, writes: true)}
}

${[for (final variant in variants) variant.emit(family)].join('\n')}''';
}

String _emitClient(
  FunctionSpec function,
  String package, {
  required bool server,
  required List<RouteSpec> routes,
}) {
  final streams = routes.any((route) => route.streamed);
  final domainDoc = streams
      ? '\n  ///\n  /// The routes that answer in parts are called through `domain`, '
            'the domain\n  /// of the function: the executions API gives no '
            'answer in parts.'
      : '';
  // Dart 3.8, which the packages of the server keep to, has no private
  // named parameters.
  final (domainParameter, domainInitializer) = switch ((streams, server)) {
    (false, _) => ('', ''),
    (true, false) => (', required this._domain', ''),
    (true, true) => (', required FunctionDomain domain', ', _domain = domain'),
  };
  final domainField = streams ? '\n  final FunctionDomain _domain;\n' : '';
  final hasInput = routes.any((route) => route.input != null);
  final usesStructs = routes
      .expand((route) => [?route.input, ?route.output])
      .any((value) => value.struct != null);
  final pageDoc = server
      ? '''
  /// Reads a page of the executions of the function, whoever started them,
  /// matching every filter in [where]: `ExecutionFields` names what they
  /// can be filtered and sorted by.'''
      : '''
  /// Reads a page of the executions of the function the user started,
  /// matching every filter in [where]: `ExecutionFields` names what they
  /// can be filtered and sorted by.''';
  final methods = [
    for (final route in routes) ...[
      _emitMethod(function, route),
      if (route.hasOutcome) _emitOutcomeMethod(route),
    ],
    '''
  /// Reads the execution [executionId] of the function: whether it has run
  /// and the status the function answered with. The answer itself is not
  /// kept by the server.
  ///
  /// ${server ? 'The key sees every execution, whoever started it.' : 'An execution is seen by the user who started it.'}
  TaskEither<GetExecutionException, FunctionExecution> getExecution({
    required ExecutionId executionId,
  }) => _executions.get(executionId);''',
    '''
$pageDoc
  TaskEither<GetExecutionsException, PartialList<FunctionExecution>>
  getExecutions({
    List<Filter<FunctionExecution>> where = const [],
    List<Sort<FunctionExecution>> orderBy = const [],
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<ExecutionId> cursorAfter = const Option.none(),
    Option<ExecutionId> cursorBefore = const Option.none(),
    bool countTotal = true,
  }) => _executions.list(
    where: where,
    orderBy: orderBy,
    limit: limit,
    offset: offset,
    cursorAfter: cursorAfter,
    cursorBefore: cursorBefore,
    countTotal: countTotal,
  );''',
    if (!server) ...[
      '''
  /// Watches the executions of the function the user started: emits an
  /// event every time one is created, moves on or is deleted.
  ///
  /// The subscription opens when the stream is listened to and closes when
  /// the listener cancels. Failures arrive as values: the stream itself
  /// never emits an error. When the connection is lost the stream gives
  /// [WatchNoConnection] and goes on; once it is back it gives
  /// [ExecutionEventsMissed]: read the executions again.
  Stream<ExecutionEventResult> watchExecutions({
    required Realtime realtime,
  }) => _executions.watch(realtime: realtime);''',
      '''
  /// Watches the execution [executionId]: emits an event every time it moves
  /// on, up to its end, so a call made with `async` can be followed without
  /// asking again and again.
  ///
  /// When the connection is lost the stream gives [WatchNoConnection] and
  /// goes on; once it is back it gives [ExecutionEventsMissed]: read the
  /// execution again with [getExecution], as it may have ended meanwhile.
  /// See [watchExecutions].
  Stream<ExecutionEventResult> watchExecution({
    required Realtime realtime,
    required ExecutionId executionId,
  }) => _executions.watch(
    realtime: realtime,
    executionId: Option.of(executionId),
  );''',
    ],
    if (server)
      '''
  /// Deletes the execution [executionId] of the function, with what the
  /// server keeps of it: its state, status code and logs.
  TaskEither<DeleteExecutionException, Unit> deleteExecution({
    required ExecutionId executionId,
  }) => _executions.delete(executionId);''',
  ];
  return '''
${imports([
    if (hasInput) 'dart:convert',
    'package:appwrite/appwrite.dart',
    // `dart_appwrite.dart` does not export the enums, as `appwrite.dart`
    // does.
    if (server && routes.any((route) => !route.streamed)) 'package:appwrite/enums.dart',
    'package:appwrite_typed/appwrite_typed.dart',
    'package:fpdart/fpdart.dart',
    // A function that only takes row events has no route to fail.
    if (routes.isNotEmpty) 'package:$package/src/exceptions/exceptions.dart',
    if (usesStructs) 'package:$package/src/models/models.dart',
  ])}

/// Client for the function `${function.id}` of the project: a method for each
/// route the spec gives it.
///
/// What a route takes and answers is what the spec says. The server checks
/// none of it: when the function and the spec disagree, it shows in the
/// answers, as `Malformed` and `UnknownStatus`.
class ${function.client} {
  /// Creates ${article(function.client)} [${function.client}].$domainDoc
  ${function.client}({required Functions functions$domainParameter})
    : _executions = FunctionExecutions(
        functions,
        functionId: ${literal(function.id)},
      )$domainInitializer;

  final FunctionExecutions _executions;
$domainField
${methods.join('\n\n')}
}
''';
}

String _emitMethod(FunctionSpec function, RouteSpec route) {
  final family = '${pascal(route.name)}Exception';
  final parameters = [
    for (final parameter in route.parameters) 'required String $parameter,',
    if (route.optionalParameter case final name?)
      'Option<String> $name = const Option.none(),',
    if (route.input case final input?) 'required ${dartType(input)} input,',
    if (route.rawInput) ...[
      'required String input,',
      'required String ${RouteSpec.rawContentType},',
    ],
    for (final header in route.headers)
      if (header.isRequired)
        'required String ${header.parameter},'
      else
        'Option<String> ${header.parameter} = const Option.none(),',
    for (final QueryParamSpec(
          :parameter,
          :dartType,
          :defaultLiteral,
          :isRequired,
        )
        in route.query)
      if (isRequired)
        'required $dartType $parameter,'
      else if (defaultLiteral != null)
        '$dartType $parameter = $defaultLiteral,'
      else
        'Option<$dartType> $parameter = const Option.none(),',
    if (route.isAsync) 'Option<DateTime> at = const Option.none(),',
  ];
  final headers = [
    if (route.rawInput) "'content-type': ${RouteSpec.rawContentType},",
    for (final header in route.headers)
      if (header.isRequired)
        '${literal(header.header)}: ${header.parameter},'
      else
        [
          'if (${header.parameter} case Some(:final value))',
          ' ${literal(header.header)}: value,',
        ].join(),
  ];
  String asText(QueryParamSpec parameter, String value) =>
      parameter.type == 'string' ? value : "'\$$value'";
  final query = [
    for (final parameter in route.query)
      if (parameter.isRequired || parameter.defaultValue != null)
        "'${parameter.key}': ${asText(parameter, parameter.parameter)},"
      else
        [
          'if (${parameter.parameter} case Some(:final value))',
          " '${parameter.key}': ${asText(parameter, 'value')},",
        ].join(),
  ];
  final path = query.isEmpty
      ? _path(route)
      : 'pathWithQuery(${_path(route)}, {${query.join(' ')}})';
  final arguments = [
    if (route.streamed)
      'method: ${literal(route.method)}'
    else
      'method: ExecutionMethod.${_sdkMethod(route.method)}',
    'path: $path',
    if (route.input case final input?)
      'body: Some(jsonEncode(${_encode(input)}))',
    if (route.rawInput) 'body: Some(input)',
    if (headers.isNotEmpty) 'headers: {${headers.join(' ')}}',
    if (route.isAsync) 'at: at',
    if (route.streamed) 'timeout: _timeout',
  ].join(', ');
  final doc = route.doc.isNotEmpty
      ? route.doc
      : route.isAsync
      ? 'Starts ${_call(route)} of the function `${function.id}` and returns '
            'at once, with the id of the execution.'
      : route.streamed
      ? 'Calls ${_call(route)} of the function `${function.id}` and reads its '
            'answer in parts.'
      : 'Calls ${_call(route)} of the function `${function.id}` and waits '
            'for its answer.';
  const asyncNote =
      'With [at], the function runs once at that time, rounded up to a '
      'whole minute, at least a minute from now. Nothing the function '
      'answers comes back; [getExecution] reads whether it has run.';
  final sent = [
    for (final header in route.headers)
      '`${header.header}` from [${header.parameter}]',
  ];
  final queried = [
    for (final parameter in route.query)
      '`${parameter.key}` from [${parameter.parameter}]',
  ];
  final queryNote = queried.isEmpty
      ? null
      : 'Puts ${queried.join(', ')} in the query.';
  final headerNote = sent.isEmpty ? null : 'Sends ${sent.join(', ')}.';
  const redirectNote =
      'The function answers with a redirect: this is where it sends the '
      'caller, read from `location`.';
  const rawNote =
      'Sends [input] as the body as it is, with [contentType] as its '
      '`content-type`.';
  const streamNote =
      'Asks the function when the stream is listened to, through its domain, '
      'and gives each part of the answer as it comes. The stream ends when '
      'the function has said all; after a failure it ends too, and it never '
      'emits an error. Cancelling it closes the connection.';
  final notes = [
    if (route.streamed) streamNote,
    if (route.rawInput) rawNote,
    ?headerNote,
    ?queryNote,
    if (route.isAsync) asyncNote,
    if (route.redirect) redirectNote,
  ];
  final signature = parameters.isEmpty ? '()' : '({${parameters.join(' ')}})';
  final body = route.isAsync
      ? '_executions.start($arguments).mapLeft($family.fromFailure)'
      : '_executions.call($arguments).mapLeft($family.fromFailure)'
            '.chainEither($family.fromResponse)';
  final returns = route.isAsync
      ? 'ExecutionId'
      : route.redirect
      ? 'Uri'
      : route.output == null
      ? 'Unit'
      : dartType(route.output!);
  final result = route.streamed
      ? 'Stream<Either<$family, $returns>> ${route.name}$signature => '
            '_domain.call($arguments).map($family.fromPart)'
      : 'TaskEither<$family, $returns> ${route.name}$signature => $body';
  return '''
${docComment([doc, ...notes].join('\n\n'), indent: 2).split('\n').map((line) => '  $line').join('\n')}
  $result;''';
}

/// The method that reads how a run of [route], an `async` one, has ended.
String _emitOutcomeMethod(RouteSpec route) {
  final family = '${pascal(route.name)}Outcome';
  final doc =
      'Reads how the run [executionId] of [${route.name}] has ended: whether '
      'it goes on, has succeeded, or was refused. An execution of another '
      'route is [GetExecutionNotFound].\n\n'
      'For an execution read already, of a list or of an event, use '
      '[${family}Exception.outcomeOf].';
  return '''
${docComment(doc, indent: 2).split('\n').map((line) => '  $line').join('\n')}
  TaskEither<GetExecutionException, $family> ${route.outcomeMethod}({
    required ExecutionId executionId,
  }) => _executions.get(executionId).flatMap(
    (execution) => TaskEither.fromOption(
      ${family}Exception.outcomeOf(execution),
      GetExecutionNotFound.new,
    ),
  );''';
}

/// The name of the value of `ExecutionMethod` of the SDK for [method]:
/// `pOST` for `POST`.
String _sdkMethod(String method) =>
    '${method[0].toLowerCase()}${method.substring(1)}';
