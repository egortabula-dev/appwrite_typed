// The function the live test deploys: one route per behaviour to check on
// the server.
import 'package:appwrite_functions_router/appwrite_functions_router.dart';

final router = FunctionRouter(logRequests: true)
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

Future<dynamic> main(dynamic context) => router.handle(context);
