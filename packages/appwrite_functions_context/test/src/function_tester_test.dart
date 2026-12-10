import 'dart:convert';

import 'package:appwrite_functions_context/appwrite_functions_context.dart';
import 'package:appwrite_functions_context/testing.dart';
import 'package:test/test.dart';

/// Answers with what it saw, so the tests read the context back.
Future<dynamic> echo(dynamic context) =>
    AppwriteContext.handle(context, (ctx) async {
      ctx.log('seen ${ctx.req.methodName} ${ctx.req.path}');
      return ctx.res.json({
        'method': ctx.req.method.value,
        'methodName': ctx.req.methodName,
        'path': ctx.req.path,
        'query': ctx.req.query,
        'queryString': ctx.req.queryString,
        'text': ctx.req.bodyText,
        'json': ctx.req.bodyJson,
        'trigger': ctx.req.headers.trigger.value,
        'event': ctx.req.headers.event,
        'userId': ctx.req.headers.userId,
        'custom': ctx.req.headers.value('X-Custom'),
        'contentType': ctx.req.headers.contentType,
      });
    });

void main() {
  const tester = FunctionTester(echo);

  Future<Map<String, dynamic>> seen(Future<TestResponse> response) async =>
      (await response).json! as Map<String, dynamic>;

  group('FunctionTester', () {
    test('sends a GET with its path, query and headers', () async {
      final response = await tester.get(
        '/reports/a%2Fb?limit=10',
        query: {'offset': '5'},
        headers: {'X-Custom': 'yes'},
      );

      expect(response.status, 200);
      expect(response.headers['content-type'], 'application/json');
      expect(response.logs, ['seen GET /reports/a%2Fb']);
      expect(response.errors, isEmpty);
      expect(response.json, {
        'method': 'GET',
        'methodName': 'GET',
        'path': '/reports/a%2Fb',
        'query': {'limit': '10', 'offset': '5'},
        'queryString': 'limit=10&offset=5',
        'text': '',
        'json': <String, dynamic>{},
        'trigger': 'HTTP',
        'event': null,
        'userId': null,
        'custom': 'yes',
        'contentType': null,
      });
    });

    test('sends a JSON body with its content type', () async {
      final body = await seen(
        tester.post('/reports', json: {'period': 'week'}, userId: 'u1'),
      );

      expect(body['json'], {'period': 'week'});
      expect(body['text'], '{"period":"week"}');
      expect(body['contentType'], 'application/json');
      expect(body['userId'], 'u1');
    });

    test('sends text and bytes as they are', () async {
      expect((await seen(tester.put('/', text: 'plain')))['text'], 'plain');
      expect(
        (await seen(tester.patch('/', bytes: utf8.encode('raw'))))['text'],
        'raw',
      );
    });

    test('refuses two bodies', () {
      expect(() => tester.post('/', json: {}, text: ''), throwsArgumentError);
    });

    test('sends a method HttpMethod does not know', () async {
      final body = await seen(tester.send('propfind', '/'));

      expect(body['methodName'], 'PROPFIND');
      expect(body['method'], 'GET');
    });

    test('runs a schedule and an event', () async {
      final schedule = await seen(tester.schedule());
      expect(schedule['trigger'], 'SCHEDULE');
      expect(schedule['method'], 'POST');
      expect(schedule['path'], '/');

      final event = await seen(
        tester.event('users.u1.create', payload: {r'$id': 'u1'}),
      );
      expect(event['trigger'], 'EVENT');
      expect(event['event'], 'users.u1.create');
      expect(event['json'], {r'$id': 'u1'});
    });

    test('runs an email as Appwrite sends it', () async {
      final response =
          await FunctionTester(
            (context) => AppwriteContext.handle(context, (ctx) {
              final headers = ctx.req.headers;
              return ctx.res.json({
                'trigger': headers.trigger.name,
                'method': ctx.req.methodName,
                'path': ctx.req.path,
                'emailId': headers.emailId,
                'recipient': headers.emailRecipient,
                'domain': headers.emailDomain,
                'executionId': headers.executionId,
                'contentType': headers.contentType,
                'body': latin1.decode(ctx.req.bodyBinary),
              });
            }),
          ).email(
            {'id': 'd1', 'subject': 'Hi'},
            attachments: {
              'attachment-0': [0, 255],
            },
            recipient: 'support@fn-proj.appwrite.email',
          );

      final body = response.json! as Map<String, dynamic>;
      expect(body['trigger'], 'email');
      expect(body['method'], 'POST');
      expect(body['path'], '/');
      expect(body['emailId'], 'd1');
      expect(body['recipient'], 'support@fn-proj.appwrite.email');
      expect(body['domain'], 'fn-proj.appwrite.email');
      expect(body['executionId'], isEmpty);
      expect(
        body['contentType'],
        'multipart/form-data; boundary=appwrite-email-test-boundary',
      );
      expect(
        body['body'],
        '--appwrite-email-test-boundary\r\n'
        'Content-Disposition: form-data; name="email"\r\n'
        'Content-Type: application/json\r\n\r\n'
        '{"id":"d1","subject":"Hi"}\r\n'
        '--appwrite-email-test-boundary\r\n'
        'Content-Disposition: form-data; name="attachment-0"\r\n'
        'Content-Type: application/octet-stream\r\n\r\n'
        '\x00\xff\r\n'
        '--appwrite-email-test-boundary--\r\n',
      );
    });

    test('says so when the function answers with no response', () {
      expect(
        FunctionTester((context) => {'not': 'a response'}).get('/'),
        throwsStateError,
      );
    });

    test('passes on what the function throws', () {
      expect(
        FunctionTester((context) => throw StateError('boom')).get('/'),
        throwsStateError,
      );
    });

    test('collects errors apart from logs', () async {
      final response = await FunctionTester(
        (context) => AppwriteContext.handle(context, (ctx) {
          ctx.error('broken', {'id': 1});
          return ctx.res.empty();
        }),
      ).get('/');

      expect(response.status, 204);
      expect(response.bytes, isEmpty);
      expect(response.logs, isEmpty);
      expect(response.errors, ['broken', '{\n  "id": 1\n}']);
    });
  });

  group('AppwriteResponse through the runtime', () {
    Future<TestResponse> answer(dynamic Function(AppwriteResponse res) build) =>
        FunctionTester(
          (context) =>
              AppwriteContext.handle(context, (ctx) async => build(ctx.res)),
        ).get('/');

    test('json sends any JSON value with headers', () async {
      final list = await answer(
        (res) => res.json(['a', 1], statusCode: 201, headers: {'x-a': '1'}),
      );
      expect(list.status, 201);
      expect(list.json, ['a', 1]);
      expect(list.headers, {'content-type': 'application/json', 'x-a': '1'});

      final scalar = await answer((res) => res.json(null));
      expect(scalar.text, 'null');
    });

    test('json keeps a content type it was given', () async {
      final response = await answer(
        (res) => res.json(
          {'a': 1},
          headers: {'Content-Type': 'application/problem+json'},
        ),
      );
      expect(response.headers, {'content-type': 'application/problem+json'});
    });

    test('empty and redirect send headers', () async {
      final empty = await answer((res) => res.empty(headers: {'x-a': '1'}));
      expect(empty.status, 204);
      expect(empty.headers, {'x-a': '1'});

      final redirect = await answer(
        (res) => res.redirect('https://x.test', headers: {'x-a': '1'}),
      );
      expect(redirect.status, 302);
      expect(redirect.headers, {'x-a': '1', 'location': 'https://x.test'});
    });
  });

  group('AppwriteRequest', () {
    test('reads a body that is not UTF-8 as empty text', () async {
      final response = await FunctionTester(
        (context) => AppwriteContext.handle(
          context,
          (ctx) => ctx.res.json({
            'text': ctx.req.bodyText,
            'bytes': ctx.req.bodyBinary.length,
          }),
        ),
      ).post('/', bytes: [0xff, 0xfe]);

      expect(response.json, {'text': '', 'bytes': 2});
    });
  });

  group('AppwriteHeaders', () {
    test('all keeps every header by lowercase name', () {
      final headers = AppwriteHeaders.fromHeaders({
        'X-Appwrite-Trigger': 'http',
        'Idempotency-Key': 'k1',
        'accept': 'application/json',
      });

      expect(headers.all, {
        'x-appwrite-trigger': 'http',
        'idempotency-key': 'k1',
        'accept': 'application/json',
      });
      expect(headers.value('IDEMPOTENCY-KEY'), 'k1');
      expect(headers.value('accept'), 'application/json');
      expect(headers.value('missing'), isNull);
      expect(() => headers.all['a'] = 'b', throwsUnsupportedError);
    });
  });

  group('HttpMethodExtension.tryParse', () {
    test('knows every method, in any case, and nothing else', () {
      for (final method in HttpMethod.values) {
        expect(HttpMethodExtension.tryParse(method.value), method);
        expect(
          HttpMethodExtension.tryParse(method.value.toLowerCase()),
          method,
        );
      }
      expect(HttpMethodExtension.tryParse('PROPFIND'), isNull);
      expect(HttpMethodExtension.tryParse(null), isNull);
      expect(HttpMethodExtension.parse('PROPFIND'), HttpMethod.get);
    });
  });

  group('FunctionTester with variables', () {
    test('gives the context the variables it was given', () async {
      // Arrange
      final tester = FunctionTester(
        (context) => AppwriteContext.handle(
          context,
          (ctx) => ctx.res.text(ctx.env.variable('REPORTS_REGION') ?? 'none'),
        ),
        environment: const {'REPORTS_REGION': 'eu'},
      );

      // Act
      final response = await tester.get('/');

      // Assert
      expect(response.text, 'eu');
    });
  });
}
