// Deploys the generated reports function to the test server and calls it
// with the generated client.
//
// Skipped unless APPWRITE_API_KEY is set. The client calls the function
// `reports`, so the test creates a function with that id, and stops when the
// server has one already: it deletes only what it created.
//
// The function is uploaded as its package is, with its lock file, and with
// the router, the context and the server core next to it under `vendor/`:
// the server has only what is uploaded.
//
// The function writes its views to the table `report_views`. The test makes
// a database of its own for it, `frl628_<random>`, names it to the function
// in `APPWRITE_TYPED_DATABASE_ID`, gives the function the scopes its spec
// derives, `reportsScopes`, and deletes the database at the end.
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
import 'package:fpdart/fpdart.dart';
import 'package:reports_client/reports_client.dart';
import 'package:reports_function/reports_function.dart' show reportsScopes;

import '../scenarios.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

const _functionId = 'reports';
const _region = 'live-region';
final String _database =
    'frl628_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

/// The settings the function is created with; [scopes] are those of its
/// key.
Map<String, Object?> _settings(List<String> scopes) => {
  'name': 'reports_function live test',
  'runtime': 'dart-3.11',
  'execute': <String>[],
  'timeout': 15,
  'logging': true,
  'entrypoint': 'lib/main.dart',
  'commands': 'dart pub get',
  'scopes': scopes,
};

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
  var databaseMade = false;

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
    await _call('POST', '/tablesdb', {
      'databaseId': _database,
      'name': 'FRL-628 live test',
    });
    databaseMade = true;
    await _call('POST', '/tablesdb/$_database/tables', {
      'tableId': 'report_views',
      'name': 'report_views',
    });
    await _call(
      'POST',
      '/tablesdb/$_database/tables/report_views/columns/varchar',
      {'key': 'report_id', 'size': 64, 'required': true},
    );
    await _waitForColumn('report_views', 'report_id');
    await _call('POST', '/functions', {
      'functionId': _functionId,
      ..._settings(reportsScopes),
    });
    created = true;
    for (final (key, value) in [
      ('REPORTS_REGION', _region),
      ('APPWRITE_TYPED_DATABASE_ID', _database),
    ]) {
      await _call('POST', '/functions/$_functionId/variables', {
        'variableId': 'unique()',
        'key': key,
        'value': value,
        'secret': false,
      });
    }
    final deployment = await _deploy(await _bundle());
    await _waitForBuild(deployment);
  });

  tearDownAll(() async {
    if (created) await _call('DELETE', '/functions/$_functionId');
    if (databaseMade) await _call('DELETE', '/tablesdb/$_database');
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
      describeExecution: _describeExecution,
    );

    test('the key of the function can do no more than its scopes', () async {
      // Arrange
      final client = ReportsFunctionClient(
        functions: Functions(
          Client()
              .setEndpoint(_endpoint)
              .setProject(_project)
              .addHeader('X-Appwrite-Key', _key!),
        ),
      );
      Future<int> viewsStatus() async =>
          switch (await client.getViews(reportId: 'r-scopes').run()) {
            Right() => 200,
            Left(value: GetViewsUnknownStatus(:final statusCode)) => statusCode,
            Left(:final value) => fail('$value'),
          };

      // Act & Assert: reading rows only, the function reads but cannot
      // write.
      await _call('PUT', '/functions/$_functionId', _settings(['rows.read']));
      expect(await viewsStatus(), 200);
      final write = success(
        await client
            .countView(input: const ViewEvent(reportId: 'r-scopes'))
            .run(),
      );
      expect(await _finalStatus(client, write), 500);

      // Act & Assert: with no scope, it cannot read either.
      await _call('PUT', '/functions/$_functionId', _settings(const []));
      expect(await viewsStatus(), 500);

      // Restore the scopes of the spec.
      await _call('PUT', '/functions/$_functionId', _settings(reportsScopes));
      expect(await viewsStatus(), 200);
    });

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
    'appwrite_typed_core',
    'appwrite_typed_server',
  ]) {
    final target = '${dir.path}/vendor/$package';
    await Directory(target).create();
    await copy('$packages/$package/lib', '$target/lib');
    await copy('$packages/$package/pubspec.yaml', '$target/pubspec.yaml');
  }
  // The packages of the repository are vendored next to the function, so
  // the pubspec says so. They point at each other as siblings already.
  var pubspec = File('$function/pubspec.yaml').readAsStringSync();
  for (final package in [
    'appwrite_functions_router',
    'appwrite_typed_server',
  ]) {
    pubspec = pubspec.replaceFirst(
      RegExp('$package:\\n\\s+path: \\S+'),
      '$package:\n    path: vendor/$package',
    );
  }
  await File('${dir.path}/pubspec.yaml').writeAsString(pubspec);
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

/// The status, duration, errors and logs of the execution [id] of the
/// function, as the server keeps them.
Future<String> _describeExecution(ExecutionId id) async {
  final execution =
      (await _call('GET', '/functions/$_functionId/executions/${id.value}'))!
          as Map<String, dynamic>;
  return [
    for (final key in [
      'status',
      'responseStatusCode',
      'duration',
      'errors',
      'logs',
    ])
      '$key: ${execution[key]}',
  ].join('; ');
}

/// The status code the execution [id] of [client] ends with.
Future<int> _finalStatus(ReportsFunctionClient client, ExecutionId id) async {
  for (var i = 0; i < 30; i++) {
    final execution = success(
      await client.getExecution(executionId: id).run(),
    );
    if (execution.state == ExecutionState.completed ||
        execution.state == ExecutionState.failed) {
      return execution.statusCode.getOrElse(() => 0);
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  throw StateError('The execution $id did not finish in 30 seconds.');
}

/// Waits until the column [key] of [table] can be written.
Future<void> _waitForColumn(String table, String key) async {
  for (var i = 0; i < 60; i++) {
    final column =
        (await _call(
              'GET',
              '/tablesdb/$_database/tables/$table/columns/$key',
            ))!
            as Map<String, dynamic>;
    if (column['status'] == 'available') return;
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  throw StateError('The column $key did not become available.');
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
