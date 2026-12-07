import 'dart:async';

import 'package:appwrite_functions_context/testing.dart';
import 'package:appwrite_functions_router/appwrite_functions_router.dart';
import 'package:test/test.dart';

/// Answers with the route that matched and its parameters.
RouteHandler named(String name) =>
    (req) => RouteResponse.json({'route': name, 'params': req.params});

FunctionTester testerOf(FunctionRouter router) => FunctionTester(router.handle);

void main() {
  group('matching', () {
    final router = FunctionRouter()
      ..get('/', named('root'))
      ..get('/reports', named('list'))
      ..get('/reports/:reportId', named('one'))
      ..get('/reports/latest', named('latest'))
      ..get('/reports/:reportId/rows/:rowId', named('row'))
      ..get('/a/:x/c', named('a-x-c'))
      ..get('/a/b/:y', named('a-b-y'))
      ..post('/reports', named('create'))
      ..delete('/reports/:reportId', named('delete'));
    final tester = testerOf(router);

    Future<Object?> route(String path, [HttpMethod m = HttpMethod.get]) async =>
        (await tester.request(m, path)).json;

    test('a static path', () async {
      expect(await route('/reports'), {'route': 'list', 'params': {}});
    });

    test('the root, with or without a slash', () async {
      expect(await route('/'), {'route': 'root', 'params': {}});
      expect(await route(''), {'route': 'root', 'params': {}});
    });

    test('a trailing slash is ignored', () async {
      expect(await route('/reports/'), {'route': 'list', 'params': {}});
    });

    test('parameters', () async {
      expect(await route('/reports/r1'), {
        'route': 'one',
        'params': {'reportId': 'r1'},
      });
      expect(await route('/reports/r1/rows/7'), {
        'route': 'row',
        'params': {'reportId': 'r1', 'rowId': '7'},
      });
    });

    test('a static segment wins over a parameter', () async {
      expect(await route('/reports/latest'), {'route': 'latest', 'params': {}});
      expect(await route('/a/b/c'), {
        'route': 'a-b-y',
        'params': {'y': 'c'},
      });
    });

    test('the method picks the route', () async {
      expect(await route('/reports', HttpMethod.post), {
        'route': 'create',
        'params': {},
      });
      expect(await route('/reports/r1', HttpMethod.delete), {
        'route': 'delete',
        'params': {'reportId': 'r1'},
      });
    });

    test('paths are case-sensitive', () async {
      expect((await tester.get('/Reports')).status, 404);
    });

    test('parameters are decoded', () async {
      for (final id in ['a/b', 'a b', 'отчёт', '100%', 'a?b#c']) {
        expect(await route('/reports/${Uri.encodeComponent(id)}'), {
          'route': 'one',
          'params': {'reportId': id},
        });
      }
    });

    test('a malformed encoding is a bad request', () async {
      final response = await tester.get('/reports/%E0%A4%A');
      expect(response.status, 400);
      expect(response.json, containsPair('type', 'bad_request'));
    });

    test('an empty segment is no parameter', () async {
      expect((await tester.get('/reports//rows/1')).status, 404);
    });
  });

  group('404 and 405', () {
    final tester = testerOf(
      FunctionRouter()
        ..get('/reports/:reportId', named('one'))
        ..delete('/reports/:reportId', named('delete'))
        ..post('/reports/:reportId', named('post'))
        ..head('/reports/:reportId', named('head')),
    );

    test('a path no route has is 404', () async {
      final response = await tester.get('/nothing');
      expect(response.status, 404);
      expect(response.headers['content-type'], 'application/json');
      expect(response.json, {
        'type': 'route_not_found',
        'message': 'The function has no route for this path.',
      });
    });

    test('a method the path has no route for is 405 with Allow', () async {
      final response = await tester.put('/reports/r1');
      expect(response.status, 405);
      expect(response.headers['allow'], 'GET, POST, DELETE, HEAD');
      expect(response.json, containsPair('type', 'method_not_allowed'));
    });

    test('a method HttpMethod does not know is 405', () async {
      final response = await tester.send('PROPFIND', '/reports/r1');
      expect(response.status, 405);
      expect(response.json, {
        'type': 'method_not_allowed',
        'message': 'The route does not take PROPFIND.',
      });
    });

    test('an empty method is GET', () async {
      final response = await tester.send('', '/reports/r1');
      expect(response.status, 200);
    });

    test('405 names the most specific pattern in the log', () async {
      final response = await testerOf(
        FunctionRouter(logRequests: true)
          ..get('/a/:x', named('x'))
          ..get('/a/b', named('b')),
      ).put('/a/b');
      expect(response.logs.single, startsWith('PUT /a/b → 405'));
    });

    test('GET does not answer HEAD by itself', () async {
      final tester = testerOf(FunctionRouter()..get('/a', named('a')));
      expect((await tester.request(HttpMethod.head, '/a')).status, 405);
    });
  });

  group('registration', () {
    test('a duplicate route throws', () {
      final router = FunctionRouter()..get('/reports/:a', named('a'));
      expect(() => router.get('/reports/:b', named('b')), throwsArgumentError);
      expect(() => router.get('/reports/:a/', named('c')), throwsArgumentError);
      router.post('/reports/:a', named('d'));
    });

    test('an invalid pattern throws', () {
      final router = FunctionRouter();
      for (final path in [
        'reports',
        '/reports//rows',
        '/reports/:',
        '/reports/:1a',
        '/reports/:report-id',
        '/a/:x/b/:x',
        '/a%20b',
        '/a/*',
        '/a?b',
        '/a#b',
      ]) {
        expect(
          () => router.get(path, named('x')),
          throwsArgumentError,
          reason: path,
        );
      }
    });

    test('param throws for a name the route does not have', () async {
      final response = await testerOf(
        FunctionRouter()
          ..get('/a/:x', (req) => RouteResponse.text(req.param('y'))),
      ).get('/a/1');
      expect(response.status, 500);
      expect(response.errors.first, contains('has no parameter "y"'));
    });
  });

  group('logging', () {
    test('is off by default', () async {
      final response = await testerOf(
        FunctionRouter()..get('/a', named('a')),
      ).get('/a');
      expect(response.logs, isEmpty);
    });

    test('writes one line with the pattern, never the path', () async {
      final tester = testerOf(
        FunctionRouter(logRequests: true)
          ..get('/reports/:reportId', named('one')),
      );

      final found = await tester.get('/reports/secret-id');
      expect(found.logs, hasLength(1));
      expect(
        found.logs.single,
        matches(RegExp(r'^GET /reports/:reportId → 200 in \d+ ms$')),
      );

      final missing = await tester.get('/users/secret-id');
      expect(
        missing.logs.single,
        matches(RegExp(r'^GET \(no route\) → 404 in \d+ ms$')),
      );
      expect(
        [...found.logs, ...missing.logs].join(),
        isNot(contains('secret')),
      );
    });
  });

  group('concurrency', () {
    test('overlapping executions keep their own logs', () async {
      final release = Completer<void>();
      final tester = testerOf(
        FunctionRouter(logRequests: true)
          ..get('/slow', (req) async {
            req.context.log('slow started');
            await release.future;
            req.context.log('slow finished');
            return const RouteResponse.empty();
          })
          ..get('/fast', (req) {
            req.context.log('fast');
            return const RouteResponse.empty();
          }),
      );

      final slow = tester.get('/slow');
      final fast = await tester.get('/fast');
      release.complete();

      expect(fast.logs.first, 'fast');
      expect(fast.logs, hasLength(2));
      final slowLogs = (await slow).logs;
      expect(slowLogs.take(2), ['slow started', 'slow finished']);
      expect(slowLogs, hasLength(3));
    });
  });
}
