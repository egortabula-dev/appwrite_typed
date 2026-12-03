import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:appwrite_typed_gen/src/struct_spec.dart';
import 'package:source_span/source_span.dart';

/// A function of the project the application calls: its id on the server
/// and the routes it serves.
///
/// The same description says what the function takes and answers, so it can
/// later give the function its own skeleton as well as the client.
class FunctionSpec {
  /// Creates a [FunctionSpec].
  const FunctionSpec({
    required this.id,
    required this.name,
    required this.routes,
    this.span,
  });

  /// Reads the function [id] of the `functions` section.
  factory FunctionSpec.read(SpecText id, SpecMap yaml, Problems problems) {
    final at = 'Function `$id`';
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$').hasMatch(id.value)) {
      throw GenerationException(
        '$at: `$id` is not the id of a function. An id is up to 36 letters, '
        'digits, dots, hyphens and underscores, and starts with a letter or '
        'a digit.',
        span: id.span,
      );
    }
    yaml.keys(const {'name', 'routes'});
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
    final listed = yaml.need(
      'routes',
      '$at needs `routes`: what the application calls, by the name of the '
          'method of the client.',
    );
    final entries = listed.map('$at, `routes`').entries();
    if (entries.isEmpty) {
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
      final key = '${route.method} ${route.pathPattern}';
      if (calls[key] case final other?) {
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
    return FunctionSpec(
      id: id.value,
      name: name,
      routes: routes,
      span: id.span,
    );
  }

  /// The id of the function on the server.
  final String id;

  /// The name the client is named by: `ReportsFunctionClient` for
  /// `Reports`.
  final String name;

  /// The routes, in the order of the spec.
  final List<RouteSpec> routes;

  /// Where the function is declared in the spec file.
  final SourceSpan? span;

  /// The name of the generated client.
  String get client => '${name}FunctionClient';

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
      'headers', //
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
    if (!path.startsWith('/') || path.contains('?') || path.contains('#')) {
      pathNode!.fail(
        '$at: `path` starts with `/` and holds no query and no fragment.',
      );
    }
    final segments = path.split('/').skip(1).toList();
    final parameters = <String>[];
    for (final segment in segments) {
      if (!segment.contains(r'$')) continue;
      final parameter = segment.substring(1);
      if (!segment.startsWith(r'$') ||
          !RegExp(r'^[a-z][A-Za-z0-9]*$').hasMatch(parameter) ||
          dartKeywords.contains(parameter)) {
        pathNode!.fail(
          '$at: `$segment` is not a parameter of the path. A parameter is a '
          r'whole segment, `$` and a name in lowerCamelCase: '
          r'`/reports/$reportId`.',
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
    final taken = {...parameters, ...reservedParameters};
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
    final isAsync = yaml['async']?.boolean() ?? false;
    final input = switch (yaml['input']) {
      null => null,
      final node => value('$at, `input`', node),
    };
    if (input != null && (method == 'GET' || method == 'HEAD')) {
      yaml['input']!.fail(
        '$at: a `$method` request carries no body, so it takes no `input`.',
      );
    }
    final output = switch (yaml['output']) {
      null => null,
      final node => value('$at, `output`', node),
    };
    final errorsNode = yaml['errors'];
    if (isAsync && (output != null || errorsNode != null)) {
      (yaml['output'] ?? errorsNode)!.fail(
        '$at: an `async` route returns before the function answers, so it '
        'has no `output` and no `errors`.',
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
      span: name.span,
    );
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

  /// Whether the route only starts the function and returns at once.
  final bool isAsync;

  /// Where the route is declared in the spec file.
  final SourceSpan? span;

  /// The parameters of the path, in their order.
  List<String> get parameters => [
    for (final segment in path.split('/'))
      if (segment.startsWith(r'$')) segment.substring(1),
  ];

  /// The path with its parameters standing as `{}`: two routes with the
  /// same pattern cannot be told apart.
  String get pathPattern => path
      .split('/')
      .map((segment) => segment.startsWith(r'$') ? '{}' : segment)
      .join('/');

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
