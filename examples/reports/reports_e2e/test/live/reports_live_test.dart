// Deploys the generated reports function to the test server and calls it
// with the generated client.
//
// Skipped unless APPWRITE_API_KEY is set. The client calls the function
// `reports`, so the test creates a function with that id, and stops when the
// server has one already: it deletes only what it created.
//
// The function is uploaded as its package is, with its lock file, and with
// the router and the context next to it under `vendor/`: the server has
// only what is uploaded.
//
// The appwrite package asks path_provider for a directory to keep cookies
// in, and the test binding blocks real HTTP. [_useRealServer] answers the
// plugin call and lifts the block.
@Timeout(Duration(minutes: 10))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reports_client/reports_client.dart';

import '../scenarios.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

const _functionId = 'reports';
const _region = 'live-region';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

void main() {
  var created = false;

  setUpAll(() async {
    if (_key == null) return;
    _useRealServer();
    try {
      await _call('GET', '/functions/$_functionId');
      throw StateError(
        'The server has a function `$_functionId` already. The test deletes '
        'only what it creates: remove that function first.',
      );
    } on HttpException catch (error) {
      if (!error.message.contains('→ 404')) rethrow;
    }
    await _call('POST', '/functions', {
      'functionId': _functionId,
      'name': 'reports_function live test',
      'runtime': 'dart-3.11',
      'execute': <String>[],
      'timeout': 15,
      'logging': true,
      'entrypoint': 'lib/main.dart',
      'commands': 'dart pub get',
    });
    created = true;
    await _call('POST', '/functions/$_functionId/variables', {
      'variableId': 'unique()',
      'key': 'REPORTS_REGION',
      'value': _region,
      'secret': false,
    });
    final deployment = await _deploy(await _bundle());
    await _waitForBuild(deployment);
  });

  tearDownAll(() async {
    if (created) await _call('DELETE', '/functions/$_functionId');
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    reportsScenarios(
      () => ReportsFunctionClient(
        functions: Functions(
          Client()
              .setEndpoint(_endpoint)
              .setProject(_project)
              .addHeader('X-Appwrite-Key', _key!),
        ),
      ),
      region: _region,
    );

    test('the router logs a line per request on the server', () async {
      // Act
      final list =
          (await _call('GET', '/functions/$_functionId/executions'))!
              as Map<String, dynamic>;

      // Assert
      expect(
        [
          for (final execution in list['executions'] as List<dynamic>)
            '${(execution as Map<String, dynamic>)['logs']}',
        ].join('\n'),
        contains('GET /tags → 200'),
      );
    });
  });
}

/// Calls the Appwrite API with the key; throws on a status that is not 2xx.
Future<Object?> _call(String method, String path, [Object? body]) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('x-appwrite-project', _project)
      ..set('x-appwrite-key', _key!)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    if (response.statusCode >= 300) {
      throw HttpException('$method $path → ${response.statusCode}: $text');
    }
    return text.isEmpty ? null : jsonDecode(text);
  } finally {
    client.close();
  }
}

/// Packs `reports_function` as it is, with the router and the context
/// under `vendor/`.
Future<File> _bundle() async {
  final function = Directory('../reports_function').absolute.path;
  final packages = Directory('../../../packages').absolute.path;
  final dir = await Directory.systemTemp.createTemp('reports-live-');
  Future<void> copy(String from, String to) async {
    final result = await Process.run('cp', ['-R', from, to]);
    if (result.exitCode != 0) throw StateError('${result.stderr}');
  }

  await copy('$function/lib', '${dir.path}/lib');
  if (File('$function/pubspec.lock').existsSync()) {
    await copy('$function/pubspec.lock', '${dir.path}/pubspec.lock');
  }
  await Directory('${dir.path}/vendor').create();
  for (final package in [
    'appwrite_functions_context',
    'appwrite_functions_router',
  ]) {
    final target = '${dir.path}/vendor/$package';
    await Directory(target).create();
    await copy('$packages/$package/lib', '$target/lib');
    await copy('$packages/$package/pubspec.yaml', '$target/pubspec.yaml');
  }
  // The router is vendored next to the function, so the pubspec says so.
  final pubspec = File('$function/pubspec.yaml').readAsStringSync();
  await File('${dir.path}/pubspec.yaml').writeAsString(
    pubspec.replaceFirst(
      RegExp(r'appwrite_functions_router:\n\s+path: \S+'),
      'appwrite_functions_router:\n    path: vendor/appwrite_functions_router',
    ),
  );
  final archive = File('${dir.path}.tar.gz');
  final tar = await Process.run('tar', [
    '-czf',
    archive.path,
    '-C',
    dir.path,
    '.',
  ]);
  if (tar.exitCode != 0) throw StateError('${tar.stderr}');
  await dir.delete(recursive: true);
  return archive;
}

/// Uploads [archive] as an active deployment; returns its id.
Future<String> _deploy(File archive) async {
  const boundary = 'reports-live-boundary';
  final bytes = await archive.readAsBytes();
  await archive.delete();
  final body = BytesBuilder()
    ..add(
      utf8.encode(
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="activate"\r\n\r\ntrue\r\n'
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="code"; '
        'filename="code.tar.gz"\r\n'
        'Content-Type: application/gzip\r\n\r\n',
      ),
    )
    ..add(bytes)
    ..add(utf8.encode('\r\n--$boundary--\r\n'));

  final client = HttpClient();
  try {
    final request = await client.postUrl(
      Uri.parse('$_endpoint/functions/$_functionId/deployments'),
    );
    request.headers
      ..set('x-appwrite-project', _project)
      ..set('x-appwrite-key', _key!)
      ..set('content-type', 'multipart/form-data; boundary=$boundary');
    request.add(body.takeBytes());
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    if (response.statusCode >= 300) {
      throw HttpException('deploy → ${response.statusCode}: $text');
    }
    return (jsonDecode(text) as Map<String, dynamic>)[r'$id'] as String;
  } finally {
    client.close();
  }
}

Future<void> _waitForBuild(String deployment) async {
  for (var i = 0; i < 120; i++) {
    final got =
        (await _call(
              'GET',
              '/functions/$_functionId/deployments/$deployment',
            ))!
            as Map<String, dynamic>;
    switch (got['status']) {
      case 'ready':
        // The new deployment takes a moment to become the active one.
        await Future<void>.delayed(const Duration(seconds: 3));
        return;
      case 'failed' || 'canceled':
        throw StateError('Build ${got['status']}: ${got['buildLogs']}');
    }
    await Future<void>.delayed(const Duration(seconds: 3));
  }
  throw StateError('The build did not finish in 6 minutes.');
}
