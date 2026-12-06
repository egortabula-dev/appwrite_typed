// Checks what a blocked account gets from a real Appwrite server.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account,
// blocks and unblocks it, and deletes it afterwards.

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

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final client = Client().setEndpoint(_endpoint).setProject('testproject');
  final auth = AuthClient(
    realtime: Realtime(client),
    teams: Teams(client),
    account: Account(client),
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('blocked-$run');
  final email = 'test-blocked-$run@example.com';
  const password = 'first-Passw0rd';

  Future<int> setActive({required bool active}) => _asServer(
    'PATCH',
    '/users/${userId.value}/status',
    apiKey,
    body: {'status': active},
  );

  setUpAll(() async {
    final created = await _asServer(
      'POST',
      '/users',
      apiKey,
      body: {'userId': userId.value, 'email': email, 'password': password},
    );
    expect(created, 201);
  });

  tearDownAll(() async {
    await auth.close();
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('an account blocked while signed in is reported as blocked by '
      'everything it asks', () async {
    _right(
      await auth
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );
    expect(await setActive(active: false), 200);

    // Any request about the account tells, not only `restore`.
    final before = auth.state.value;
    _left(await auth.getSessions().run());
    final after = auth.state.value;
    final restored = _left(await auth.restore().run());
    final renamed = _left(await auth.updateName(name: 'Blocked').run());
    final sessions = _left(await auth.getSessions().run());
    final verification = _left(await auth.sendEmailVerificationCode().run());
    final signedOut = _left(await auth.signOut().run());

    expect(before, isA<SignedIn<AuthUser>>());
    expect(after, isA<SignedOut<AuthUser>>());
    expect(restored, isA<GetAuthUserBlocked>());
    expect(renamed, isA<UpdateAuthUserBlocked>());
    expect(sessions, isA<GetSessionsBlocked>());
    expect(verification, isA<RequestEmailVerificationBlocked>());
    expect(signedOut, isA<SignOutBlocked>());
    expect(auth.state.value, isA<SignedOut<AuthUser>>());
  });

  _scenario('a blocked account cannot sign in, and can again once it is '
      'unblocked', () async {
    final fresh = AuthClient(
      realtime: Realtime(Client()),
      teams: Teams(Client()),
      account: Account(
        Client().setEndpoint(_endpoint).setProject('testproject'),
      ),
    );

    final blocked = _left(
      await fresh
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );
    expect(await setActive(active: true), 200);
    final unblocked = await fresh
        .signInWithEmailPassword(email: email, password: password)
        .run();
    await fresh.signOut().run();
    await fresh.close();

    expect(blocked, isA<SignInBlocked>());
    expect(_right(unblocked).isActive, isTrue);
  });

  _scenario('a session from before the block works again after it', () async {
    final state = auth.state.value;
    final again = await auth
        .signInWithEmailPassword(email: email, password: password)
        .run();
    final restored = _right(await auth.restore().run());

    expect(state, isA<SignedOut<AuthUser>>());
    expect(_left(again), isA<SignInAlreadySignedIn>());
    expect(restored.isSome(), isTrue);
    expect(auth.state.value, isA<SignedIn<AuthUser>>());
  });
}
