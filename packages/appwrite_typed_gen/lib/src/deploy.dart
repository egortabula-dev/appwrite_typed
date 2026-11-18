// The messages are long sentences split over lines.
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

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
String authFunctionVersion(Map<String, List<int>> files) {
  // FNV-1a over the paths and the contents, in a fixed order.
  var hash = 0x811c9dc5;
  void add(int byte) => hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  for (final path in files.keys.toList()..sort()) {
    utf8.encode(path).forEach(add);
    add(0);
    files[path]!.forEach(add);
    add(0);
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

/// Packs [files] into the gzipped tar archive the server takes as the code
/// of a deployment.
Uint8List tarGz(Map<String, List<int>> files) {
  final tar = BytesBuilder();
  for (final MapEntry(key: path, value: content) in files.entries) {
    final header = Uint8List(512);
    void put(int offset, String text) =>
        header.setAll(offset, ascii.encode(text));
    String octal(int value, int width) =>
        value.toRadixString(8).padLeft(width - 1, '0');
    put(0, path);
    put(100, '${octal(420, 8)}\x00');
    put(108, '${octal(0, 8)}\x00');
    put(116, '${octal(0, 8)}\x00');
    put(124, '${octal(content.length, 12)}\x00');
    put(136, '${octal(0, 12)}\x00');
    put(148, '        ');
    put(156, '0');
    put(257, 'ustar\x0000');
    final sum = header.fold(0, (total, byte) => total + byte);
    put(148, '${octal(sum, 7)}\x00 ');
    tar
      ..add(header)
      ..add(content)
      ..add(Uint8List((512 - content.length % 512) % 512));
  }
  tar.add(Uint8List(1024));
  return Uint8List.fromList(gzip.encode(tar.takeBytes()));
}

/// What `deploy` and `check` need from the server about functions.
abstract interface class FunctionServer {
  /// The function [functionId], or null when there is none.
  Future<Map<String, dynamic>?> function(String functionId);

  /// Creates the function described by [settings].
  Future<void> createFunction(Map<String, dynamic> settings);

  /// Replaces the settings of [functionId] with [settings].
  Future<void> updateFunction(String functionId, Map<String, dynamic> settings);

  /// The variables of [functionId]: the key to the id and the value.
  Future<Map<String, ({String id, String value})>> variables(
    String functionId,
  );

  /// Sets the variable [key] of [functionId] to [value]. [variableId] is the
  /// id of the variable when it exists already.
  Future<void> setVariable(
    String functionId,
    String key,
    String value, {
    String? variableId,
  });

  /// Uploads [code] as the new active deployment of [functionId] and returns
  /// the id of the deployment.
  Future<String> createDeployment(String functionId, Uint8List code);

  /// The deployment [deploymentId] of [functionId].
  Future<Map<String, dynamic>> deployment(
    String functionId,
    String deploymentId,
  );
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
    String what,
  ) async {
    final (:status, :body) = await sent;
    if (status >= 200 && status < 300) return body;
    throw GenerationException(
      '$what: the server answered $status: ${body['message']}'
      '${status == 401 ? '\nThe API key needs the functions.read and '
                'functions.write scopes.' : ''}',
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
  );

  @override
  Future<void> updateFunction(
    String functionId,
    Map<String, dynamic> settings,
  ) => _expect(
    _send('PUT', '/functions/$functionId', json: settings),
    'Updating the function $functionId',
  );

  @override
  Future<Map<String, ({String id, String value})>> variables(
    String functionId,
  ) async => {
    for (final variable
        in (await _expect(
                  _send('GET', '/functions/$functionId/variables'),
                  'Reading the variables of $functionId',
                ))['variables']
                as List<dynamic>? ??
            const [])
      if (variable case {
        r'$id': final String id,
        'key': final String key,
        'value': final String value,
      })
        key: (id: id, value: value),
  };

  @override
  Future<void> setVariable(
    String functionId,
    String key,
    String value, {
    String? variableId,
  }) => _expect(
    variableId == null
        ? _send(
            'POST',
            '/functions/$functionId/variables',
            json: {
              'variableId': 'unique()',
              'key': key,
              'value': value,
              'secret': false,
            },
          )
        : _send(
            'PUT',
            '/functions/$functionId/variables/$variableId',
            json: {'key': key, 'value': value},
          ),
    'Setting the variable $key',
  );

  @override
  Future<String> createDeployment(String functionId, Uint8List code) async {
    const boundary = '----appwrite-typed-gen-boundary';
    final body = BytesBuilder()
      ..add(
        utf8.encode(
          '--$boundary\r\n'
          'Content-Disposition: form-data; name="activate"\r\n\r\n'
          'true\r\n'
          '--$boundary\r\n'
          'Content-Disposition: form-data; name="entrypoint"\r\n\r\n'
          '$authFunctionEntrypoint\r\n'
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
}

/// The [FunctionServer] of the project of [spec], with the key from
/// [environment].
FunctionServer functionServerFor(
  ProjectSpec spec,
  Map<String, String> environment,
) {
  final endpoint = spec.endpoint ?? environment['APPWRITE_ENDPOINT'];
  final project = spec.project ?? environment['APPWRITE_PROJECT'];
  final missing = [
    if (endpoint == null) 'endpoint (or APPWRITE_ENDPOINT)',
    if (project == null) 'project (or APPWRITE_PROJECT)',
  ];
  if (missing.isNotEmpty) {
    throw GenerationException(
      'To reach the functions of the server the spec needs: '
      '${missing.join(', ')}.',
    );
  }
  final apiKey = environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    throw const GenerationException(
      'Set the APPWRITE_API_KEY environment variable to an API key with the '
      'functions.read and functions.write scopes.',
    );
  }
  return HttpFunctionServer(
    endpoint: endpoint!,
    project: project!,
    apiKey: apiKey,
  );
}
