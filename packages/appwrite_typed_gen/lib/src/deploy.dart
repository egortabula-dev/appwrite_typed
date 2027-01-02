// The messages are long sentences split over lines.
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:appwrite_typed_gen/src/deploy/bundle.dart';
import 'package:appwrite_typed_gen/src/environment.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// The id of the function that signs users in with the tokens of the
/// providers the server does not take by itself.
const authFunctionId = 'appwrite-typed-auth';

/// The runtime the function is written for.
const authFunctionRuntime = 'node-22';

/// The file the runtime starts the function from.
const authFunctionEntrypoint = 'src/main.js';

/// What the function may do with its own key: read and create users, and
/// issue the one-time secrets.
const authFunctionScopes = ['users.read', 'users.write'];

/// The variable that holds the version of the deployed code.
const authFunctionVersionVariable = 'APPWRITE_TYPED_VERSION';

/// The variable that holds the `clientId` of [provider].
String clientIdVariable(String provider) =>
    'APPWRITE_TYPED_${provider.toUpperCase()}_CLIENT_ID';

/// The settings of the providers that sign in through the function, taken
/// from every package of [spec]: the name of the provider to its settings.
///
/// Fails when two packages give one provider different settings: there is
/// one function for the project.
Map<String, Map<String, String>> functionProvidersOf(ProjectSpec spec) {
  final providers = <String, Map<String, String>>{};
  for (final package in spec.packages) {
    for (final MapEntry(key: name, value: settings)
        in (package.auth?.functionProviders ?? const {}).entries) {
      final known = providers[name];
      if (known != null && known['clientId'] != settings['clientId']) {
        throw GenerationException(
          '`oauthNative`, `$name`: two packages give different `clientId`. '
          'The project has one function, so it must be the same.',
        );
      }
      providers[name] = settings;
    }
  }
  return providers;
}

/// The variables the function needs for [providers], besides its version.
Map<String, String> authFunctionVariables(
  Map<String, Map<String, String>> providers,
) => {
  for (final MapEntry(key: name, value: settings) in providers.entries)
    clientIdVariable(name): settings['clientId'] ?? '',
};

/// The files of the function, by their path inside it.
///
/// They ship inside this package, under `lib/function`.
Future<Map<String, List<int>>> authFunctionFiles() async {
  final files = <String, List<int>>{};
  for (final path in const ['package.json', authFunctionEntrypoint]) {
    final uri = await Isolate.resolvePackageUri(
      Uri.parse('package:appwrite_typed_gen/function/$path'),
    );
    if (uri == null) {
      throw GenerationException('Cannot find the file $path of the function.');
    }
    files[path] = File.fromUri(uri).readAsBytesSync();
  }
  return files;
}

/// The version of the code in [files]: it changes whenever a file does.
String authFunctionVersion(Map<String, List<int>> files) =>
    bundleVersion(files);

/// A variable of a function on the server.
typedef FunctionVariable = ({String id, String value, bool secret});

/// What `deploy` and `check` need from the server about functions.
abstract interface class FunctionServer {
  /// The function [functionId], or null when there is none.
  Future<Map<String, dynamic>?> function(String functionId);

  /// Creates the function described by [settings].
  Future<void> createFunction(Map<String, dynamic> settings);

  /// Replaces the settings of [functionId] with [settings].
  Future<void> updateFunction(String functionId, Map<String, dynamic> settings);

  /// The variables of [functionId]: the key to the id, the value and
  /// whether it is a secret, whose value the server does not give back.
  Future<Map<String, FunctionVariable>> variables(String functionId);

  /// Sets the variable [key] of [functionId] to [value], as a [secret] or
  /// not. [variableId] is the id of the variable when it exists already.
  Future<void> setVariable(
    String functionId,
    String key,
    String value, {
    String? variableId,
    bool secret = false,
  });

  /// The keys of the variables of the project, which every function gets,
  /// or null when the API key may not read them.
  Future<Set<String>?> projectVariables();

  /// Uploads [code] as a new deployment of [functionId], started from
  /// [entrypoint] and built by [commands], and returns the id of the
  /// deployment. With [activate] the server makes it active once it is
  /// built.
  Future<String> createDeployment(
    String functionId,
    Uint8List code, {
    required String entrypoint,
    String? commands,
    bool activate = true,
  });

  /// The deployment [deploymentId] of [functionId].
  Future<Map<String, dynamic>> deployment(
    String functionId,
    String deploymentId,
  );

  /// Every function of the project, each with its `vars`.
  Future<List<Map<String, dynamic>>> functions();

