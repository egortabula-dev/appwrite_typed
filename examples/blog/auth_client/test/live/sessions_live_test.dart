// Checks signing out of the other sessions against a real Appwrite server.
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

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  AuthClient device() => AuthClient(
    realtime: Realtime(Client()),
    teams: Teams(Client()),
    account: Account(Client().setEndpoint(_endpoint).setProject('testproject')),
  );
  final phone = device();
  final tablet = device();
  final laptop = device();

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('sessions-$run');
  final email = 'test-sessions-$run@example.com';
  const password = 'first-Passw0rd';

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
    await phone.close();
    await tablet.close();
    await laptop.close();
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('signing out of the other sessions leaves only the current one, '
      'and the other devices find themselves signed out', () async {
    for (final each in [phone, tablet, laptop]) {
      _right(
        await each
            .signInWithEmailPassword(email: email, password: password)
            .run(),
      );
    }
    expect(_right(await phone.getSessions().run()), hasLength(3));

    final ended = _right(await phone.signOutOtherSessions().run());

    expect(ended, 2);
    final left = _right(await phone.getSessions().run()).single;
    expect(left.isCurrent, isTrue);
    expect(phone.state.value, isA<SignedIn<AuthUser>>());
    expect(_right(await tablet.restore().run()), const Option<AuthUser>.none());
    expect(tablet.state.value, isA<SignedOut<AuthUser>>());
    expect(
      _left(await laptop.getSessions().run()),
      isA<GetSessionsNotSignedIn>(),
    );
  });

  _scenario('with no other sessions nothing is ended', () async {
    expect(_right(await phone.signOutOtherSessions().run()), 0);
  });

  _scenario('a guest is told nobody is signed in', () async {
    expect(
      _left(await tablet.signOutOtherSessions().run()),
      isA<SignOutNotSignedIn>(),
    );
  });
}
