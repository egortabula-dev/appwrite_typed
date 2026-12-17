// Checks email verification and password recovery against a real Appwrite
// server.
//
// The codes and the links go out by email, which a test cannot read. So the
// test checks everything up to the letter and everything a wrong code or a
// forged link gets; the last step with the real code is checked by hand.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account,
// marks its email verified and deletes it afterwards.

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

/// An address on the host of the server itself: the only host the project
/// accepts in a link without registering a platform.
final Uri _returnTo = Uri.parse('https://appwrite.egortabula.dev/auth/back');

/// An address the project does not know.
final Uri _elsewhere = Uri.parse('https://elsewhere.example/back');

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

/// How far [moment] is from now, in minutes.
int _minutesUntil(DateTime moment) =>
    moment.difference(DateTime.now()).inMinutes;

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
  final userId = AuthUserId('verify-$run');
  final email = 'test-$run@example.com';
  const password = 'first-Passw0rd';

  AuthCallback forged(String action) => AuthCallback.parse(
    _returnTo.replace(
      queryParameters: {
        AuthCallback.actionParameter: action,
        'userId': userId.value,
        'secret': 'forged',
      },
    ),
  ).getOrElse(() => fail('the address was not read as a callback'));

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
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  group('password recovery, with nobody signed in', () {
    _scenario(
      'a code is sent for the account, with a phrase when asked',
      () async {
        final challenge = _right(
          await auth.sendRecoveryCode(email: email, withPhrase: true).run(),
        );
        final plain = _right(await auth.sendRecoveryCode(email: email).run());

        expect(challenge.tokenId, isNot(userId.value));
        expect(challenge.phrase.isSome(), isTrue);
        expect(_minutesUntil(challenge.expiresAt), inInclusiveRange(10, 15));
        expect(plain.phrase, const Option<String>.none());
      },
    );

    _scenario('an email nobody registered gets the same answer', () async {
      final challenge = _right(
        await auth.sendRecoveryCode(email: 'nobody-$email').run(),
      );
      final confirmed = _left(
        await auth
            .confirmRecoveryCode(
              challenge,
              code: '123456',
              newPassword: 'another-Passw0rd',
            )
            .run(),
      );

      expect(challenge.tokenId, isNot(userId.value));
      expect(_minutesUntil(challenge.expiresAt), inInclusiveRange(10, 15));
      expect(confirmed, isA<ConfirmRecoveryInvalidToken>());
    });

    _scenario('a wrong code and a short password are refused', () async {
      final challenge = _right(await auth.sendRecoveryCode(email: email).run());

      final wrongCode = _left(
        await auth
            .confirmRecoveryCode(
              challenge,
              code: '000000',
              newPassword: 'another-Passw0rd',
            )
            .run(),
      );
      final shortPassword = _left(
        await auth
            .confirmRecoveryCode(
              challenge,
              code: '000000',
              newPassword: 'short',
            )
            .run(),
      );

      expect(wrongCode, isA<ConfirmRecoveryInvalidToken>());
      expect(shortPassword, isA<ConfirmRecoveryInvalidPassword>());
    });

    _scenario('a link is sent to an address of a known host only', () async {
      final expiresAt = _right(
        await auth.sendRecoveryLink(email: email, returnTo: _returnTo).run(),
      );
      final elsewhere = _left(
        await auth.sendRecoveryLink(email: email, returnTo: _elsewhere).run(),
      );

      expect(_minutesUntil(expiresAt), inInclusiveRange(50, 60));
      expect(elsewhere, isA<RequestRecoveryRejected>());
    });

    _scenario('a forged link does not change the password', () async {
      final callback = forged('recoverPassword');

      final failure = _left(
        await auth
            .confirmRecovery(
              callback as RecoveryCallback,
              newPassword: 'another-Passw0rd',
            )
            .run(),
      );
      final stillTheOldPassword = await auth
          .signInWithEmailPassword(email: email, password: password)
          .run();

      expect(failure, isA<ConfirmRecoveryInvalidToken>());
      expect(_right(stillTheOldPassword).id, userId);
    });
  });

  group('email verification, signed in', () {
    setUpAll(() async {
      // Signed in already unless the scenario above was skipped.
      if (auth.state.value is! SignedIn<AuthUser>) {
        await auth
            .signInWithEmailPassword(email: email, password: password)
            .run();
      }
    });

    _scenario('the account starts unverified', () async {
      final user = _right(await auth.restore().run()).toNullable()!;

      expect(user.isEmailVerified, isFalse);
    });

    _scenario('a code is sent, with a phrase when asked', () async {
      final challenge = _right(
        await auth.sendEmailVerificationCode(withPhrase: true).run(),
      );

      expect(challenge.userId, userId);
      expect(challenge.phrase.isSome(), isTrue);
      expect(_minutesUntil(challenge.expiresAt), inInclusiveRange(10, 15));
    });

    _scenario('a wrong code is refused', () async {
      final challenge = _right(await auth.sendEmailVerificationCode().run());

      final failure = _left(
        await auth
            .confirmEmailVerificationCode(challenge, code: '000000')
            .run(),
      );

      expect(failure, isA<ConfirmEmailVerificationInvalidToken>());
    });

    _scenario('a link is sent to an address of a known host only', () async {
      final expiresAt = _right(
        await auth.sendEmailVerificationLink(returnTo: _returnTo).run(),
      );
      final elsewhere = _left(
        await auth.sendEmailVerificationLink(returnTo: _elsewhere).run(),
      );

      expect(_minutesUntil(expiresAt), inInclusiveRange(50, 60));
      expect(elsewhere, isA<RequestEmailVerificationRejected>());
    });

    _scenario('a forged link is refused', () async {
      final callback = forged('verifyEmail');

      final failure = _left(
        await auth
            .confirmEmailVerification(callback as EmailVerificationCallback)
            .run(),
      );

      expect(failure, isA<ConfirmEmailVerificationInvalidToken>());
    });

    _scenario('once the email is verified, asking again says so', () async {
      final marked = await _asServer(
        'PATCH',
        '/users/${userId.value}/verification',
        apiKey,
        body: {'emailVerification': true},
      );

      final user = _right(await auth.restore().run()).toNullable()!;
      final code = _left(await auth.sendEmailVerificationCode().run());
      final link = _left(
        await auth.sendEmailVerificationLink(returnTo: _returnTo).run(),
      );

      expect(marked, 200);
      expect(user.isEmailVerified, isTrue);
      expect(code, isA<RequestEmailVerificationAlreadyVerified>());
      expect(link, isA<RequestEmailVerificationAlreadyVerified>());
    });

    _scenario('a guest cannot ask for a verification', () async {
      _right(await auth.signOut().run());

      final failure = _left(await auth.sendEmailVerificationCode().run());

      expect(failure, isA<RequestEmailVerificationNotSignedIn>());
    });
  });
}
