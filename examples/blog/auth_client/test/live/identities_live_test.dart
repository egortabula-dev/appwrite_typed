// Checks the identities of an account against a real Appwrite server.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates a test account and
// deletes it afterwards. An identity can be made only by signing in through
// a provider, so the scenario that reads one uses an account that did so by
// hand before, when the server has one, and only reads: it removes nothing.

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

/// The id of a user that has an identity, when the server has one.
Future<String?> _linkedUser(String apiKey) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.parse('$_endpoint/users/identities'),
    );
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey);
    final response = await request.close();
    final body =
        jsonDecode(await utf8.decodeStream(response)) as Map<String, dynamic>;
    return switch (body['identities']) {
      [{'userId': final String userId}, ...] => userId,
      _ => null,
    };
  } finally {
    client.close();
  }
}

/// A one-time secret for [userId], made with the server key.
Future<String> _secretFor(String userId, String apiKey) async {
  final client = HttpClient();
  try {
    final request = await client.postUrl(
      Uri.parse('$_endpoint/users/$userId/tokens'),
    );
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey)
      ..contentType = ContentType.json;
    request.write(jsonEncode({'length': 64, 'expire': 60}));
    final response = await request.close();
    final body =
        jsonDecode(await utf8.decodeStream(response)) as Map<String, dynamic>;
    return body['secret'] as String;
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
  final auth = device();
  final linked = device();

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('identities-$run');
  final email = 'test-identities-$run@example.com';
  const password = 'first-Passw0rd';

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
    await linked.signOut().run();
    await auth.close();
    await linked.close();
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('a guest is told nobody is signed in', () async {
    expect(
      _left(await auth.getIdentities().run()),
      isA<GetIdentitiesNotSignedIn>(),
    );
    expect(
      _left(
        await auth.removeIdentity(identityId: const IdentityId('any')).run(),
      ),
      isA<RemoveIdentityNotSignedIn>(),
    );
  });

  _scenario('an account that signed in with a password has no identities, '
      'and an unknown one is not found', () async {
    _right(
      await auth
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );

    expect(_right(await auth.getIdentities().run()), isEmpty);
    expect(
      _left(
        await auth
            .removeIdentity(identityId: const IdentityId('no-such-identity'))
            .run(),
      ),
      isA<RemoveIdentityNotFound>(),
    );
  });

  _scenario('an account that signed in through a provider has its identity, '
      'with typed fields', () async {
    final linkedId = await _linkedUser(apiKey);
    if (linkedId == null) {
      markTestSkipped(
        'no account on the server has signed in through a '
        'provider',
      );
      return;
    }
    _right(
      await linked
          .signInWithCustomToken(
            userId: AuthUserId(linkedId),
            secret: await _secretFor(linkedId, apiKey),
          )
          .run(),
    );

    final identities = _right(await linked.getIdentities().run());

    expect(identities, isNotEmpty);
    final identity = identities.first;
    expect(identity.userId, AuthUserId(linkedId));
    expect(identity.provider, isNotEmpty);
    expect(identity.providerUid, isNotEmpty);
    expect(identity.id.value, isNotEmpty);
    expect(identity.linkedAt.isBefore(DateTime.now()), isTrue);
    expect(identity.toString(), isNot(contains('gho_')));
    printOnFailure('$identity');
  });
}
