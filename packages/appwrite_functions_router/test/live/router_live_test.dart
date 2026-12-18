// Deploys a function built on the router to the test server and calls it.
//
// Skipped unless APPWRITE_API_KEY is set. The test creates a temporary
// function, rules that give it domains, webhooks, users and a database, and
// deletes them at the end. Nobody owns the domain, which ends with `.test`: a request
// goes to the server itself and names the domain in its Host header. Webhooks
// need a name that resolves, so they get a second domain, on sslip.io, whose
// names resolve to the address written in them.
@Timeout(Duration(minutes: 8))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:appwrite_functions_router/appwrite_functions_router.dart';
import 'package:test/test.dart';

final _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final _project = Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';

final _key = Platform.environment['APPWRITE_API_KEY'];

void main() {
  final functionId = 'router-live-${DateTime.now().millisecondsSinceEpoch}';
  final databaseId = 'router_live_${DateTime.now().millisecondsSinceEpoch}';
  final domain = '$functionId.test';
  final rules = <String>[];
  final webhooks = <String>[];
  String? webhookUserId;
  String? userId;
  var databaseCreated = false;

  Future<void> addDomain(String domain) async {
    final rule = await _call('POST', '/proxy/rules/function', {
      'domain': domain,
      'functionId': functionId,
    });
    rules.add((rule as Map<String, dynamic>)[r'$id'] as String);
  }

  setUpAll(() async {
    if (_key == null) return;
    await _call('POST', '/functions', {
      'functionId': functionId,
      'name': 'appwrite_functions_router live test',
      'runtime': 'dart-3.11',
      // A call through a domain is a guest's.
      'execute': ['any'],
      'events': ['users.*', 'tablesdb.*.tables.*.rows.*.create'],
      'schedule': '* * * * *',
      'timeout': 15,
      'logging': true,
      'entrypoint': 'lib/main.dart',
      'commands': 'dart pub get',
    });
    final deployment = await _deploy(functionId, await _bundle());
    await _waitForBuild(functionId, deployment);
    await addDomain(domain);
  });

  tearDownAll(() async {
    if (_key == null) return;
    for (final id in webhooks) {
      await _call('DELETE', '/webhooks/$id');
    }
    for (final id in rules) {
      await _call('DELETE', '/proxy/rules/$id');
    }
    for (final id in [?userId, ?webhookUserId]) {
      await _call('DELETE', '/users/$id');
    }
    if (databaseCreated) await _call('DELETE', '/tablesdb/$databaseId');
    await _call('DELETE', '/functions/$functionId');
  });

  Future<Map<String, dynamic>> execute(
    String method,
    String path, {
    Object? body,
    Map<String, String> headers = const {},
  }) async {
    final execution = await _call('POST', '/functions/$functionId/executions', {
      'async': false,
      'method': method,
      'path': path,
      'body': ?body == null ? null : jsonEncode(body),
      'headers': {
        if (body != null) 'content-type': 'application/json',
        ...headers,
      },
    });
    return execution as Map<String, dynamic>;
  }

  Object? json(Map<String, dynamic> execution) =>
      jsonDecode(execution['responseBody'] as String);

  String? header(Map<String, dynamic> execution, String name) {
    for (final header in execution['responseHeaders'] as List<dynamic>) {
      final map = header as Map<String, dynamic>;
      if ('${map['name']}'.toLowerCase() == name) return '${map['value']}';
    }
    return null;
  }

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    test('routes by method and path, with parameters', () async {
      final got = await execute('GET', '/items/i1');
      expect(got['status'], 'completed');
      expect(got['responseStatusCode'], 200);
      expect(json(got), {'id': 'i1', 'path': '/items/i1'});
      expect(got['logs'], matches(RegExp(r'GET /items/:id → 200 in \d+ ms')));
    });

    test('an encoded slash stays inside one parameter', () async {
      final got = await execute('GET', '/items/${Uri.encodeComponent('a/b')}');
      printOnFailure('$got');
      expect(got['responseStatusCode'], 200);
      expect(json(got), {'id': 'a/b', 'path': '/items/a%2Fb'});
    });

    test('a JSON body, 201, 204 and a list', () async {
      final created = await execute(
        'POST',
        '/items',
        body: {'name': 'отчёт ✓'},
      );
      expect(created['responseStatusCode'], 201);
      expect(json(created), {'name': 'отчёт ✓'});

      final deleted = await execute('DELETE', '/items/i1');
      expect(deleted['responseStatusCode'], 204);
      expect(deleted['responseBody'], '');

      final list = await execute('GET', '/list');
      expect(json(list), ['a', 'b']);
      expect(header(list, 'content-type'), startsWith('application/json'));
    });

    test('headers, query and the trigger reach the handler', () async {
      final got = await execute(
        'GET',
        '/echo?limit=5',
        headers: {'x-custom': 'yes'},
      );
      expect(json(got), {
        'custom': 'yes',
        'query': {'limit': '5'},
        'method': 'GET',
        'trigger': 'http',
        'user': null,
        'execution': got[r'$id'],
        'hasJwt': false,
        'authorization': null,
      });
    });

    test('the API refuses the headers Appwrite sets itself', () async {
      for (final name in ['x-appwrite-trigger', 'x-appwrite-user-id']) {
        await expectLater(
          execute('GET', '/echo', headers: {name: 'spoof'}),
          throwsA(
            isA<HttpException>().having(
              (e) => e.message,
              'message',
              allOf(contains('→ 400'), contains('general_argument_invalid')),
            ),
          ),
        );
      }
    });

    test('404 and 405 come from the router', () async {
      final missing = await execute('GET', '/nothing');
      expect(missing['responseStatusCode'], 404);
      expect(json(missing), containsPair('type', 'route_not_found'));

      final wrong = await execute('PUT', '/items/i1');
      expect(wrong['responseStatusCode'], 405);
      expect(header(wrong, 'allow'), 'GET, DELETE');
    });

    test('a declared 4xx is completed with its body and headers', () async {
      final got = await execute('GET', '/quota');
      expect(got['status'], 'completed');
      expect(got['responseStatusCode'], 429);
      expect(json(got), {'limit': 10});
      expect(header(got, 'retry-after'), '60');
    });

    test(
      'a 5xx marks the execution failed, its answer still arrives',
      () async {
        final failed = await execute('GET', '/fail');
        expect(failed['status'], 'failed');
        expect(failed['responseStatusCode'], 500);
        expect(json(failed), {
          'type': 'internal_error',
          'message': 'Internal error',
        });
        expect(failed['errors'], contains('Unhandled error in GET /fail'));

        final unavailable = await execute('GET', '/unavailable');
        expect(unavailable['status'], 'failed');
        expect(unavailable['responseStatusCode'], 503);
        expect(json(unavailable), {'retry': 1});
        expect(
          unavailable['errors'],
          contains('GET /unavailable refused with RouteError(503'),
        );
      },
    );

    test('a redirect', () async {
      final got = await execute('GET', '/redirect');
      expect(got['responseStatusCode'], 302);
      expect(header(got, 'location'), 'https://x.test');
    });

    test('events go to the most specific onEvent, by prefix', () async {
      final user = await _call('POST', '/users', {
        'userId': 'unique()',
        'email': '$functionId@example.com',
      });
      userId = (user as Map<String, dynamic>)[r'$id'] as String;

      final created = await _waitForExecution(
        functionId,
        'event',
        (logs) => logs.contains('user created'),
      );
      expect(created['responseStatusCode'], 204);
      expect(created['logs'], contains('user created $userId'));
      expect(created['logs'], contains('event users.*.create → 204'));

      await _call('PATCH', '/users/$userId/name', {'name': 'Router'});
      final updated = await _waitForExecution(
        functionId,
        'event',
        (logs) => logs.contains('user event'),
      );
      printOnFailure('$updated');
      expect(updated['logs'], contains('user event users.$userId.update.name'));
      expect(updated['logs'], contains('event users.* → 204'));
    });

    test('a row event is named tablesdb.<db>.tables.<table>.rows…', () async {
      await _call('POST', '/tablesdb', {
        'databaseId': databaseId,
        'name': 'router live test',
      });
      databaseCreated = true;
      await _call('POST', '/tablesdb/$databaseId/tables', {
        'tableId': 'orders',
        'name': 'orders',
      });
      const table = '/tables/orders';
      await _call('POST', '/tablesdb/$databaseId$table/columns/string', {
        'key': 'note',
        'size': 16,
        'required': false,
      });
      for (var i = 0; i < 40; i++) {
        final column =
            await _call('GET', '/tablesdb/$databaseId$table/columns/note')
                as Map<String, dynamic>;
        if (column['status'] == 'available') break;
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      final row =
          await _call('POST', '/tablesdb/$databaseId$table/rows', {
                'rowId': 'unique()',
                'data': {'note': 'live'},
              })
              as Map<String, dynamic>;

      final execution = await _waitForExecution(
        functionId,
        'event',
        (logs) => logs.contains('row event'),
      );
      printOnFailure('$execution');
      expect(
        execution['logs'],
        contains(
          'row event tablesdb.$databaseId.tables.orders.rows.'
          '${row[r'$id']}.create',
        ),
      );
    });

    group('on the domain of the function', () {
      test('a call reaches the route, and its execution is recorded', () async {
        final got = await _onDomain(domain, 'GET', '/items/a%2Fb');
        expect(got.status, 200);
        expect(jsonDecode(got.body), {'id': 'a/b', 'path': '/items/a%2Fb'});
        expect(got.headers.value('x-appwrite-execution-id'), isNotEmpty);

        final created = await _onDomain(
          domain,
          'POST',
          '/items',
          headers: {'content-type': 'application/json'},
          body: '{"name":"отчёт ✓"}',
        );
        expect(created.status, 201);
        expect(jsonDecode(created.body), {'name': 'отчёт ✓'});
      });

      test('the headers Appwrite sets cannot be forged, and a token in '
          'x-appwrite-user-jwt does not arrive', () async {
        final got = await _onDomain(
          domain,
          'GET',
          '/echo',
          headers: {
            'x-appwrite-user-id': 'someone',
            'x-appwrite-user-jwt': 'token',
            'x-appwrite-trigger': 'schedule',
            'authorization': 'Bearer token',
            'x-custom': 'yes',
          },
        );
        expect(jsonDecode(got.body), {
          'custom': 'yes',
          'query': <String, dynamic>{},
          'method': 'GET',
          'trigger': 'http',
          'user': null,
          'execution': got.headers.value('x-appwrite-execution-id'),
          'hasJwt': false,
          'authorization': 'Bearer token',
        });

        // What the server keeps of the request names neither.
        final kept =
            await _call(
                  'GET',
                  '/functions/$functionId/executions/'
                      '${got.headers.value('x-appwrite-execution-id')}',
                )
                as Map<String, dynamic>;
        expect('${kept['requestHeaders']}', isNot(contains('token')));
      });

      test('a redirect and a refusal arrive as sent', () async {
        final redirect = await _onDomain(domain, 'GET', '/redirect');
        expect(redirect.status, 302);
        expect(redirect.headers.value('location'), 'https://x.test');

        final quota = await _onDomain(domain, 'GET', '/quota');
        expect(quota.status, 429);
        expect(quota.headers.value('retry-after'), '60');
        expect(jsonDecode(quota.body), {'limit': 10});

        final missing = await _onDomain(domain, 'GET', '/nothing');
        expect(missing.status, 404);
        expect(
          jsonDecode(missing.body),
          containsPair('type', 'route_not_found'),
        );
      });

      test('a preflight of a browser is answered by the function', () async {
        final preflight = await _onDomain(
          domain,
          'OPTIONS',
          '/items/i1',
          headers: {
            'origin': 'https://app.test',
            'access-control-request-method': 'DELETE',
          },
        );
        expect(preflight.status, 204);
        List<String>? sent(String name) => preflight.headers[name];
        expect(sent('access-control-allow-origin'), ['https://app.test']);
        expect(sent('access-control-allow-methods'), ['GET, DELETE']);
        expect(sent('access-control-allow-headers'), [
          'content-type, authorization',
        ]);

        final got = await _onDomain(
          domain,
          'GET',
          '/list',
          headers: {'origin': 'https://app.test'},
        );
        expect(got.headers['access-control-allow-origin'], [
          'https://app.test',
        ]);

        final stranger = await _onDomain(
          domain,
          'GET',
          '/list',
          headers: {'origin': 'https://other.test'},
        );
        expect(stranger.headers['access-control-allow-origin'], isNull);
      });

      test('a stream arrives in parts, as the function gives them', () async {
        for (final path in ['/stream', '/stream/text']) {
          final got = await _partsOf(domain, path);
          printOnFailure('$got');
          expect(got.status, 200);
          expect(got.parts, hasLength(3));
          final spread = got.parts.last.at - got.parts.first.at;
          expect(spread, greaterThan(const Duration(seconds: 1)));
          expect(got.error, isNull);
          if (path == '/stream') {
            expect(got.contentType, startsWith('text/event-stream'));
            expect(
              ServerEvent.parse(
                got.parts.map((part) => part.text).join(),
              ).map((event) => event.data),
              ['0', '1', '2'],
            );
          }
        }
        // Through the API the same route answers whole, at the end.
        final whole = await execute('GET', '/stream/text');
        printOnFailure('$whole');
        expect(whole['responseBody'], '0;1;2;');
        expect(whole['logs'], contains('all ticks sent'));
      });

      test('a stream can refuse before its first part, and breaks off '
          'after it', () async {
        final refused = await _onDomain(domain, 'GET', '/stream/refused');
        expect(refused.status, 429);
        expect(jsonDecode(refused.body), {'limit': 1});
        expect(refused.headers.value('x-appwrite-execution-id'), isNotEmpty);

        final broken = await _partsOf(domain, '/stream/broken');
        printOnFailure('$broken');
        expect(broken.status, 200);
        expect(broken.parts.map((part) => part.text), ['data: 0\n\n']);
        expect(broken.error, isNotNull);
      });

      test('a webhook of Appwrite signs in with its password; its signature '
          'does not arrive', () async {
        final server = await InternetAddress.lookup(
          Uri.parse(_endpoint).host,
          type: InternetAddressType.IPv4,
        );
        final webhookDomain = '$functionId.${server.first.address}.sslip.io';
        await addDomain(webhookDomain);
        Future<String> webhook(String password) async {
          final created = await _call('POST', '/webhooks', {
            'webhookId': 'unique()',
            'name': functionId,
            'url': 'https://$webhookDomain/webhook',
            'events': ['users.*.create'],
            // The domain is new: it may have no certificate yet.
            'tls': false,
            'authUsername': 'appwrite',
            'authPassword': password,
          });
          final id = (created as Map<String, dynamic>)[r'$id'] as String;
          webhooks.add(id);
          return id;
        }

        await webhook('live-password');
        final forged = await webhook('wrong-password');
        final user = await _call('POST', '/users', {
          'userId': 'unique()',
          'email': 'webhook-$functionId@example.com',
        });
        webhookUserId = (user as Map<String, dynamic>)[r'$id'] as String;

        final execution = await _waitForExecution(
          functionId,
          'http',
          (logs) => logs.contains('webhook of'),
        );
        expect(execution['responseStatusCode'], 204);
        expect(
          execution['logs'],
          contains('webhook of $webhookUserId, signed by []'),
        );

        final refused = await _waitForFailure(forged);
        expect(refused, contains('Status code: 401'));
      });
    });

    test('a schedule goes to onSchedule', () async {
      final execution = await _waitForExecution(
        functionId,
        'schedule',
        (_) => true,
      );
      expect(execution['responseStatusCode'], 204);
      expect(execution['logs'], contains('scheduled'));
      expect(execution['logs'], contains('schedule → 204'));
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

/// What Appwrite logged about the failed delivery of the webhook [id],
/// waiting up to a minute.
Future<String> _waitForFailure(String id) async {
  for (var i = 0; i < 20; i++) {
    final webhook = await _call('GET', '/webhooks/$id') as Map<String, dynamic>;
    if (webhook['logs'] case final String logs when logs.isNotEmpty) {
      return logs;
    }
    await Future<void>.delayed(const Duration(seconds: 3));
  }
  throw StateError('The webhook $id did not fail in a minute.');
}

/// Calls the function through its [domain], as a browser or a webhook does.
Future<({int status, HttpHeaders headers, String body})> _onDomain(
  String domain,
  String method,
  String path, {
  Map<String, String> headers = const {},
  String? body,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(
      method,
      Uri.parse('${Uri.parse(_endpoint).origin}$path'),
    );
    request
      ..followRedirects = false
      ..headers.host = domain;
    headers.forEach(request.headers.set);
    if (body != null) request.add(utf8.encode(body));
    final response = await request.close();
    return (
      status: response.statusCode,
      headers: response.headers,
      body: await utf8.decodeStream(response),
    );
  } finally {
    client.close();
  }
}

/// Reads the answer of the function to a GET through its [domain] part by
/// part, with the time each took to come and what broke it off.
Future<
  ({
    int status,
    String contentType,
    List<({Duration at, String text})> parts,
    Object? error,
  })
>
_partsOf(String domain, String path) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.parse('${Uri.parse(_endpoint).origin}$path'),
    );
    request.headers.host = domain;
    final response = await request.close();
    final watch = Stopwatch()..start();
    final parts = <({Duration at, String text})>[];
    Object? failure;
    try {
      await for (final part in response) {
        parts.add((at: watch.elapsed, text: utf8.decode(part)));
      }
    } on Object catch (error) {
      failure = error;
    }
    return (
      status: response.statusCode,
      contentType: '${response.headers.contentType}',
      parts: parts,
      error: failure,
    );
  } finally {
    client.close();
  }
}

/// Packs the function with the two packages next to it, as `vendor/`.
Future<File> _bundle() async {
  final root = Directory.current.path;
  final dir = await Directory.systemTemp.createTemp('router-live-');
  Future<void> copy(String from, String to) async {
    final result = await Process.run('cp', ['-R', from, to]);
    if (result.exitCode != 0) throw StateError('${result.stderr}');
  }

  await copy('$root/test/live/function/lib', '${dir.path}/lib');
  await Directory('${dir.path}/vendor').create();
  for (final package in [
    'appwrite_functions_context',
    'appwrite_functions_router',
  ]) {
    final target = '${dir.path}/vendor/$package';
    await Directory(target).create();
    await copy('$root/../$package/lib', '$target/lib');
    await copy('$root/../$package/pubspec.yaml', '$target/pubspec.yaml');
  }
  await File('${dir.path}/pubspec.yaml').writeAsString('''
name: router_live
publish_to: none
environment:
  sdk: ^3.8.0
dependencies:
  appwrite_functions_router:
    path: vendor/appwrite_functions_router
''');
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
Future<String> _deploy(String functionId, File archive) async {
  const boundary = 'router-live-boundary';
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
      Uri.parse('$_endpoint/functions/$functionId/deployments'),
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

Future<void> _waitForBuild(String functionId, String deployment) async {
  for (var i = 0; i < 120; i++) {
    final got =
        await _call('GET', '/functions/$functionId/deployments/$deployment')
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

/// The first finished execution started by [trigger] whose logs pass
/// [where], waiting up to 2 minutes.
Future<Map<String, dynamic>> _waitForExecution(
  String functionId,
  String trigger,
  bool Function(String logs) where,
) async {
  for (var i = 0; i < 40; i++) {
    final list =
        await _call('GET', '/functions/$functionId/executions')
            as Map<String, dynamic>;
    for (final execution in list['executions'] as List<dynamic>) {
      final map = execution as Map<String, dynamic>;
      if (map['trigger'] == trigger &&
          map['status'] != 'processing' &&
          map['status'] != 'waiting' &&
          where('${map['logs']}')) {
        return map;
      }
    }
    await Future<void>.delayed(const Duration(seconds: 3));
  }
  throw StateError('No $trigger execution in 2 minutes.');
}