  /// Deletes [functionId] with its deployments, variables and executions.
  Future<void> deleteFunction(String functionId);

  /// Every deployment of [functionId].
  Future<List<Map<String, dynamic>>> deployments(String functionId);

  /// Makes the built deployment [deploymentId] of [functionId] the one that
  /// runs.
  Future<void> activateDeployment(String functionId, String deploymentId);

  /// The ids of the runtimes the server has turned on.
  Future<Set<String>> runtimes();

  /// The ids of the specifications the server offers for executions, or
  /// [forBuilds].
  Future<Set<String>> specifications({required bool forBuilds});
}

/// The settings of the function as the server takes them.
Map<String, dynamic> _functionSettings() => {
  'name': 'appwrite_typed sign-in',
  'runtime': authFunctionRuntime,
  'execute': ['any'],
  'entrypoint': authFunctionEntrypoint,
  'scopes': authFunctionScopes,
  'timeout': 15,
  'enabled': true,
  'logging': true,
};

/// What differs between the function on the server and what [spec] needs,
/// one line per difference. Empty when [spec] needs no function, or when the
/// function is as it should be.
Future<List<String>> checkAuthFunction(
  ProjectSpec spec,
  FunctionServer server, {
  Map<String, List<int>>? files,
}) async {
  final providers = functionProvidersOf(spec);
  if (providers.isEmpty) return const [];
  final function = await server.function(authFunctionId);
  if (function == null) {
    return [
      'function $authFunctionId: missing, and '
          '${providers.keys.join(', ')} sign in through it',
    ];
  }
  final variables = await server.variables(authFunctionId);
  final version = authFunctionVersion(files ?? await authFunctionFiles());
  final scopes = {...?(function['scopes'] as List<dynamic>?)};
  return [
    if (function['enabled'] == false) 'function $authFunctionId: disabled',
    if ('${function['deploymentId'] ?? function['deployment'] ?? ''}'.isEmpty)
      'function $authFunctionId: has no active deployment',
    if (!scopes.containsAll(authFunctionScopes))
      'function $authFunctionId: scopes ${scopes.join(', ')} → '
          '${authFunctionScopes.join(', ')}',
    if (!{...?(function['execute'] as List<dynamic>?)}.contains('any'))
      'function $authFunctionId: guests may not execute it',
    if (variables[authFunctionVersionVariable]?.value != version)
      'function $authFunctionId: code '
          '${variables[authFunctionVersionVariable]?.value ?? 'unknown'} → '
          '$version',
    for (final MapEntry(:key, :value) in authFunctionVariables(
      providers,
    ).entries)
      if (variables[key]?.value != value)
        'function $authFunctionId: $key '
            '${variables[key]?.value ?? 'unset'} → $value',
  ];
}

/// Creates or updates the function on the server so that it serves the
/// providers of [spec], and waits until its code is built.
///
/// Returns what was done, one line per step. Does nothing when [spec] has no
/// provider that signs in through the function.
Future<List<String>> deployAuthFunction(
  ProjectSpec spec,
  FunctionServer server, {
  Map<String, List<int>>? files,
  Duration poll = const Duration(seconds: 2),
  Duration timeout = const Duration(minutes: 5),
}) async {
  final providers = functionProvidersOf(spec);
  if (providers.isEmpty) {
    return const [
      'Nothing to deploy: no provider of the spec signs in through the '
          'function.',
    ];
  }
  final code = files ?? await authFunctionFiles();
  final version = authFunctionVersion(code);
  final done = <String>[];
  if (await server.function(authFunctionId) == null) {
    await server.createFunction({
      'functionId': authFunctionId,
      ..._functionSettings(),
    });
    done.add('Created the function $authFunctionId');
  } else {
    await server.updateFunction(authFunctionId, _functionSettings());
    done.add('Updated the settings of the function $authFunctionId');
  }
  final existing = await server.variables(authFunctionId);
  for (final MapEntry(:key, :value) in {
    ...authFunctionVariables(providers),
    authFunctionVersionVariable: version,
  }.entries) {
    if (existing[key]?.value == value) continue;
    await server.setVariable(
      authFunctionId,
      key,
      value,
      variableId: existing[key]?.id,
    );
    done.add('Set the variable $key');
  }
  final deploymentId = await server.createDeployment(
    authFunctionId,
    tarGz(code),
    entrypoint: authFunctionEntrypoint,
  );
  final deadline = DateTime.now().add(timeout);
  while (true) {
    final deployment = await server.deployment(authFunctionId, deploymentId);
    final status = '${deployment['status']}';
    if (status == 'ready') break;
    if (status == 'failed') {
      throw GenerationException(
        'The server could not build the function:\n'
        '${deployment['buildLogs'] ?? deployment['logs'] ?? ''}',
      );
    }
    if (DateTime.now().isAfter(deadline)) {
      throw GenerationException(
        'The function is still being built after ${timeout.inMinutes} '
        'minutes: its status is $status.',
      );
    }
    await Future<void>.delayed(poll);
  }
  return done
    ..add('Deployed the code $version for ${providers.keys.join(', ')}');
}

