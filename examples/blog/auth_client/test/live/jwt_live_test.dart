// Checks creating a JWT against a real Appwrite server, and that the server
// takes the token for the user.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account
// and deletes it afterwards.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

/// Thrown out of a scenario the server refused for its rate limit.
class _Limited implements Exception {
  const _Limited();
}

bool _isLimit(Object? failure) =>
    '${failure.runtimeType}'.endsWith('RateLimited');

T _right<L, T>(Either<L, T> result) => result.getOrElse(
  (l) =>
      _isLimit(l) ? throw const _Limited() : fail('expected a success, got $l'),
);

L _left<L, T>(Either<L, T> result) => switch (result.swap().getOrElse(
  (r) => fail('expected a failure, got $r'),
)) {
  final failure when _isLimit(failure) => throw const _Limited(),
  final failure => failure,
};

/// A scenario against the server. The server limits how often an address may
/// sign up, ask for a recovery or change a password: about ten times an
/// hour. A scenario that runs into the limit is skipped, not failed.
void _scenario(String description, Future<void> Function() body) =>
    test(description, () async {
      try {
        await body();
      } on _Limited {
        markTestSkipped('the server limits how often this can be asked');
      }
    });

const _endpoint = 'https://appwrite.egortabula.dev/v1';

Future<int> _asServer(
  String method,
  String path,
  String apiKey, {
  Map<String, dynamic>? body,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close();
  }
}

/// Asks the server who [jwt] speaks for: the status and the id of the user.
Future<(int, String?)> _whoIs(String jwt) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse('$_endpoint/account'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-JWT', jwt);
    final response = await request.close();
    final body =
        jsonDecode(await utf8.decodeStream(response)) as Map<String, dynamic>;
    return (response.statusCode, body[r'$id'] as String?);
  } finally {
    client.close();
  }
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final auth = AuthClient(
    realtime: Realtime(Client()),
    teams: Teams(Client()),
    account: Account(Client().setEndpoint(_endpoint).setProject('testproject')),
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('jwt-$run');
  final email = 'test-jwt-$run@example.com';
  const password = 'first-Passw0rd';
  var kept = '';

  setUpAll(() async {
    expect(
      await _asServer(
        'POST',
        '/users',
        apiKey,
        body: {'userId': userId.value, 'email': email, 'password': password},
      ),
      201,
    );
  });

  tearDownAll(() async {
    await auth.close();
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('a guest gets no JWT', () async {
    expect(
      _left(await auth.createJwt().run()),
      isA<CreateJwtNotSignedIn>(),
    );
  });

  _scenario('a JWT says who it is for, lives fifteen minutes by default, '
      'and the server takes it for the user', () async {
    _right(
      await auth
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );

    final jwt = _right(await auth.createJwt().run());
    kept = jwt.value;

    expect(jwt.userId, userId);
    expect(
      jwt.sessionId,
      _right(await auth.getSessions().run()).single.id,
    );
    final left = jwt.expiresAt.difference(DateTime.now());
    expect(left.inSeconds, inInclusiveRange(880, 900));
    expect(await _whoIs(jwt.value), (200, userId.value));
  });

  _scenario('a JWT lives for the lifetime asked for, up to an hour', () async {
    final short = _right(
      await auth.createJwt(lifetime: const Some(Duration(minutes: 1))).run(),
    );
    final long = _right(
      await auth
          .createJwt(lifetime: const Some(AccountAuth.maximumJwtLifetime))
          .run(),
    );

    expect(
      short.expiresAt.difference(DateTime.now()).inSeconds,
      inInclusiveRange(40, 60),
    );
    expect(
      long.expiresAt.difference(DateTime.now()).inSeconds,
      inInclusiveRange(3580, 3600),
    );
    expect(
      _left(
        await auth.createJwt(lifetime: const Some(Duration(hours: 2))).run(),
      ),
      isA<CreateJwtInvalidLifetime>(),
    );
  });

  _scenario('a JWT stops working when its session ends', () async {
    _right(await auth.signOut().run());

    expect((await _whoIs(kept)).$1, 401);
  });
}
