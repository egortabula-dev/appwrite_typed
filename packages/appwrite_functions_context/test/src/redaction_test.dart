import 'package:appwrite_functions_context/appwrite_functions_context.dart';
import 'package:appwrite_functions_context/testing.dart';
import 'package:test/test.dart';

const _secrets = [
  'secret-key',
  'secret-jwt',
  'Bearer secret-token',
  'session=secret-cookie',
  'secret-shared',
];

AppwriteHeaders _headers() => AppwriteHeaders.fromHeaders({
  'x-appwrite-trigger': 'http',
  'x-appwrite-key': 'secret-key',
  'x-appwrite-user-id': 'user-1',
  'x-appwrite-user-jwt': 'secret-jwt',
  'x-appwrite-execution-id': 'exec-1',
  'authorization': 'Bearer secret-token',
  'cookie': 'session=secret-cookie',
  'content-type': 'application/json',
  'x-function-secret': 'secret-shared',
});

void main() {
  group('AppwriteHeaders.toMap', () {
    test('masks secrets but keeps their names', () {
      final map = _headers().toMap();

      expect(map['apiKey'], AppwriteHeaders.redacted);
      expect(map['userJwt'], AppwriteHeaders.redacted);
      expect(map['authorization'], AppwriteHeaders.redacted);
      expect(map['cookie'], AppwriteHeaders.redacted);
      expect(map['customHeaders'], {
        'x-function-secret': AppwriteHeaders.redacted,
      });
      expect(map['userId'], 'user-1');
      expect(map['executionId'], 'exec-1');
      expect(map['contentType'], 'application/json');
    });

    test('leaves headers that were not sent empty, not masked', () {
      final map = AppwriteHeaders.fromHeaders({}).toMap();

      expect(map['apiKey'], '');
      expect(map['userJwt'], isNull);
      expect(map['authorization'], isNull);
      expect(map['cookie'], isNull);
      expect(map.containsKey('customHeaders'), isFalse);
    });

    test('toString, asMap and asMapNonNull hold no secret', () {
      final headers = _headers();
      addTearDown(() => AppwriteLogger.prettyPrint = true);
      for (final pretty in [true, false]) {
        AppwriteLogger.prettyPrint = pretty;
        final printed = [
          headers.toString(),
          '${headers.asMap}',
          '${headers.asMapNonNull}',
        ];
        for (final text in printed) {
          for (final secret in _secrets) {
            expect(text, isNot(contains(secret)));
          }
          expect(text, contains('x-function-secret'));
        }
      }
    });

    test('the fields still return the raw values', () {
      final headers = _headers();

      expect(headers.apiKey, 'secret-key');
      expect(headers.userJwt, 'secret-jwt');
      expect(headers.authorization, 'Bearer secret-token');
      expect(headers.cookie, 'session=secret-cookie');
      expect(headers.customHeaders, {'x-function-secret': 'secret-shared'});
      expect(headers.all['x-appwrite-key'], 'secret-key');
      expect(headers.value('X-Function-Secret'), 'secret-shared');
    });
  });

  group('AppwriteRequest', () {
    test('logging the request writes no secret', () async {
      final tester = FunctionTester(
        (context) => AppwriteContext.handle(context, (ctx) async {
          ctx
            ..log(ctx.req)
            ..log('headers', ctx.req.headers.toMap());
          return ctx.res.json({
            'key': ctx.req.headers.apiKey,
            'jwt': ctx.req.headers.userJwt,
            'authorization': ctx.req.headers.authorization,
            'shared': ctx.req.headers.value('x-function-secret'),
          });
        }),
      );

      final response = await tester.post(
        '/orders',
        userId: 'user-1',
        userJwt: 'secret-jwt',
        headers: {
          'Authorization': 'Bearer secret-token',
          'Cookie': 'session=secret-cookie',
          'X-Function-Secret': 'secret-shared',
        },
        json: {'note': 'body'},
      );

      final logged = response.logs.join('\n');
      for (final secret in [..._secrets, 'test-key']) {
        expect(logged, isNot(contains(secret)));
      }
      expect(logged, contains('x-function-secret'));
      expect(logged, contains('user-1'));
      expect(response.json, {
        'key': 'test-key',
        'jwt': 'secret-jwt',
        'authorization': 'Bearer secret-token',
        'shared': 'secret-shared',
      });
    });
  });
}
