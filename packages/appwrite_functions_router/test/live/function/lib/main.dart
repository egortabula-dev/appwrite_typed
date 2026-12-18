// The function the live test deploys: one route per behaviour to check on
// the server.
import 'dart:convert';

import 'package:appwrite_functions_router/appwrite_functions_router.dart';

/// The hook of recipes.md, "Answer browsers: CORS", of the agent skill: it is
/// checked here as it is written there.
void allowOrigins(
  FunctionRouter router,
  Set<String> origins, {
  String headers = 'content-type, authorization',
}) {
  router.beforeSend((req, response) {
    final origin = req.header('origin');
    if (origin == null || !origins.contains(origin)) return response;
    final allow = {'access-control-allow-origin': origin, 'vary': 'origin'};
    final preflight =
        req.method == HttpMethod.options &&
        req.header('access-control-request-method') != null;
    // The router answered 405 with the methods the path does take.
    if (preflight && response.status == 405) {
      return RouteResponse.empty(
        headers: {
          ...allow,
          'access-control-allow-methods': response.headers['allow'] ?? '',
          'access-control-allow-headers': headers,
          'access-control-max-age': '600',
        },
      );
    }
    return response.withHeaders(allow);
  });
}

final router = _routes();

FunctionRouter _routes() {
  final router = FunctionRouter(logRequests: true);
  allowOrigins(router, {'https://app.test'});
  return router
    ..get(
      '/items/:id',
      (req) => RouteResponse.json({'id': req.param('id'), 'path': req.path}),
    )
    ..post('/items', (req) => RouteResponse.json(req.jsonMap, status: 201))
    ..delete('/items/:id', (req) => const RouteResponse.empty())
    ..get('/list', (req) => const RouteResponse.json(['a', 'b']))
    ..get(
      '/echo',
      (req) => RouteResponse.json({
        'custom': req.header('x-custom'),
        'query': req.query,
        'method': req.method.value,
        'trigger': req.trigger.name,
        'user': req.userId,
        'execution': req.executionId,
        'hasJwt': req.userJwt != null,
        'authorization': req.header('authorization'),
      }),
    )
    ..get('/fail', (req) => throw StateError('boom'))
    ..get(
      '/quota',
      (req) => throw const RouteError(
        429,
        body: {'limit': 10},
        headers: {'retry-after': '60'},
      ),
    )
    ..get(
      '/unavailable',
      (req) => throw const RouteError(503, body: {'retry': 1}),
    )
    ..get('/redirect', (req) => const RouteResponse.redirect('https://x.test'))
    // Three events, 700 ms apart.
    ..get('/stream', (req) => RouteResponse.events(_ticks(req)))
    ..get(
      '/stream/text',
      (req) => RouteResponse.stream(
        _ticks(req).map((event) => utf8.encode('${event.data};')),
        headers: {'content-type': 'text/plain'},
      ),
    )
    ..get(
      '/stream/refused',
      (req) => RouteResponse.events(
        _ticks(req, failure: const RouteError(429, body: {'limit': 1})),
      ),
    )
    ..get(
      '/stream/broken',
      (req) => RouteResponse.events(_ticks(req, failure: 'boom', after: 1)),
    )
    ..post(
      '/webhook',
      (req) {
        final signed = [
          for (final name in const [
            'x-appwrite-webhook-id',
            'x-appwrite-webhook-signature-256',
          ])
            if (req.header(name) != null) name,
        ];
        req.log('webhook of ${req.jsonMap[r'$id']}, signed by $signed');
        return const RouteResponse.empty();
      },
      middleware: [
        requireBasicAuth(username: 'appwrite', password: 'live-password'),
      ],
    )
    ..onSchedule((req) {
      req.context.log('scheduled');
      return const RouteResponse.empty();
    })
    ..onEvent('users.*.create', (req) {
      req.context.log('user created ${req.jsonMap[r'$id']}');
      return const RouteResponse.empty();
    })
    ..onEvent('tablesdb.*.tables.*.rows.*.create', (req) {
      req.context.log('row event ${req.event}');
      return const RouteResponse.empty();
    })
    ..onEvent('users.*', (req) {
      req.context.log('user event ${req.event}');
      return const RouteResponse.empty();
    });
}

/// Events 0, 1 and 2, or [failure] thrown [after] so many of them.
Stream<ServerEvent> _ticks(
  RouteRequest req, {
  Object? failure,
  int after = 0,
}) async* {
  for (var i = 0; i < 3; i++) {
    if (failure != null && i == after) throw failure;
    if (i > 0) await Future<void>.delayed(const Duration(milliseconds: 700));
    yield ServerEvent('$i');
  }
  req.log('all ticks sent');
}

Future<dynamic> main(dynamic context) => router.handle(context);
