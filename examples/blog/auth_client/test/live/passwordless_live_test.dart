// Checks signing in without a password against a real Appwrite server: a
// code sent by email, a link sent by email, and an anonymous account.
//
// The codes and the links go out by email, which a test cannot read. For the
// last step the test asks the server for a secret of the account with the
// key: the same kind of secret the email carries, confirmed by the same
// request.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account
// and deletes every account the test made.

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

/// Calls the server API on behalf of the key and returns the JSON it answers.
Future<Map<String, dynamic>> _serverJson(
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
    final text = await utf8.decodeStream(response);
    return text.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(text) as Map<String, dynamic>;
  } finally {
    client.close();
  }
}

final Uri _returnTo = Uri.parse('https://appwrite.egortabula.dev/auth/back');

int _minutesUntil(DateTime moment) =>
    moment.difference(DateTime.now()).inMinutes;

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  AuthClient newClient() => AuthClient(
    realtime: Realtime(Client()),
    teams: Teams(Client()),
    account: Account(
      Client().setEndpoint(_endpoint).setProject('testproject'),
    ),
  );
  final auth = newClient();

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('nopass-$run');
  final email = 'test-nopass-$run@example.com';
  const password = 'first-Passw0rd';
  final toDelete = <String>{userId.value};

  /// A secret the server issues for the account: what the email would carry.
  Future<({String tokenId, String secret})> issuedToken() async {
    final token = await _serverJson(
      'POST',
      '/users/${userId.value}/tokens',
      apiKey,
      body: {'length': 6, 'expire': 300},
    );
    return (
      tokenId: token[r'$id'] as String,
      secret: token['secret'] as String,
    );
  }

  Future<String> issuedSecret() async => (await issuedToken()).secret;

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
    await auth.signOut().run();
    await auth.close();
    for (final id in toDelete) {
      await _asServer('DELETE', '/users/$id', apiKey);
    }
  });

  group('a code sent by email', () {
    // What sending a code for the account answers. Built here as well, so
    // that the scenarios that confirm a code run even when the server
    // refuses to send another one for its rate limit.
    // The code the email carries cannot be read here: the scenarios sign in
    // with a secret the server issues for the account, and name the account
    // in place of the token, which the server takes.
    final challenge = EmailSignInChallenge<AuthUserId>(
      tokenId: userId.value,
      expiresAt: DateTime.now().add(const Duration(minutes: 15)),
      phrase: const Option.none(),
    );

    _scenario('is sent for the account of the email, whatever id is '
        'offered', () async {
      final sent = _right(
        await auth
            .sendSignInCode(
              email: email,
              withPhrase: true,
              userId: Option.of(AuthUserId('offered-$run')),
            )
            .run(),
      );

      final offered = await _asServer(
        'GET',
        '/users/offered-$run',
        apiKey,
      );

      expect(sent.tokenId, isNot(userId.value));
      expect(offered, 404);
      expect(sent.phrase.isSome(), isTrue);
      expect(_minutesUntil(sent.expiresAt), inInclusiveRange(10, 15));
    });

    _scenario('for an email without an account creates the account with '
        'the offered id', () async {
      final wanted = AuthUserId('nopass-new-$run');
      toDelete.add(wanted.value);

      final fresh = _right(
        await auth
            .sendSignInCode(
              email: 'new-$email',
              userId: Option.of(wanted),
            )
            .run(),
      );
      final onServer = await _serverJson(
        'GET',
        '/users/${wanted.value}',
        apiKey,
      );

      expect(fresh.tokenId, isNot(wanted.value));
      expect(onServer['email'], 'new-$email');
      expect(onServer['emailVerification'], isFalse);
    });

    _scenario('does not sign in when the code is wrong', () async {
      final failure = _left(
        await auth.signInWithEmailCode(challenge, code: '000000').run(),
      );

      expect(failure, isA<SignInInvalidToken>());
      expect(auth.state.value, isNot(isA<SignedIn<AuthUser>>()));
    });

    _scenario('signs in with the right code, once', () async {
      final code = await issuedSecret();

      final user = _right(
        await auth.signInWithEmailCode(challenge, code: code).run(),
      );
      final session = _right(await auth.getSessions().run()).single;
      _right(await auth.signOut().run());
      final again = _left(
        await auth.signInWithEmailCode(challenge, code: code).run(),
      );

      expect(user.id, userId);
      expect(session.kind, SessionKind.token);
      expect(session.factors, {'token'});
      expect(again, isA<SignInInvalidToken>());
    });
  });

  group('a link sent by email', () {
    _scenario('is sent to an address of a known host only', () async {
      final sent = _right(
        await auth
            .sendMagicLink(email: email, returnTo: _returnTo, withPhrase: true)
            .run(),
      );
      final elsewhere = _left(
        await auth
            .sendMagicLink(
              email: email,
              returnTo: Uri.parse('https://elsewhere.example/back'),
            )
            .run(),
      );

      expect(_minutesUntil(sent.expiresAt), inInclusiveRange(50, 60));
      expect(sent.phrase.isSome(), isTrue);
      expect(elsewhere, isA<RequestSignInRejected>());
    });

    _scenario('signs in when the address the user came back by is '
        'genuine, and not when it is forged', () async {
      Uri back(String secret) => _returnTo.replace(
        queryParameters: {
          AuthCallback.actionParameter: 'magicLink',
          'userId': userId.value,
          'secret': secret,
        },
      );
      MagicLinkCallback callbackOf(Uri address) =>
          AuthCallback.parse(address).toNullable()! as MagicLinkCallback;

      final forged = _left(
        await auth.signInWithMagicLink(callbackOf(back('forged'))).run(),
      );
      final genuine = await auth
          .signInWithMagicLink(callbackOf(back(await issuedSecret())))
          .run();
      await auth.signOut().run();

      expect(forged, isA<SignInInvalidToken>());
      expect(_right(genuine).id, userId);
    });
  });

  group('a token issued by a server of the application', () {
    _scenario('signs in, and a wrong one does not', () async {
      final issued = await issuedToken();
      final wrong = _left(
        await auth
            .signInWithCustomToken(tokenId: issued.tokenId, secret: 'wrong')
            .run(),
      );
      final right = await auth
          .signInWithCustomToken(tokenId: issued.tokenId, secret: issued.secret)
          .run();
      await auth.signOut().run();

      expect(wrong, isA<SignInInvalidToken>());
      expect(_right(right).id, userId);
    });

    _scenario('signs in with the id of the account in place of the id of '
        'the token, as before 2.8', () async {
      final right = await auth
          .signInWithCustomToken(
            tokenId: userId.value,
            secret: await issuedSecret(),
          )
          .run();
      await auth.signOut().run();

      expect(_right(right).id, userId);
    });
  });

  group('a native provider turned off in the project', () {
    _scenario('is told apart from a bad token', () async {
      final google = await auth.signInWithGoogle(idToken: 'not-a-token').run();
      final apple = await auth
          .signInWithApple(idToken: 'not-a-token', nonce: 'nonce')
          .run();
      if (google.isRight() || apple.isRight()) {
        fail('a token that is not one signed in');
      }
      if (_left(google) is! SignInProviderDisabled) {
        markTestSkipped('native sign-in is turned on for Google');
        return;
      }

      expect(_left(google), isA<SignInProviderDisabled>());
      expect(_left(apple), isA<SignInProviderDisabled>());
    });
  });

  group('a blocked account', () {
    Future<int> setActive({required bool active}) => _asServer(
      'PATCH',
      '/users/${userId.value}/status',
      apiKey,
      body: {'status': active},
    );

    _scenario('is still sent a code', () async {
      await setActive(active: false);

      final sent = await auth.sendSignInCode(email: email).run();
      await setActive(active: true);

      expect(sent.isRight(), isTrue);
    });

    _scenario('is not signed in by a right code', () async {
      await setActive(active: false);
      final code = await issuedSecret();

      final signedIn = await auth
          .signInWithEmailCode(
            EmailSignInChallenge(
              tokenId: userId.value,
              expiresAt: DateTime.now().add(const Duration(minutes: 5)),
              phrase: const Option.none(),
            ),
            code: code,
          )
          .run();
      await setActive(active: true);

      expect(_left(signedIn), isA<SignInBlocked>());
    });
  });

  group('an anonymous account', () {
    final guest = newClient();
    final guestEmail = 'test-anon-$run@example.com';

    tearDownAll(() async {
      await guest.signOut().run();
      await guest.close();
    });

    _scenario('signs in with no email and no name', () async {
      final user = _right(await guest.signInAnonymously().run());
      toDelete.add(user.id.value);
      final session = _right(await guest.getSessions().run()).single;

      expect(user.email, const Option<String>.none());
      expect(user.name, const Option<String>.none());
      expect(user.isEmailVerified, isFalse);
      expect(session.kind, SessionKind.anonymous);
      expect(guest.state.value, isA<SignedIn<AuthUser>>());
    });

    _scenario('cannot sign in anonymously again while signed in', () async {
      final failure = _left(await guest.signInAnonymously().run());

      expect(failure, isA<SignInAlreadySignedIn>());
    });

    _scenario('becomes an ordinary account with the same id once it gets an '
        'email and a password', () async {
      final before = switch (guest.state.value) {
        SignedIn(:final user) => user.id,
        final other => fail('expected a signed-in state, got $other'),
      };

      final converted = _right(
        await guest.updateEmail(email: guestEmail, password: password).run(),
      );
      _right(await guest.signOut().run());
      final signedInAgain = _right(
        await guest
            .signInWithEmailPassword(email: guestEmail, password: password)
            .run(),
      );

      expect(converted.id, before);
      expect(converted.email, Option.of(guestEmail));
      expect(signedInAgain.id, before);
    });
  });
}
