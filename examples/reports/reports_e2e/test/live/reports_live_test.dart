// Deploys the generated reports function to the test server with
// `awgen deploy` and calls it with the generated client.
//
// Skipped unless APPWRITE_API_KEY is set. The client calls the function
// `reports`, so the test creates a function with that id, and stops when the
// server has one already: it deletes only what it created.
//
// `awgen deploy` uploads only the package of the function, so the test
// deploys a copy of the example whose pubspec takes the packages of this
// repository by `git:`, at the commit it runs on: that commit has to be
// pushed.
//
// The function labels a user the test creates, and deletes at the end.
//
// The function writes its views to the table `report_views`. The test makes
// a database of its own for it, `frl628_<random>`, names it in the spec of
// the copy, from which deploy gives it to the function, and deletes it at
// the end.
//
// The appwrite package asks path_provider for a directory to keep cookies
// in, and the test binding blocks real HTTP. [_useRealServer] answers the
// plugin call and lifts the block.
@Timeout(Duration(minutes: 10))
library;

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:http/io_client.dart';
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

/// The executions of the function. More than the 25 a list has by default:
/// strangers call a new domain too.
final String _executions =
    '/functions/$_functionId/executions?queries[]='
    '${Uri.encodeQueryComponent(Query.limit(500))}';

