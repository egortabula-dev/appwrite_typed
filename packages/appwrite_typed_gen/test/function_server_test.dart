import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/src/deploy.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:test/test.dart';

/// What creating a function fails with when the server answers 401 with
/// [message].
Future<String> _refusal(String message) async {
  final http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => http.close(force: true));
  http.listen((request) async {
    await request.drain<void>();
    request.response
      ..statusCode = 401
      ..write(jsonEncode({'message': message}));
    unawaited(request.response.close());
  });
  final server = HttpFunctionServer(
    endpoint: 'http://127.0.0.1:${http.port}/v1',
    project: 'p',
    apiKey: 'k',
  );
  try {
    await server.createFunction({
      'functionId': 'reports',
      'scopes': ['rows.read', 'executions.read'],
    });
  } on GenerationException catch (error) {
    return '$error';
  }
  fail('expected a refusal');
}

void main() {
  test(
    'a key that cannot give the function its scopes is told which',
    () async {
      // The answer of Appwrite 2.8.0.
      final refusal = await _refusal(
        'An API key cannot grant scopes it does not hold.',
      );
      expect(
        refusal,
        contains(
          'The API key needs every scope it gives the function: rows.read, '
          'executions.read.',
        ),
      );
      expect(refusal, isNot(contains('functions.write')));
    },
  );

  test('any other 401 names the scopes of the command', () async {
    expect(
      await _refusal('The API key is missing scopes.'),
      contains('needs the functions.read and functions.write scopes'),
    );
  });
}
