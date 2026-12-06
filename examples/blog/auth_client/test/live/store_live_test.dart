// Checks the kept account of AuthStore against a real Appwrite server: what
// the next launch of the application shows.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account,
// ends its sessions, blocks it and deletes it afterwards.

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

/// Lets the listener that writes to the store run.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  // One device: the session and the store outlive the AuthClient, as they
  // outlive a launch of the application.
  final account = Account(
    Client().setEndpoint(_endpoint).setProject('testproject'),
  );
  final store = InMemoryAuthStore();
  final launches = <AuthClient>[];
  AuthClient launch() {
    final client = AuthClient(
      realtime: Realtime(account.client),
      teams: Teams(account.client),
      account: account,
      store: Some(store),
    );
    launches.add(client);
    return client;
  }

  /// What [client] announces while [body] runs.
  Future<List<String>> announced(
    AuthClient client,
    Future<void> Function() body,
  ) async {
    final seen = <String>[];
    final listening = client.state.listen(
      (state) => seen.add(switch (state) {
        AuthUnknown() => 'unknown',
        SignedOut() => 'out',
        MfaRequired() => 'mfa',
        SignedIn(:final user, :final isConfirmed) =>
          '${user.name.toNullable()} ${isConfirmed ? 'confirmed' : 'kept'}',
      }),
    );
    await body();
    await _settle();
    await listening.cancel();
    return seen;
  }

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('store-$run');
  final email = 'test-store-$run@example.com';
  const password = 'first-Passw0rd';

  setUpAll(() async {
    expect(
      await _asServer(
        'POST',
        '/users',
        apiKey,
        body: {
          'userId': userId.value,
          'email': email,
          'password': password,
          'name': 'First name',
        },
      ),
      201,
    );
  });

  tearDownAll(() async {
    for (final client in launches) {
      await client.close();
    }
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('signing in keeps the account', () async {
    final first = launch();

    _right(
      await first
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );
    await _settle();

    expect(store.kept.isSome(), isTrue);
    expect(store.kept.toNullable(), contains(userId.value));
    expect(store.kept.toNullable(), isNot(contains(password)));
  });

  _scenario('the next launch shows the kept account at once and then what '
      'the server says, with the name changed meanwhile', () async {
    expect(
      await _asServer(
        'PATCH',
        '/users/${userId.value}/name',
        apiKey,
        body: {'name': 'Second name'},
      ),
      200,
    );
    final next = launch();

    final seen = await announced(
      next,
      () async => _right(await next.restore().run()),
    );

    expect(seen, ['unknown', 'First name kept', 'Second name confirmed']);
    expect(store.kept.toNullable(), contains('Second name'));
  });

  _scenario('a launch after the session was ended elsewhere shows the kept '
      'account, then signs out and forgets it', () async {
    expect(
      await _asServer('DELETE', '/users/${userId.value}/sessions', apiKey),
      204,
    );
    final next = launch();

    final seen = await announced(
      next,
      () async => _right(await next.restore().run()),
    );

    expect(seen, ['unknown', 'Second name kept', 'out']);
    expect(store.kept, const Option<String>.none());
  });

  _scenario('a launch of a blocked account shows the kept account, then '
      'signs out and forgets it', () async {
    final signedIn = launch();
    _right(
      await signedIn
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );
    await _settle();
    expect(
      await _asServer(
        'PATCH',
        '/users/${userId.value}/status',
        apiKey,
        body: {'status': false},
      ),
      200,
    );
    final next = launch();

    final seen = await announced(next, () async {
      expect(
        _left(await next.restore().run()),
        isA<GetAuthUserBlocked>(),
      );
    });

    expect(seen, ['unknown', 'Second name kept', 'out']);
    expect(store.kept, const Option<String>.none());
  });
}
