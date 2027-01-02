import 'dart:convert';

import 'package:appwrite_functions_router/testing.dart';
import 'package:appwrite_functions_router/appwrite_functions_router.dart';
import 'package:test/test.dart';

/// Middleware that records its [name] on the way in and out.
Middleware trace(String name) =>
    (next) => (req) async {
      _trace(req).add('>$name');
      final response = await next(req);
      (req.attributes['trace']! as List<String>).add('<$name');
      return response.withHeaders({
        'x-trace': (req.attributes['trace']! as List<String>).join(' '),
      });
    };

RouteResponse handler(RouteRequest req) {
  _trace(req).add('handler');
  return RouteResponse.json({'pattern': req.pattern, 'params': req.params});
}

List<String> _trace(RouteRequest req) =>
    (req.attributes['trace'] ??= <String>[]) as List<String>;

FunctionTester testerOf(FunctionRouter router) => FunctionTester(router.handle);

void main() {
  group('middleware', () {
    test('runs in order, the router first, then the route', () async {
      final router = FunctionRouter()
        ..use(trace('a'))
        ..get('/x', handler, middleware: [trace('route')])
        ..use(trace('b'));

      final response = await testerOf(router).get('/x');
      expect(response.headers['x-trace'], '>a >b >route handler <route <b <a');
    });

    test('does not run for a path no route has', () async {
      var runs = 0;
      final router = FunctionRouter()
        ..use(
          onRequest((_) {
            runs++;
            return null;
          }),
        )
        ..get('/x', handler);

      expect((await testerOf(router).get('/y')).status, 404);
      expect(runs, 0);
    });

    test('onRequest can answer instead of the handler', () async {
      final router = FunctionRouter()
        ..use(
          onRequest(
            (req) => req.header('x-cached') == null
                ? null
                : const RouteResponse.text('cached'),
          ),
        )
        ..get('/x', handler);
      final tester = testerOf(router);

      expect(
        (await tester.get('/x', headers: {'x-cached': '1'})).text,
        'cached',
      );
      expect((await tester.get('/x')).json, containsPair('pattern', '/x'));
    });

    test('onResponse changes the answer, but not a refusal', () async {
      final router = FunctionRouter()
        ..use(onResponse((req, res) => res.withHeaders({'x-seen': '1'})))
        ..get('/ok', handler)
        ..get('/no', (_) => throw const RouteError.forbidden());
      final tester = testerOf(router);

      expect((await tester.get('/ok')).headers['x-seen'], '1');
      final refused = await tester.get('/no');
      expect(refused.status, 403);
      expect(refused.headers['x-seen'], isNull);
    });

    test('hands values to the handler through attributes', () async {
      final router = FunctionRouter()
        ..use(
          onRequest((req) {
            req.attributes['plan'] = 'pro';
            return null;
          }),
        )
        ..get('/x', (req) => RouteResponse.text('${req.attributes['plan']}'));

      expect((await testerOf(router).get('/x')).text, 'pro');
    });
  });

  group('requireUser', () {
    final tester = testerOf(
      FunctionRouter()
        ..get('/me', handler, middleware: [requireUser()])
        ..get(
          '/admin',
          handler,
          middleware: [
            requireUser(allow: (req, userId) async => userId == 'root'),
          ],
        ),
    );

    test('answers 401 without a user', () async {
      final response = await tester.get('/me');
      expect(response.status, 401);
      expect(response.json, {
        'type': 'unauthorized',
        'message': 'Sign in to call this route.',
      });
    });

    test('lets a user through', () async {
      expect((await tester.get('/me', userId: 'u1')).status, 200);
    });

    test('answers 403 when allow says no', () async {
      expect((await tester.get('/admin', userId: 'u1')).status, 403);
      expect((await tester.get('/admin', userId: 'root')).status, 200);
      expect((await tester.get('/admin')).status, 401);
    });
  });

  group('requireSecret', () {
    final tester = testerOf(
      FunctionRouter()
        ..get('/x', handler, middleware: [requireSecret('s3cret')]),
    );

    test('answers 401 without the header and 403 with a wrong one', () async {
      expect((await tester.get('/x')).status, 401);
      expect(
        (await tester.get('/x', headers: {'x-function-secret': ''})).status,
        401,
      );
      for (final wrong in ['s3cre', 's3cretx', 'S3CRET']) {
        expect(
          (await tester.get(
            '/x',
            headers: {'x-function-secret': wrong},
          )).status,
          403,
        );
      }
      expect(
        (await tester.get(
          '/x',
          headers: {'X-Function-Secret': 's3cret'},
        )).status,
        200,
      );
    });

    test('takes another header', () async {
      final tester = testerOf(
        FunctionRouter()
          ..get('/x', handler, middleware: [requireSecret('k', header: 'x-k')]),
      );
      expect((await tester.get('/x', headers: {'x-k': 'k'})).status, 200);
    });

    test('refuses an empty secret right away', () {
      expect(() => requireSecret(''), throwsArgumentError);
    });
  });

  group('requireBasicAuth', () {
    final tester = testerOf(
      FunctionRouter()..post(
        '/x',
        handler,
        middleware: [requireBasicAuth(username: 'appwrite', password: 'п:w')],
      ),
    );
    Future<TestResponse> send(String? authorization) =>
        tester.post('/x', headers: {'authorization': ?authorization});
    String basic(String credentials) =>
        'Basic ${base64.encode(utf8.encode(credentials))}';

    test('lets through the username and password', () async {
      expect((await send(basic('appwrite:п:w'))).status, 200);
      // The scheme is case-insensitive.
      final lower = basic('appwrite:п:w').replaceFirst('Basic', 'basic');
      expect((await send(lower)).status, 200);
    });

    test('answers 401 to anything else, and names the scheme', () async {
      for (final wrong in [
        null,
        '',
        'Basic',
        'Basic ',
        'Basic %%%',
        'Bearer token',
        'appwrite:п:w',
        basic('appwrite:'),
        basic('appwrite:п'),
        basic('appwrite:п:w2'),
        basic('other:п:w'),
      ]) {
        final got = await send(wrong);
        expect(got.status, 401, reason: '$wrong');
        expect(got.headers['www-authenticate'], startsWith('Basic'));
      }
    });

    test('refuses right away what cannot guard', () {
      Middleware guard(String username, String password) =>
          requireBasicAuth(username: username, password: password);
      expect(() => guard('', 'p'), throwsArgumentError);
      expect(() => guard('a:b', 'p'), throwsArgumentError);
      expect(() => guard('a', ''), throwsArgumentError);
    });
  });

  group('group and mount', () {
    test('a group adds its prefix and its own middleware', () async {
      final router = FunctionRouter()
        ..use(trace('root'))
        ..get('/reports', handler)
        ..group(
          '/admin',
          (admin) => admin
            ..use(trace('admin'))
            ..get('/', handler)
            ..delete('/reports/:reportId', handler),
        );
      final tester = testerOf(router);

      final plain = await tester.get('/reports');
      expect(plain.headers['x-trace'], '>root handler <root');

      final root = await tester.get('/admin');
      expect(root.json, {'pattern': '/admin', 'params': {}});

      final deleted = await tester.delete('/admin/reports/r1');
      expect(deleted.json, {
        'pattern': '/admin/reports/:reportId',
        'params': {'reportId': 'r1'},
      });
      expect(deleted.headers['x-trace'], '>root >admin handler <admin <root');
    });

    test('mount puts API versions side by side', () async {
      final v1 = FunctionRouter()..get('/reports/:id', handler);
      final v2 = FunctionRouter()
        ..use(trace('v2'))
        ..get('/reports/:id', handler);
      final router = FunctionRouter()
        ..mount('/v1', v1)
        ..mount('/v2', v2)
        ..mount('', FunctionRouter()..get('/health', handler));
      final tester = testerOf(router);

      expect((await tester.get('/v1/reports/1')).json, {
        'pattern': '/v1/reports/:id',
        'params': {'id': '1'},
      });
      final second = await tester.get('/v2/reports/2');
      expect(second.headers['x-trace'], '>v2 handler <v2');
      expect((await tester.get('/health')).status, 200);
      expect((await tester.get('/v3/reports/1')).status, 404);
    });

    test('a prefix may have parameters', () async {
      final router = FunctionRouter()
        ..mount('/orgs/:orgId', FunctionRouter()..get('/reports/:id', handler));
      expect((await testerOf(router).get('/orgs/o1/reports/r1')).json, {
        'pattern': '/orgs/:orgId/reports/:id',
        'params': {'orgId': 'o1', 'id': 'r1'},
      });
      expect(
        () => FunctionRouter().mount(
          '/a/:id',
          FunctionRouter()..get('/:id', handler),
        ),
        throwsArgumentError,
      );
    });

    test(
      'a prefix of / or a trailing slash adds the routes as expected',
      () async {
        final router = FunctionRouter()
          ..mount('/', FunctionRouter()..get('/x', handler))
          ..group('/', (r) => r.get('/y', handler))
          ..mount('/v1/', FunctionRouter()..get('/', handler));
        expect(router.routes.map((r) => r.pattern), ['/x', '/y', '/v1']);
        expect((await testerOf(router).get('/v1')).status, 200);
      },
    );

    test('a mount that fails adds nothing and leaves the child open', () {
      final parent = FunctionRouter()..get('/b', handler);
      final child = FunctionRouter()
        ..get('/a', handler)
        ..get('/b', handler);
      expect(() => parent.mount('', child), throwsArgumentError);
      expect(parent.routes.map((r) => r.pattern), ['/b']);
      child.get('/c', handler);

      final clash = FunctionRouter()
        ..get('/:id', handler)
        ..get('/x/y', handler);
      expect(() => parent.mount('/o/:id', clash), throwsArgumentError);
      expect(parent.routes, hasLength(1));
    });

    test('a mounted router cannot change', () {
      final child = FunctionRouter()..get('/a', handler);
      FunctionRouter().mount('/v1', child);
      expect(() => child.get('/b', handler), throwsStateError);
      expect(() => child.use(trace('x')), throwsStateError);
    });

    test('a mounted route that collides throws', () {
      final router = FunctionRouter()..get('/v1/a', handler);
      expect(
        () => router.mount('/v1', FunctionRouter()..get('/a', handler)),
        throwsArgumentError,
      );
    });

    test('a router with triggers cannot be mounted', () {
      expect(
        () => FunctionRouter().mount(
          '/v1',
          FunctionRouter()..onSchedule((_) => const RouteResponse.empty()),
        ),
        throwsArgumentError,
      );
      expect(
        () => FunctionRouter().mount(
          '/v1',
          FunctionRouter()..onEmail((_) => const RouteResponse.empty()),
        ),
        throwsArgumentError,
      );
      final router = FunctionRouter();
      expect(() => router.mount('/x', router), throwsArgumentError);
    });
  });

  group('triggers', () {
    late List<String> ran;
    late FunctionTester tester;

    setUp(() {
      ran = [];
      tester = testerOf(
        FunctionRouter(logRequests: true)
          ..use(requireUser())
          ..post('/', (req) {
            ran.add('route');
            return const RouteResponse.empty();
          })
          ..onSchedule((req) {
            ran.add('schedule ${req.trigger.name}');
            return const RouteResponse.empty();
          })
          ..onEvent('users.*.create', (req) {
            ran.add('user ${req.event} ${req.jsonMap[r'$id']}');
            return const RouteResponse.empty();
          })
          ..onEvent(
            'tablesdb.*.tables.orders.rows.*.*',
            (req) {
              ran.add('order ${req.attributes['seen']}');
              return const RouteResponse.empty();
            },
            middleware: [
              onRequest((req) {
                req.attributes['seen'] = true;
                return null;
              }),
            ],
          ),
      );
    });

    test(
      'a schedule goes to onSchedule, outside the router middleware',
      () async {
        final response = await tester.schedule();
        expect(response.status, 204);
        expect(ran, ['schedule schedule']);
        expect(response.logs.single, startsWith('schedule → 204'));
      },
    );

    test('an event goes to the first pattern that matches', () async {
      await tester.event('users.u1.create', payload: {r'$id': 'u1'});
      await tester.event('tablesdb.main.tables.orders.rows.r1.update');
      expect(ran, ['user users.u1.create u1', 'order true']);
    });

    test(
      'an event no pattern matches is a 404, never routed by path',
      () async {
        final response = await tester.event('teams.t1.delete');
        expect(response.status, 404);
        expect(response.json, containsPair('type', 'trigger_not_handled'));
        expect(response.errors, ['No onEvent handler matches the event.']);
        expect(response.logs.single, startsWith('event (no handler) → 404'));
        expect(ran, isEmpty);
      },
    );

    test(
      'a schedule without onSchedule is a 404, never routed by path',
      () async {
        final ran = <String>[];
        final response = await testerOf(
          FunctionRouter()..post('/', (_) {
            ran.add('route');
            return const RouteResponse.empty();
          }),
        ).schedule();
        expect(response.status, 404);
        expect(response.errors, ['The function has no onSchedule handler.']);
        expect(ran, isEmpty);
      },
    );

    test('an email without onEmail is a 404, never routed by path', () async {
      final response = await tester.email({'id': 'd1'});
      expect(response.status, 404);
      expect(response.json, containsPair('type', 'trigger_not_handled'));
      expect(response.errors, ['The function has no onEmail handler.']);
      expect(response.logs.single, startsWith('email (no handler) → 404'));
      expect(ran, isEmpty);
    });

    test('an email goes to onEmail, outside the router middleware', () async {
      final seen = <String>[];
      final response = await testerOf(
        FunctionRouter(logRequests: true)
          ..use(requireUser())
          ..post('/', (_) {
            seen.add('route');
            return const RouteResponse.empty();
          })
          ..onEmail(
            (req) {
              final headers = req.context.req.headers;
              seen.add(
                '${req.trigger.name} ${headers.emailId} '
                '${headers.emailRecipient} ${req.attributes['seen']} '
                '${req.executionId} ${req.pattern}',
              );
              return const RouteResponse.empty();
            },
            middleware: [
              onRequest((req) {
                req.attributes['seen'] = true;
                return null;
              }),
            ],
          ),
      ).email({'id': 'd1'}, recipient: 'support@x.appwrite.email');
      expect(response.status, 204);
      expect(seen, ['email d1 support@x.appwrite.email true null null']);
      expect(response.logs.single, startsWith('email → 204'));
    });

    test(
      'a trigger the router does not know is a 404, never routed by path',
      () async {
        final response = await tester.post(
          '/',
          userId: 'u1',
          headers: {'x-appwrite-trigger': 'webhook'},
        );
        expect(response.status, 404);
        expect(response.json, containsPair('type', 'trigger_not_handled'));
        expect(response.errors, [
          'The router does not know the trigger "webhook".',
        ]);
        expect(
          response.logs.single,
          startsWith('trigger webhook (not handled) → 404'),
        );
        expect(ran, isEmpty);
      },
    );

    test(
      'a pattern matches the events it begins, the most specific wins',
      () async {
        final ran = <String>[];
        RouteHandler mark(String name) => (_) {
          ran.add(name);
          return const RouteResponse.empty();
        };
        final tester = testerOf(
          FunctionRouter()
            ..onEvent('users', mark('users'))
            ..onEvent('users.*', mark('users.*'))
            ..onEvent('users.*.update', mark('update'))
            ..onEvent('users.u1.update', mark('u1 update'))
            ..onEvent('users.*.update.email', mark('email')),
        );

        await tester.event('users.u2.create');
        await tester.event('users.u2.update.name');
        await tester.event('users.u1.update.name');
        await tester.event('users.u1.update.email');
        expect(ran, ['users.*', 'update', 'u1 update', 'email']);

        expect(EventPattern.parse('users.*').matches('users'), isFalse);
        expect(EventPattern.parse('users.*').matches('teams.t1'), isFalse);
      },
    );

    test('an equally specific pattern added first wins', () async {
      final ran = <String>[];
      await testerOf(
        FunctionRouter()
          ..onEvent('users.*.create', (_) {
            ran.add('first');
            return const RouteResponse.empty();
          })
          ..onEvent('users.u1.*', (_) {
            ran.add('second');
            return const RouteResponse.empty();
          }),
      ).event('users.u1.create');
      expect(ran, ['first']);
    });

    test('a second schedule or email handler throws', () {
      final router = FunctionRouter()
        ..onSchedule((_) => const RouteResponse.empty())
        ..onEmail((_) => const RouteResponse.empty());
      expect(
        () => router.onSchedule((_) => const RouteResponse.empty()),
        throwsStateError,
      );
      expect(
        () => router.onEmail((_) => const RouteResponse.empty()),
        throwsStateError,
      );
      expect(
        () =>
            router.onEvent('users..create', (_) => const RouteResponse.empty()),
        throwsArgumentError,
      );
    });

    test('a failing trigger is logged and answered 500', () async {
      final response = await testerOf(
        FunctionRouter()..onSchedule((_) => throw StateError('db down')),
      ).schedule();
      expect(response.status, 500);
      expect(
        response.errors.first,
        'Unhandled error in schedule: Bad state: db down',
      );
    });
  });

  group('beforeSend', () {
    test(
      'sees every answer: routes, refusals, 404, 405, 500, triggers',
      () async {
        final tester = testerOf(
          FunctionRouter()
            ..beforeSend(
              (req, res) => res.withHeaders({'x-hook': '${res.status}'}),
            )
            ..get('/ok', handler)
            ..get('/guarded', handler, middleware: [requireUser()])
            ..get('/boom', (_) => throw StateError('x'))
            ..onSchedule((_) => const RouteResponse.empty()),
        );
        for (final (response, status) in [
          (await tester.get('/ok'), 200),
          (await tester.get('/guarded'), 401),
          (await tester.get('/nothing'), 404),
          (await tester.delete('/ok'), 405),
          (await tester.get('/boom'), 500),
          (await tester.schedule(), 204),
          (await tester.event('users.u1.create'), 404),
        ]) {
          expect(response.status, status);
          expect(response.headers['x-hook'], '$status');
        }
      },
    );

    test('hooks run in order', () async {
      final response = await testerOf(
        FunctionRouter()
          ..beforeSend((req, res) => res.withHeaders({'x-a': '1'}))
          ..beforeSend(
            (req, res) => res.withHeaders({'x-b': res.headers['x-a'] ?? '-'}),
          )
          ..get('/', handler),
      ).get('/');
      expect(response.headers['x-b'], '1');
    });

    test('can give the refusals of the router another body', () async {
      final response = await testerOf(
        FunctionRouter()
          ..beforeSend(
            (req, response) => switch (response.body) {
              {'type': 'bad_request', 'message': final String message} =>
                RouteResponse.json(
                  {'code': 'invalid_input', 'details': message},
                  status: response.status,
                  headers: response.headers,
                ),
              _ => response,
            },
          )
          ..post('/', (req) => throw const RouteError.badRequest('no title')),
      ).post('/');
      expect(response.status, 400);
      expect(response.json, {'code': 'invalid_input', 'details': 'no title'});
    });

    test('a hook that throws gives a 500 no hook sees', () async {
      final response = await testerOf(
        FunctionRouter()
          ..beforeSend((req, res) => throw StateError('hook'))
          ..get('/', handler),
      ).get('/');
      expect(response.status, 500);
      expect(response.errors.first, contains('hook'));
    });

    test('a mounted router cannot have one', () {
      expect(
        () => FunctionRouter().mount(
          '/v1',
          FunctionRouter()..beforeSend((req, res) => res),
        ),
        throwsArgumentError,
      );
    });
  });

  group('pipeline', () {
    test('is composed once per route, again after use', () async {
      var built = 0;
      Middleware counting() => (next) {
        built++;
        return next;
      };
      final router = FunctionRouter()
        ..use(counting())
        ..get('/', handler);
      final tester = testerOf(router);
      await tester.get('/');
      await tester.get('/');
      expect(built, 1);
      router.use((next) => next);
      await tester.get('/');
      expect(built, 2);
    });

    test('a middleware that throws while composing is a 500', () async {
      final response = await testerOf(
        FunctionRouter()
          ..use((next) => throw StateError('compose'))
          ..get('/', handler),
      ).get('/');
      expect(response.status, 500);
      expect(response.errors.first, contains('compose'));
    });
  });

  test('routes lists every route, mounted ones included', () {
    final router = FunctionRouter()
      ..get('/a', handler)
      ..mount('/v1', FunctionRouter()..post('/b/:id', handler));
    expect(router.routes, [
      (method: HttpMethod.get, pattern: '/a'),
      (method: HttpMethod.post, pattern: '/v1/b/:id'),
    ]);
  });

  group('dispatch', () {
    test('serves a function that builds its context itself', () async {
      final router = FunctionRouter()..get('/a', handler);
      final response = await FunctionTester(
        (context) => AppwriteContext.handle(context, (ctx) {
          ctx.log('before');
          return router.dispatch(ctx);
        }),
      ).get('/a');
      expect(response.logs, ['before']);
      expect(response.json, {'pattern': '/a', 'params': {}});
    });
  });
}
