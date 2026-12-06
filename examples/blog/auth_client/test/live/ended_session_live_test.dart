// Checks, against a real Appwrite server, that a client notices its session
// was ended on another device.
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

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('ended-$run');
  final email = 'test-ended-$run@example.com';
  const password = 'first-Passw0rd';

  // Two devices of one account.
  final phone = _device();
  final tablet = _device();

  Future<void> signIn(AuthClient device) async => _right(
    await device
        .signInWithEmailPassword(email: email, password: password)
        .run(),
  );

  setUpAll(() async {
    final created = await _asServer(
      'POST',
      '/users',
      apiKey,
      body: {'userId': userId.value, 'email': email, 'password': password},
    );
    expect(created, 201);
    await signIn(phone);
  });

  tearDownAll(() async {
    await phone.close();
    await tablet.close();
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('a session ended on another device is noticed by the next request '
      'about the account', () async {
    await signIn(tablet);
    _right(await phone.signOutOtherSessions().run());
    final before = tablet.state.value;

    final failure = _left(await tablet.updateName(name: 'Ann').run());

    expect(before, isA<SignedIn<AuthUser>>());
    expect(failure, isA<UpdateAuthUserNotSignedIn>());
    expect(tablet.state.value, isA<SignedOut<AuthUser>>());
    expect(phone.state.value, isA<SignedIn<AuthUser>>());
  });

  _scenario('signing out of a session ended on another device succeeds, and '
      'signing in again works', () async {
    await signIn(tablet);
    _right(await phone.signOutOtherSessions().run());

    final result = await tablet.signOut().run();
    final state = tablet.state.value;
    await signIn(tablet);

    expect(result, const Right<SignOutException, Unit>(unit));
    expect(state, isA<SignedOut<AuthUser>>());
    expect(tablet.state.value, isA<SignedIn<AuthUser>>());
  });

  _scenario('a wrong password does not sign out', () async {
    final failure = _left(
      await phone
          .updatePassword(
            newPassword: 'second-Passw0rd',
            currentPassword: 'not-the-Passw0rd',
          )
          .run(),
    );

    expect(failure, isA<UpdateAuthUserWrongPassword>());
    expect(phone.state.value, isA<SignedIn<AuthUser>>());
  });
}

AuthClient _device() => AuthClient(
  realtime: Realtime(Client()),
  teams: Teams(Client()),
  account: Account(Client().setEndpoint(_endpoint).setProject('testproject')),
);