/// [FunctionServer] over the REST API of Appwrite.
class HttpFunctionServer implements FunctionServer {
  /// Creates an [HttpFunctionServer].
  HttpFunctionServer({
    required this.endpoint,
    required this.project,
    required this.apiKey,
  });

  /// The API endpoint, such as `https://example.com/v1`.
  final String endpoint;

  /// The project id.
  final String project;

  /// The API key, with the functions.read and functions.write scopes.
  final String apiKey;

  Future<({int status, Map<String, dynamic> body})> _send(
    String method,
    String path, {
    Map<String, dynamic>? json,
    ({String boundary, List<int> bytes})? multipart,
  }) async {
    final client = HttpClient();
    try {
      final request = await client.openUrl(
        method,
        Uri.parse('${endpoint.replaceAll(RegExp(r'/+$'), '')}$path'),
      );
      request.headers
        ..set('X-Appwrite-Project', project)
        ..set('X-Appwrite-Key', apiKey);
      if (json != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(json));
      }
      if (multipart != null) {
        request
          ..headers.set(
            'Content-Type',
            'multipart/form-data; boundary=${multipart.boundary}',
          )
          ..contentLength = multipart.bytes.length
          ..add(multipart.bytes);
      }
      final response = await request.close();
      final text = await utf8.decodeStream(response);
      return (
        status: response.statusCode,
        body: switch (text.isEmpty ? null : _tryDecode(text)) {
          final Map<String, dynamic> body => body,
          _ => <String, dynamic>{'message': text},
        },
      );
    } on SocketException catch (error) {
      throw GenerationException('Cannot reach $endpoint: ${error.message}');
    } on HandshakeException catch (error) {
      throw GenerationException('Cannot reach $endpoint: ${error.message}');
    } finally {
      client.close();
    }
  }

  static Object? _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  Future<Map<String, dynamic>> _expect(
    Future<({int status, Map<String, dynamic> body})> sent,
    String what, {
    Map<String, dynamic> settings = const {},
  }) async {
    final (:status, :body) = await sent;
    if (status >= 200 && status < 300) return body;
    final scopes = settings['scopes'];
    final hint = switch (status) {
      // Since Appwrite 2.8 a key gives a function only what it holds.
      401
          when scopes is List &&
              scopes.isNotEmpty &&
              '${body['message']}'.contains('cannot grant') =>
        '\nThe API key needs every scope it gives the function: '
            '${scopes.join(', ')}.',
      401 =>
        '\nThe API key needs the functions.read and functions.write scopes.',
      _ => '',
    };
    throw GenerationException(
      '$what: the server answered $status: ${body['message']}$hint',
    );
  }

  @override
  Future<Map<String, dynamic>?> function(String functionId) async {
    final sent = await _send('GET', '/functions/$functionId');
    return sent.status == 404
        ? null
        : _expect(Future.value(sent), 'Reading the function $functionId');
  }

  @override
  Future<void> createFunction(Map<String, dynamic> settings) => _expect(
    _send('POST', '/functions', json: settings),
    'Creating the function',
    settings: settings,
  );

  @override
  Future<void> updateFunction(
    String functionId,
    Map<String, dynamic> settings,
  ) => _expect(
    _send('PUT', '/functions/$functionId', json: settings),
    'Updating the function $functionId',
    settings: settings,
  );

  @override
  Future<Map<String, FunctionVariable>> variables(String functionId) async => {
    for (final variable
        in (await _expect(
                  _send('GET', '/functions/$functionId/variables'),
                  'Reading the variables of $functionId',
                ))['variables']
                as List<dynamic>? ??
            const [])
      if (variable case {r'$id': final String id, 'key': final String key})
        key: (
          id: id,
          value: variable['value'] as String? ?? '',
          secret: variable['secret'] == true,
        ),
  };

  @override
  Future<Set<String>?> projectVariables() async {
    const path = '/project/variables';
    final (:status, body: _) = await _send('GET', path);
    if (status == 401 || status == 403) return null;
    return {
      for (final variable in await _list(
        path,
        'variables',
        'Reading the variables of the project',
      ))
        '${variable['key']}',
    };
  }

  @override
  Future<void> setVariable(
    String functionId,
    String key,
    String value, {
    String? variableId,
    bool secret = false,
  }) => _expect(
    variableId == null
        ? _send(
            'POST',
            '/functions/$functionId/variables',
            json: {
              'variableId': 'unique()',
              'key': key,
              'value': value,
              'secret': secret,
            },
          )
        : _send(
            'PUT',
            '/functions/$functionId/variables/$variableId',
            json: {'key': key, 'value': value, 'secret': secret},
          ),
    'Setting the variable $key',
  );

  @override
  Future<String> createDeployment(
    String functionId,
    Uint8List code, {
    required String entrypoint,
    String? commands,
    bool activate = true,
  }) async {
    const boundary = '----appwrite-typed-gen-boundary';
    String field(String name, String value) =>
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="$name"\r\n\r\n'
        '$value\r\n';
    final body = BytesBuilder()
      ..add(
        utf8.encode(
          '${field('activate', '$activate')}'
          '${field('entrypoint', entrypoint)}'
          '${commands == null ? '' : field('commands', commands)}'
          '--$boundary\r\n'
          'Content-Disposition: form-data; name="code"; '
          'filename="code.tar.gz"\r\n'
          'Content-Type: application/gzip\r\n\r\n',
        ),
      )
      ..add(code)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));
    final created = await _expect(
      _send(
        'POST',
        '/functions/$functionId/deployments',
        multipart: (boundary: boundary, bytes: body.takeBytes()),
      ),
      'Uploading the code of $functionId',
    );
    return '${created[r'$id']}';
  }

  @override
  Future<Map<String, dynamic>> deployment(
    String functionId,
    String deploymentId,
  ) => _expect(
    _send('GET', '/functions/$functionId/deployments/$deploymentId'),
    'Reading the deployment of $functionId',
  );

  /// Every item of the list [key] at [path], page by page.
  Future<List<Map<String, dynamic>>> _list(
    String path,
    String key,
    String what,
  ) async {
    const size = 100;
    final items = <Map<String, dynamic>>[];
    while (true) {
      final queries = [
        {
          'method': 'limit',
          'values': [size],
        },
        if (items.isNotEmpty)
          {
            'method': 'cursorAfter',
            'values': [items.last[r'$id']],
          },
      ];
      final asked = [
        for (final query in queries)
          'queries%5B%5D=${Uri.encodeQueryComponent(jsonEncode(query))}',
      ];
      final page = await _expect(
        _send(
          'GET',
          '$path?${asked.join('&')}',
        ),
        what,
      );
      final listed = [
        ...(page[key] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>(),
      ];
      items.addAll(listed);
      if (listed.length < size) return items;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> functions() =>
      _list('/functions', 'functions', 'Reading the functions');

  @override
  Future<void> deleteFunction(String functionId) => _expect(
    _send('DELETE', '/functions/$functionId'),
    'Deleting the function $functionId',
  );

  @override
  Future<List<Map<String, dynamic>>> deployments(String functionId) => _list(
    '/functions/$functionId/deployments',
    'deployments',
    'Reading the deployments of $functionId',
  );

  @override
  Future<void> activateDeployment(String functionId, String deploymentId) =>
      _expect(
        _send(
          'PATCH',
          '/functions/$functionId/deployment',
          json: {'deploymentId': deploymentId},
        ),
        'Activating the deployment $deploymentId of $functionId',
      );

  @override
  Future<Set<String>> runtimes() async => {
    for (final runtime
        in (await _expect(
                  _send('GET', '/functions/runtimes'),
                  'Reading the runtimes of the server',
                ))['runtimes']
                as List<dynamic>? ??
            const [])
      if (runtime case {r'$id': final String id}) id,
  };

  @override
  Future<Set<String>> specifications({required bool forBuilds}) async => {
    for (final specification
        in (await _expect(
                  _send(
                    'GET',
                    '/functions/specifications'
                        '?type=${forBuilds ? 'builds' : 'runtimes'}',
                  ),
                  'Reading the specifications of the server',
                ))['specifications']
                as List<dynamic>? ??
            const [])
      if (specification case {
        'slug': final String slug,
        'enabled': true,
      })
        slug,
  };
}

/// The [FunctionServer] of the project of [environment].
FunctionServer functionServerFor(ServerEnvironment environment) {
  final server = environment.access(
    purpose: 'reach the functions of the server',
    scopes: 'functions.read and functions.write',
  );
  return HttpFunctionServer(
    endpoint: server.endpoint,
    project: server.project,
    apiKey: server.apiKey,
  );
}