/// The settings the function is created with; [scopes] are those of its
/// key.
Map<String, Object?> _settings(List<String> scopes) => {
  'name': 'reports_function live test',
  'runtime': 'dart-3.11',
  'execute': ['any'],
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

/// The spec of the copy of the example the test deploys.
File? _spec;

/// A client of the function on the server, which calls it with the key.
ReportsFunctionClient _client() => ReportsFunctionClient(
  functions: Functions(
    Client()
        .setEndpoint(_endpoint)
        .setProject(_project)
        .addHeader('X-Appwrite-Key', _key!),
  ),
  domain: _domain,
);

/// The domain the function gets for the test, on sslip.io, whose names
/// resolve to the address written in them.
late final FunctionDomain _domain;
String? _rule;

/// Gives the function its domain. Nobody made a certificate for it yet, so
/// the client takes the one the server has.
Future<void> _addDomain() async {
  final server = await InternetAddress.lookup(
    Uri.parse(_endpoint).host,
    type: InternetAddressType.IPv4,
  );
  final name =
      '${_database.replaceAll('_', '-')}.${server.first.address}.sslip.io';
  final rule =
      (await _call('POST', '/proxy/rules/function', {
            'domain': name,
            'functionId': _functionId,
          }))!
          as Map<String, dynamic>;
  _rule = rule[r'$id'] as String;
  _domain = FunctionDomain(
    Uri.parse('https://$name'),
    client: Some(
      IOClient(
        HttpClient()..badCertificateCallback = (_, host, _) => host == name,
      ),
    ),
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
    _spec = await _copyExample();
    created = true;
    final deployed = await _awgen(['deploy']);
    expect(deployed.stdout, contains('Created the function reports'));
    await _addDomain();
  });

  tearDownAll(() async {
    if (_rule case final rule?) await _call('DELETE', '/proxy/rules/$rule');
    if (created) {
      try {
        await _call('DELETE', '/functions/$_functionId');
      } on HttpException catch (error) {
        if (!error.message.contains('→ 404')) rethrow;
      }
    }
    final copy = _spec?.parent;
    if (copy != null && copy.existsSync()) copy.deleteSync(recursive: true);
    if (databaseMade) await _call('DELETE', '/tablesdb/$_database');
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    reportsScenarios(
      _client,
      region: _region,
      describeExecution: _describeExecution,
    );

    test('followLines gives each line when the function has it', () async {
      // Arrange
      final watch = Stopwatch();
      final at = <Duration>[];

      // Act
      await for (final _ in _client().followLines(reportId: 'r1')) {
        watch.start();
        at.add(watch.elapsed);
      }

      // Assert: 600 ms between the lines of the function.
      expect(at, hasLength(3));
      expect(at.last, greaterThan(const Duration(milliseconds: 900)));
    });

    test('a second deploy has nothing to do', () async {
      // Act
      final again = await _awgen(['deploy']);

      // Assert
      expect(again.stdout, contains('function reports: up to date'));
      final deployments =
          (await _call('GET', '/functions/$_functionId/deployments'))!
              as Map<String, dynamic>;
      expect(deployments['total'], 1);
    });

    test('a dry run shows a changed variable and changes nothing', () async {
      // Act
      final dry = await _awgen(
        ['deploy', '--dry-run'],
        region: 'other-region',
      );

      // Assert
      expect(
        dry.stdout,
        contains('variable REPORTS_REGION: $_region → other-region'),
      );
      expect(await _variable('REPORTS_REGION'), _region);
    });

    test('a new row of the table runs the function by its event', () async {
      // Arrange: the row is written by nobody's route.
      const reportId = 'r-event';

      // Act
      await _call('POST', '/tablesdb/$_database/tables/report_views/rows', {
        'rowId': 'unique()',
        'data': {'report_id': reportId},
      });

      // Assert
      final execution = await _eventExecution('New view of $reportId');
      expect(execution['responseStatusCode'], 204);
    });

    test('grantReader labels a user of the project with the key of the '
        'execution', () async {
      // Arrange: a user of its own, with a label the spec does not know.
      final userId = 'frl673-${DateTime.now().microsecondsSinceEpoch}';
      await _call('POST', '/users', {'userId': userId});
      try {
        await _call('PUT', '/users/$userId/labels', {
          'labels': ['vip'],
        });

        // Act
        final granted = await _client().grantReader(userId: userId).run();

        // Assert
        expect(granted, const Right<GrantReaderException, Unit>(unit));
        final user =
            (await _call('GET', '/users/$userId'))! as Map<String, dynamic>;
        expect(user['labels'], unorderedEquals(['reader', 'vip']));
      } finally {
        await _call('DELETE', '/users/$userId');
      }
    });

    test('the key of the function can do no more than its scopes', () async {
      // Arrange
      final client = _client();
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
      await _call(
        'PUT',
        '/functions/$_functionId',
        _settings([for (final scope in reportsScopes) scope.value]),
      );
      expect(await viewsStatus(), 200);
    });

    test('the router logs a line per request on the server, and the '
        'clients of the tables a line per call', () async {
      // Act
      final list = (await _call('GET', _executions))! as Map<String, dynamic>;
      String all(String key) => [
        for (final execution in list['executions'] as List<dynamic>)
          '${(execution as Map<String, dynamic>)[key]}',
      ].join('\n');

      // Assert
      expect(all('logs'), contains('GET /tags → 200'));
      expect(all('logs'), contains('✓ ReportViewsClient.'));
      // The run without scopes failed its calls: they went to the errors.
      expect(all('errors'), contains('✗ ReportViewsClient.'));
    });

    test('a changed variable is deployed with the code built again', () async {
      // Act
      final redeployed = await _awgen(['deploy'], region: 'new-region');
      final report = success(
        await _client()
            .createReport(
              input: const ReportRequest(
                period: KnownValue(ReportRequestPeriod.week),
              ),
              idempotencyKey: 'k-redeploy',
            )
            .run(),
      );

      // Assert
      expect(redeployed.stdout, contains('Set the variable REPORTS_REGION'));
      expect(report.lines.single.title, 'new-region');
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

/// The execution an event started that logged [line].
Future<Map<String, dynamic>> _eventExecution(String line) async {
  for (var i = 0; i < 30; i++) {
    final list = (await _call('GET', _executions))! as Map<String, dynamic>;
    for (final execution in list['executions'] as List<dynamic>) {
      if (execution case {
        'trigger': 'event',
        'logs': final String logs,
      } when logs.contains(line)) {
        return execution as Map<String, dynamic>;
      }
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  throw StateError('No event started the function in 30 seconds.');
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

/// The repository this example is in.
final String _repository = Directory('../../..').absolute.path;

/// Copies the spec of the example and the package of its function to a
/// temporary directory, with the database of the test in the spec and the
/// packages of the repository taken by `git:` at the commit the test runs
/// on. Returns the spec of the copy.
Future<File> _copyExample() async {
  final head = await Process.run('git', [
    'rev-parse',
    'HEAD',
  ], workingDirectory: _repository);
  final commit = '${head.stdout}'.trim();
  final pushed = await Process.run('git', [
    'branch',
    '-r',
    '--contains',
    commit,
  ], workingDirectory: _repository);
  if ('${pushed.stdout}'.trim().isEmpty) {
    throw StateError(
      'The commit $commit is not on GitHub, and the function takes the '
      'packages of the repository from there: push it first.',
    );
  }
  final copy = await Directory.systemTemp.createTemp('reports-live-');
  final example = Directory('..').absolute.path;
  for (final path in ['schema.snapshot.json', 'reports_function']) {
    final result = await Process.run('cp', [
      '-R',
      '$example/$path',
      copy.path,
    ]);
    if (result.exitCode != 0) throw StateError('${result.stderr}');
  }
  for (final path in ['.dart_tool', 'build', 'pubspec.lock']) {
    final entity = '${copy.path}/reports_function/$path';
    if (FileSystemEntity.typeSync(entity) != FileSystemEntityType.notFound) {
      await Process.run('rm', ['-rf', entity]);
    }
  }
  final spec = File('${copy.path}/appwrite_typed.yaml')
    ..writeAsStringSync(
      File('$example/appwrite_typed.yaml')
          .readAsStringSync()
          .replaceFirst(
            RegExp(r'^database: \S+', multiLine: true),
            'database: $_database',
          )
          // A call through the domain of the function is a guest's.
          .replaceFirst(
            RegExp('^    logRequests: true', multiLine: true),
            '    deploy: {execute: [any]}\n    logRequests: true',
          ),
    );
  final pubspec = File('${copy.path}/reports_function/pubspec.yaml');
  var text = pubspec.readAsStringSync();
  for (final package in [
    'appwrite_functions_router',
    'appwrite_typed_server',
  ]) {
    text = text.replaceFirst(
      RegExp('$package:\\n\\s+path: \\S+'),
      '$package:\n'
      '    git:\n'
      '      url: https://github.com/egortabula-dev/appwrite_typed\n'
      '      path: packages/$package\n'
      '      ref: $commit',
    );
  }
  pubspec.writeAsStringSync(text);
  return spec;
}

/// Runs `awgen` of this repository with [arguments] on the copy of the
/// example, with [region] as the value of `REPORTS_REGION`. Fails when it
/// fails.
Future<ProcessResult> _awgen(
  List<String> arguments, {
  String region = _region,
}) async {
  final generator = '$_repository/packages/appwrite_typed_gen';
  final result = await Process.run(
    'dart',
    [
      'run',
      '$generator/bin/appwrite_typed_gen.dart',
      ...arguments,
      '--spec',
      _spec!.path,
    ],
    workingDirectory: generator,
    environment: {
      'APPWRITE_ENDPOINT': _endpoint,
      'APPWRITE_PROJECT': _project,
      'APPWRITE_API_KEY': _key!,
      'REPORTS_REGION': region,
    },
  );
  if (result.exitCode != 0) {
    throw StateError(
      'awgen ${arguments.join(' ')} failed with ${result.exitCode}:\n'
      '${result.stdout}\n${result.stderr}',
    );
  }
  return result;
}

/// The value of the variable [key] of the function on the server.
Future<String?> _variable(String key) async {
  final list =
      (await _call('GET', '/functions/$_functionId/variables'))!
          as Map<String, dynamic>;
  for (final variable in list['variables'] as List<dynamic>) {
    if (variable case {
      'key': final String found,
      'value': final String value,
    } when found == key) {
      return value;
    }
  }
  return null;
}
