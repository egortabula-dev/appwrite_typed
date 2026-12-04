// Checks one session, refreshing it, push targets, memberships and
// deactivating the account against a real Appwrite server.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account
// and a team for it, and deletes both afterwards.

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
    account: Account(Client().setEndpoint(_endpoint).setProject('testproject')),
  );
  final auth = device();
  final guest = device();

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('extras-$run');
  final teamId = 'extras-team-$run';
  final email = 'test-extras-$run@example.com';
  const password = 'first-Passw0rd';
  var hasTeam = false;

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
    // A team with the account in it. The key may lack the scope for teams.
    final team = await _asServer(
      'POST',
      '/teams',
      apiKey,
      body: {'teamId': teamId, 'name': 'Extras team'},
    );
    if (team == 201) {
      hasTeam =
          await _asServer(
            'POST',
            '/teams/$teamId/memberships',
            apiKey,
            body: {
              'userId': userId.value,
              'roles': ['editor', 'reviewer'],
            },
          ) ==
          201;
    }
  });

  tearDownAll(() async {
    await auth.close();
    await guest.close();
    await _asServer('DELETE', '/teams/$teamId', apiKey);
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('a guest is told nobody is signed in', () async {
    expect(
      _left(await guest.getSession().run()),
      isA<GetSessionNotSignedIn>(),
    );
    expect(
      _left(await guest.getMemberships().run()),
      isA<GetMembershipsNotSignedIn>(),
    );
    expect(
      _left(await guest.registerPushTarget(token: 'any').run()),
      isA<PushTargetNotSignedIn>(),
    );
    expect(
      _left(await guest.deactivateAccount().run()),
      isA<DeactivateAccountNotSignedIn>(),
    );
  });

  _scenario('one session is read, the current one by default, and an '
      'unknown one is not found', () async {
    _right(
      await auth
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );
    final listed = _right(await auth.getSessions().run()).single;

    final current = _right(await auth.getSession().run());
    final byId = _right(
      await auth.getSession(sessionId: Some(listed.id)).run(),
    );

    expect(current.id, listed.id);
    expect(current.isCurrent, isTrue);
    expect(current.kind, SessionKind.emailPassword);
    expect(byId.id, listed.id);
    expect(
      _left(
        await auth
            .getSession(sessionId: const Some(SessionId('no-such-session')))
            .run(),
      ),
      isA<GetSessionNotFound>(),
    );
  });

  _scenario(
    'a session is refreshed, and an unknown one is not found',
    () async {
      final before = _right(await auth.getSession().run());

      final refreshed = _right(await auth.refreshSession().run());

      expect(refreshed.id, before.id);
      expect(refreshed.expiresAt.isBefore(before.expiresAt), isFalse);
      expect(
        _left(
          await auth
              .refreshSession(sessionId: const Some(SessionId('no-such-one')))
              .run(),
        ),
        isA<RefreshSessionNotFound>(),
      );
    },
  );

  _scenario('the teams of the account come with its roles', () async {
    if (!hasTeam) {
      expect(_right(await auth.getMemberships().run()), isEmpty);
      markTestSkipped('the key cannot make a team');
      return;
    }

    final membership = _right(await auth.getMemberships().run()).single;

    expect(membership.teamId, TeamId(teamId));
    expect(membership.teamName, 'Extras team');
    expect(membership.userId, userId);
    expect(membership.roles, {'editor', 'reviewer'});
    expect(membership.isConfirmed, isTrue);
    expect(membership.joinedAt.isSome(), isTrue);
  });

  _scenario(
    'a push target is registered, gets a new token and is removed',
    () async {
      final registered = _right(
        await auth.registerPushTarget(token: 'token-one-$run').run(),
      );

      expect(registered.userId, userId);
      expect(registered.token, 'token-one-$run');
      expect(registered.isExpired, isFalse);
      expect(registered.providerId, const Option<String>.none());
      // The same token again is the same target.
      expect(
        _right(await auth.registerPushTarget(token: 'token-one-$run').run()).id,
        registered.id,
      );
      expect(
        _left(
          await auth
              .registerPushTarget(
                token: 'token-other-$run',
                targetId: Some(registered.id),
              )
              .run(),
        ),
        isA<PushTargetAlreadyExists>(),
      );

      final updated = _right(
        await auth
            .updatePushTarget(targetId: registered.id, token: 'token-two-$run')
            .run(),
      );

      expect(updated.id, registered.id);
      expect(updated.token, 'token-two-$run');
      _right(await auth.removePushTarget(targetId: registered.id).run());
      expect(
        _left(await auth.removePushTarget(targetId: registered.id).run()),
        isA<PushTargetNotFound>(),
      );
      expect(
        _left(
          await auth
              .updatePushTarget(targetId: registered.id, token: 'x')
              .run(),
        ),
        isA<PushTargetNotFound>(),
      );
    },
  );

  _scenario('deactivating blocks the account and signs out', () async {
    _right(await auth.deactivateAccount().run());

    expect(auth.state.value, isA<SignedOut<AuthUser>>());
    expect(
      _left(
        await device()
            .signInWithEmailPassword(email: email, password: password)
            .run(),
      ),
      isA<SignInBlocked>(),
    );
    // The server drops the session of the device along with the block.
    expect(
      _right(await auth.restore().run()),
      const Option<AuthUser>.none(),
    );
  });
}
