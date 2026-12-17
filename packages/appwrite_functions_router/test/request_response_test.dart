import 'package:appwrite_functions_router/testing.dart';
import 'package:appwrite_functions_router/appwrite_functions_router.dart';
import 'package:test/test.dart';

FunctionTester answering(RouteHandler handler) => FunctionTester(
  (FunctionRouter()
        ..post('/', handler)
        ..get('/', handler))
      .handle,
);

void main() {
  group('body', () {
    final echo = answering(
      (req) => RouteResponse.json({
        'json': req.json,
        'text': req.text,
        'bytes': req.bytes.length,
      }),
    );

    test('an object, an array and a scalar', () async {
      for (final value in [
        {'a': 1},
        [1, 'two'],
        'three',
        4,
      ]) {
        final response = await echo.post('/', json: value);
        expect((response.json! as Map)['json'], value);
      }
    });

    test('no body is null', () async {
      expect((await echo.post('/')).json, {
        'json': null,
        'text': '',
        'bytes': 0,
      });
    });

    test('JSON without a content type', () async {
      final response = await echo.post('/', text: '{"a":1}');
      expect((response.json! as Map)['json'], {'a': 1});
    });

    test('invalid JSON is a bad request', () async {
      final response = await echo.post('/', text: '{nope');
      expect(response.status, 400);
      expect(response.json, {
        'type': 'bad_request',
        'message': 'The request body is not valid JSON.',
      });
    });

    test('jsonMap and jsonList refuse the other shape', () async {
      final map = answering((req) => RouteResponse.json(req.jsonMap));
      expect((await map.post('/', json: {'a': 1})).json, {'a': 1});
      final notMap = await map.post('/', json: [1]);
      expect(notMap.status, 400);
      expect(notMap.json, {
        'type': 'bad_request',
        'message': 'The request body must be a JSON object.',
      });
      expect((await map.post('/')).status, 400);

      final list = answering((req) => RouteResponse.json(req.jsonList));
      expect((await list.post('/', json: [1])).json, [1]);
      expect((await list.post('/', json: {'a': 1})).status, 400);
    });

    test('form reads the fields of a urlencoded body', () async {
      final form = answering((req) => RouteResponse.json(req.form));
      final response = await form.post(
        '/',
        text: 'name=Ann+Lee&city=R%C4%ABga&name=Eve',
        headers: {'content-type': 'application/x-www-form-urlencoded'},
      );
      expect(response.json, {'name': 'Eve', 'city': 'Rīga'});
      final broken = await form.post('/', text: 'a=%zz');
      expect(broken.status, 400);
      expect(broken.json, {
        'type': 'bad_request',
        'message': 'The request body is not a form: it does not decode.',
      });
    });

    test('text and bytes as they came', () async {
      final raw = answering(
        (req) => RouteResponse.json({'text': req.text, 'bytes': req.bytes}),
      );
      final response = await raw.post('/', bytes: [0x72, 0x61, 0x77]);
      expect(response.json, {
        'text': 'raw',
        'bytes': [0x72, 0x61, 0x77],
      });
    });
  });

  group('headers, query and caller', () {
    test('are read from the request', () async {
      final response =
          await answering(
            (req) => RouteResponse.json({
              'key': req.header('IDEMPOTENCY-KEY'),
              'missing': req.header('x-missing'),
              'query': req.query,
              'user': req.userId,
              'jwt': req.userJwt,
              'execution': req.executionId,
              'trigger': req.trigger.name,
              'method': req.method.value,
              'path': req.path,
              'pattern': req.pattern,
            }),
          ).get(
            '/?limit=5',
            headers: {'Idempotency-Key': 'k1'},
            userId: 'u1',
            userJwt: 'jwt1',
          );
      expect(response.json, {
        'key': 'k1',
        'missing': null,
        'query': {'limit': '5'},
        'user': 'u1',
        'jwt': 'jwt1',
        'execution': 'test-execution',
        'trigger': 'http',
        'method': 'GET',
        'path': '/',
        'pattern': '/',
      });
    });
  });

  group('responses', () {
    Future<TestResponse> send(RouteResponse response) =>
        answering((_) => response).get('/');

    test('json, with a status and headers', () async {
      final response = await send(
        const RouteResponse.json([1, 2], status: 201, headers: {'x-a': '1'}),
      );
      expect(response.status, 201);
      expect(response.json, [1, 2]);
      expect(response.headers, {
        'content-type': 'application/json',
        'x-a': '1',
      });
    });

    test('text', () async {
      final response = await send(const RouteResponse.text('hi', status: 202));
      expect(response.status, 202);
      expect(response.text, 'hi');
    });

    test('bytes', () async {
      final response = await send(
        RouteResponse.bytes([1, 2, 3], headers: {'content-type': 'image/png'}),
      );
      expect(response.bytes, [1, 2, 3]);
      expect(response.headers, {'content-type': 'image/png'});
    });

    test('empty is 204 with no body', () async {
      final response = await send(const RouteResponse.empty());
      expect(response.status, 204);
      expect(response.bytes, isEmpty);
    });

    test('redirect', () async {
      final response = await send(
        const RouteResponse.redirect('https://x.test'),
      );
      expect(response.status, 302);
      expect(response.headers['location'], 'https://x.test');
    });

    test('withHeaders replaces a name in any case', () {
      final response = const RouteResponse.json(
        null,
        headers: {'Content-Type': 'a', 'x-b': '1'},
      ).withHeaders({'content-type': 'b'});
      expect(response.headers, {'x-b': '1', 'content-type': 'b'});
      expect(response.type, RouteResponseType.json);
    });

    test('a body JSON cannot encode is a 500', () async {
      final response = await send(RouteResponse.json(Object()));
      expect(response.status, 500);
      expect(response.json, {
        'type': 'internal_error',
        'message': 'Internal error',
      });
      expect(response.errors.first, startsWith('Unhandled error in GET /:'));
    });
  });

  group('errors', () {
    test('a RouteError with a body sends the body as it is', () async {
      final response = await answering(
        (_) => throw const RouteError(
          429,
          body: {'limit': 10},
          headers: {'retry-after': '60'},
        ),
      ).get('/');
      expect(response.status, 429);
      expect(response.json, {'limit': 10});
      expect(response.headers['retry-after'], '60');
      expect(response.errors, isEmpty);
    });

    test('a 5xx RouteError is logged, a 4xx is not', () async {
      final unavailable = await answering(
        (_) => throw const RouteError(503, type: 'maintenance'),
      ).get('/');
      expect(unavailable.status, 503);
      expect(unavailable.errors, [
        'GET / refused with RouteError(503, maintenance)',
      ]);
      expect(
        (await answering((_) => throw const RouteError(409)).get('/')).errors,
        isEmpty,
      );
    });

    test('toResponse is what the router sends', () {
      final response = const RouteError(
        429,
        body: {'limit': 1},
        headers: {'retry-after': '1'},
      ).toResponse();
      expect(response.status, 429);
      expect(response.body, {'limit': 1});
      expect(response.headers, {'retry-after': '1'});
      expect(response.type, RouteResponseType.json);
    });

    test('a RouteError without a body sends the default one', () async {
      final response = await answering(
        (_) => throw const RouteError(422, type: 'invalid_period'),
      ).get('/');
      expect(response.status, 422);
      expect(response.json, {
        'type': 'invalid_period',
        'message': 'Unprocessable entity',
      });
    });

    test('a subclass of RouteError', () async {
      final response = await answering(
        (req) async => throw ReportNotFound('r1'),
      ).get('/');
      expect(response.status, 404);
      expect(response.json, {
        'type': 'report_not_found',
        'message': 'No report r1',
      });
    });

    test('the named refusals', () {
      expect(const RouteError.badRequest().status, 400);
      expect(const RouteError.unauthorized().status, 401);
      expect(const RouteError.forbidden().status, 403);
      expect(const RouteError.notFound().responseBody, {
        'type': 'not_found',
        'message': 'Not found',
      });
    });

    for (final (name, thrower) in <(String, RouteHandler)>[
      ('an exception', (_) => throw const FormatException('secret detail')),
      ('an error', (_) => throw StateError('secret detail')),
      (
        'an async throw',
        (_) async {
          await Future<void>.delayed(Duration.zero);
          throw Exception('secret detail');
        },
      ),
    ]) {
      test('$name is a 500 that tells nothing', () async {
        final response = await answering(thrower).get('/');
        expect(response.status, 500);
        expect(response.json, {
          'type': 'internal_error',
          'message': 'Internal error',
        });
        expect(response.text, isNot(contains('secret')));
        expect(response.errors, hasLength(2));
        expect(response.errors.first, contains('secret detail'));
        expect(response.errors.last, contains('request_response_test.dart'));
      });
    }
  });

  group('logging', () {
    test('log and error write to their own execution', () async {
      // Arrange
      final tester = answering((req) {
        req
          ..log('Opened', {'id': 1})
          ..error('Failed');
        return const RouteResponse.empty();
      });

      // Act
      final response = await tester.get('/');

      // Assert
      expect(response.logs, ['Opened', contains('"id": 1')]);
      expect(response.errors, ['Failed']);
    });

    test('executions that run together keep their own lines', () async {
      // Arrange
      final tester = answering((req) async {
        final name = req.query['name'];
        req.log('start $name');
        await Future<void>.delayed(const Duration(milliseconds: 5));
        req.log('end $name');
        return const RouteResponse.empty();
      });

      // Act
      final [a, b] = await Future.wait([
        tester.get('/', query: {'name': 'a'}),
        tester.get('/', query: {'name': 'b'}),
      ]);

      // Assert
      expect(a.logs, ['start a', 'end a']);
      expect(b.logs, ['start b', 'end b']);
    });
  });
}

final class ReportNotFound extends RouteError {
  ReportNotFound(String id)
    : super(404, type: 'report_not_found', message: 'No report $id');
}
