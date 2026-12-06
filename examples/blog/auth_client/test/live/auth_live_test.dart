// Checks the generated auth client against a real Appwrite server: signing
// up, in and out with an email and a password, the stream of the state, and
// what a user changes about the account.
//
// Skipped unless APPWRITE_API_KEY is set. The key is used only to label the
// test account and to delete it afterwards: the client itself works as a
// user would, with a session.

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

/// Calls the server API on behalf of the key.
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
  // One client for the whole file: it keeps the session cookie, as the
  // application does.
  final client = Client().setEndpoint(_endpoint).setProject('testproject');
  final auth = AuthClient(
    realtime: Realtime(client),
    teams: Teams(client),
    account: Account(client),
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('auth-$run');
  final email = 'test-$run@example.com';
  final movedEmail = 'test-$run-moved@example.com';
  const password = 'first-Passw0rd';
  const newPassword = 'second-Passw0rd';

  // What signs the account in right now. A scenario that changes one of them
  // may be skipped for the rate limit of the server, so the scenarios after
  // it use what is true, not what was planned.
  var currentEmail = email;
  var currentPassword = password;

  final states = <AuthUserState>[];
  final listening = auth.state.listen(states.add);

  tearDownAll(() async {
    await listening.cancel();
    await auth.signOut().run();
    await auth.close();
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('before anything, the state is unknown', () async {
    expect(auth.state.value, isA<AuthUnknown<AuthUser>>());
  });

  _scenario(
    'restore answers None for a guest and announces signed out',
    () async {
      final user = _right(await auth.restore().run());

      expect(user, const Option<AuthUser>.none());
      expect(auth.state.value, isA<SignedOut<AuthUser>>());
    },
  );

  _scenario('signing up creates an account and signs nobody in', () async {
    final signedUp = await auth
        .signUp(
          email: email,
          password: password,
          name: const Option.of('Test User'),
          userId: Option.of(userId),
        )
        .run();
    if (signedUp case Left(value: SignUpRateLimited())) {
      // The server lets one address sign up ten times an hour. The rest of
      // the file still needs the account, so the key creates it.
      await _asServer(
        'POST',
        '/users',
        apiKey,
        body: {
          'userId': userId.value,
          'email': email,
          'password': password,
          'name': 'Test User',
        },
      );
      markTestSkipped('the server limits sign-ups to ten an hour');
      return;
    }
    final user = _right(signedUp);

    expect(user.id, userId);
    expect(user.name, const Option.of('Test User'));
    expect(user.email, Option.of(email));
    expect(user.phone, const Option<String>.none());
    expect(user.isEmailVerified, isFalse);
    expect(user.hasMfa, isFalse);
    expect(user.isActive, isTrue);
    expect(user.labels, isEmpty);
    expect(user.prefs.theme, const KnownValue(AuthTheme.light));
    expect(user.prefs.locale, const Option<String>.none());
    expect(user.prefs.onboarded, isFalse);
    expect(
      DateTime.now().toUtc().difference(user.registeredAt).inMinutes.abs(),
      lessThan(10),
    );
    expect(auth.state.value, isA<SignedOut<AuthUser>>());
  });

  _scenario('signing up is refused for a taken email, a wrong address and a '
      'short password', () async {
    final taken = _left(
      await auth.signUp(email: email, password: password).run(),
    );
    final notAnAddress = _left(
      await auth.signUp(email: 'not-an-address', password: password).run(),
    );
    final short = _left(
      await auth.signUp(email: 'short-$email', password: '1234567').run(),
    );

    expect(short, isA<SignUpInvalidPassword>());
    if (taken is SignUpRateLimited || notAnAddress is SignUpRateLimited) {
      markTestSkipped('the server limits sign-ups to ten an hour');
      return;
    }
    expect(taken, isA<SignUpAlreadyExists>());
    expect(notAnAddress, isA<SignUpRejected>());
    expect(short, isA<SignUpInvalidPassword>());
  });

  _scenario('a wrong password and an unknown email are both invalid '
      'credentials', () async {
    final wrongPassword = _left(
      await auth
          .signInWithEmailPassword(email: email, password: 'wrong-password')
          .run(),
    );
    final unknownEmail = _left(
      await auth
          .signInWithEmailPassword(
            email: 'nobody-$email',
            password: password,
          )
          .run(),
    );

    expect(wrongPassword, isA<SignInInvalidCredentials>());
    expect(unknownEmail, isA<SignInInvalidCredentials>());
    expect(auth.state.value, isA<SignedOut<AuthUser>>());
  });

  _scenario('signing in returns the account and announces it', () async {
    final user = _right(
      await auth
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );

    expect(user.id, userId);
    expect(
      auth.state.value,
      isA<SignedIn<AuthUser>>().having((s) => s.user.id, 'id', userId),
    );
  });

  _scenario('signing in again while signed in is refused', () async {
    final failure = _left(
      await auth
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );

    expect(failure, isA<SignInAlreadySignedIn>());
  });

  _scenario('a client started later restores the session, as on the splash '
      'screen', () async {
    final later = AuthClient(
      realtime: Realtime(client),
      teams: Teams(client),
      account: Account(client),
    );

    final user = _right(await later.restore().run());
    final state = later.state.value;
    await later.close();

    expect(user.map((user) => user.id), Option.of(userId));
    expect(state, isA<SignedIn<AuthUser>>());
  });

  _scenario('the sessions are described with typed fields', () async {
    final sessions = _right(await auth.getSessions().run());

    final session = sessions.single;
    expect(session.userId, userId);
    expect(session.kind, SessionKind.emailPassword);
    expect(session.isCurrent, isTrue);
    expect(session.factors, {'password'});
    expect(session.expiresAt.isAfter(DateTime.now()), isTrue);
  });

  _scenario('the name is changed and announced', () async {
    final user = _right(await auth.updateName(name: 'Renamed User').run());

    expect(user.name, const Option.of('Renamed User'));
    expect(
      auth.state.value,
      isA<SignedIn<AuthUser>>().having(
        (s) => s.user.name,
        'name',
        const Option.of('Renamed User'),
      ),
    );
  });

  _scenario('the preferences are set and cleared, typed', () async {
    final set = _right(
      await auth
          .updatePrefs(
            (prefs) => prefs.copyWith(
              theme: const KnownValue(AuthTheme.dark),
              locale: const Option.of('ru'),
              onboarded: true,
            ),
          )
          .run(),
    );
    final cleared = _right(
      await auth
          .updatePrefs((prefs) => prefs.copyWith(locale: const Option.none()))
          .run(),
    );

    expect(set.prefs.theme, const KnownValue(AuthTheme.dark));
    expect(set.prefs.locale, const Option.of('ru'));
    expect(set.prefs.onboarded, isTrue);
    expect(cleared.prefs.theme, const KnownValue(AuthTheme.dark));
    expect(cleared.prefs.locale, const Option<String>.none());
    expect(cleared.prefs.onboarded, isTrue);
  });

  _scenario(
    'labels set on the server arrive typed, unknown ones apart',
    () async {
      final status = await _asServer(
        'PUT',
        '/users/${userId.value}/labels',
        apiKey,
        body: {
          'labels': ['admin', 'beta'],
        },
      );

      final user = _right(await auth.restore().run()).toNullable()!;

      expect(status, 200);
      expect(user.labels, {AuthLabel.admin});
      expect(user.unknownLabels, {'beta'});
    },
  );

  _scenario(
    'the password is changed only with the right current one',
    () async {
      final wrong = _left(
        await auth
            .updatePassword(
              newPassword: newPassword,
              currentPassword: 'wrong-password',
            )
            .run(),
      );
      final short = _left(
        await auth
            .updatePassword(newPassword: 'short', currentPassword: password)
            .run(),
      );
      final changed = await auth
          .updatePassword(newPassword: newPassword, currentPassword: password)
          .run();
      if (changed.isRight()) currentPassword = newPassword;

      expect(wrong, isA<UpdateAuthUserWrongPassword>());
      expect(short, isA<UpdateAuthUserInvalidPassword>());
      expect(_right(changed).id, userId);
    },
  );

  _scenario('the email is changed with the current password', () async {
    final wrong = _left(
      await auth
          .updateEmail(email: movedEmail, password: 'wrong-password')
          .run(),
    );
    final result = await auth
        .updateEmail(email: movedEmail, password: currentPassword)
        .run();
    if (result.isRight()) currentEmail = movedEmail;
    final moved = _right(result);

    expect(wrong, isA<UpdateAuthUserWrongPassword>());
    expect(moved.email, Option.of(movedEmail));
  });

  _scenario(
    'signing out announces it, and restore then answers None',
    () async {
      final result = await auth.signOut().run();
      final stateAfter = auth.state.value;
      final user = _right(await auth.restore().run());
      final again = await auth.signOut().run();

      expect(result, const Right<SignOutException, Unit>(unit));
      expect(stateAfter, isA<SignedOut<AuthUser>>());
      expect(user, const Option<AuthUser>.none());
      expect(again, const Right<SignOutException, Unit>(unit));
    },
  );

  _scenario('the email and the password that are current sign in', () async {
    final user = _right(
      await auth
          .signInWithEmailPassword(
            email: currentEmail,
            password: currentPassword,
            duration: const Option.of(Duration(minutes: 5)),
          )
          .run(),
    );
    final session = _right(await auth.getSessions().run()).single;

    expect(user.id, userId);
    expect(
      session.expiresAt.difference(DateTime.now()).inMinutes,
      lessThanOrEqualTo(5),
    );
  });

  _scenario('the stream announced every change in order', () async {
    final kinds = [
      for (final state in states)
        switch (state) {
          AuthUnknown() => 'unknown',
          SignedOut() => 'out',
          MfaRequired() => 'mfa',
          SignedIn() => 'in',
        },
    ];

    expect(kinds.first, 'unknown');
    expect(kinds.skip(1).first, 'out');
    expect(kinds, containsAllInOrder(['unknown', 'out', 'in', 'out', 'in']));
    expect(kinds.last, 'in');
  });
}
