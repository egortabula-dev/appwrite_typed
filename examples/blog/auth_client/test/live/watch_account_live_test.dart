// Checks, against a real Appwrite server, that a client that watches its
// account learns what happens to it elsewhere without asking.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account,
// blocks and unblocks it, and deletes it afterwards.

import 'dart:async';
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
  final userId = AuthUserId('watched-$run');
  final email = 'test-watched-$run@example.com';
  const password = 'first-Passw0rd';

  // Two devices of one account. Only the tablet watches.
  final phone = _device();
  final tablet = _device();
  final problems = <WatchException>[];
  late StreamSubscription<WatchException> watching;

  Future<void> signIn(AuthClient device) async => _right(
    await device
        .signInWithEmailPassword(email: email, password: password)
        .run(),
  );

  Future<void> setActive({required bool active}) async => expect(
    await _asServer(
      'PATCH',
      '/users/${userId.value}/status',
      apiKey,
      body: {'status': active},
    ),
    200,
  );

  /// Waits for the state of the tablet to be a [S].
  Future<S> tabletIs<S extends AuthUserState>([
    bool Function(S state)? where,
  ]) => tablet.state
      .where((state) => state is S && (where?.call(state) ?? true))
      .cast<S>()
      .first
      .timeout(const Duration(seconds: 15));

  /// Gives the connection the time to open.
  Future<void> settle() => Future<void>.delayed(const Duration(seconds: 2));

  setUpAll(() async {
    final created = await _asServer(
      'POST',
      '/users',
      apiKey,
      body: {'userId': userId.value, 'email': email, 'password': password},
    );
    expect(created, 201);
    watching = tablet.watchAccount().listen(problems.add);
    await signIn(phone);
    await signIn(tablet);
    await settle();
  });

  tearDownAll(() async {
    await watching.cancel();
    await phone.close();
    await tablet.close();
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('a name changed on another device arrives', () async {
    _right(await phone.updateName(name: 'Ann').run());

    final state = await tabletIs<SignedIn<AuthUser>>(
      (state) => state.user.name == const Option.of('Ann'),
    );

    expect(state.isConfirmed, isTrue);
  });

  _scenario('a label set by the server arrives', () async {
    await _asServer(
      'PUT',
      '/users/${userId.value}/labels',
      apiKey,
      body: {
        'labels': ['premium'],
      },
    );

    await tabletIs<SignedIn<AuthUser>>(
      (state) => state.user.labels.contains(AuthLabel.premium),
    );
  });

  _scenario('a session ended on another device signs out at once', () async {
    _right(await phone.signOutOtherSessions().run());

    await tabletIs<SignedOut<AuthUser>>();

    expect(phone.state.value, isA<SignedIn<AuthUser>>());
  });

  _scenario('signing in again is watched as well', () async {
    await signIn(tablet);
    await settle();
    _right(await phone.signOutEverywhere().run());

    await tabletIs<SignedOut<AuthUser>>();
  });

  _scenario('a blocked account signs out at once', () async {
    await signIn(tablet);
    await settle();
    await setActive(active: false);

    await tabletIs<SignedOut<AuthUser>>();
    await setActive(active: true);
  });

  test('nothing went wrong meanwhile', () => expect(problems, isEmpty));
}

AuthClient _device() {
  final client = Client().setEndpoint(_endpoint).setProject('testproject');
  return AuthClient(
    account: Account(client),
    realtime: Realtime(client),
    teams: Teams(client),
  );
}
