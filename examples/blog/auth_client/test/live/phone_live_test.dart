// Checks signing in by a code sent by SMS against a real Appwrite server.
//
// Skipped unless APPWRITE_API_KEY is set. Uses only the mock number of the
// test project, for which the server sends no SMS and takes a fixed code.
// The key deletes the account afterwards. Skipped too when the server has no
// SMS provider: it refuses even mock numbers then.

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

/// The ids of the accounts that have [phone], as the server lists them.
Future<List<String>> _accountsWithPhone(String phone, String apiKey) async {
  final query = jsonEncode({
    'method': 'equal',
    'attribute': 'phone',
    'values': [phone],
  });
  final client = HttpClient();
  try {
    final request = await client.openUrl(
      'GET',
      Uri.parse('$_endpoint/users').replace(
        queryParameters: {
          'queries[]': [query],
        },
      ),
    );
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey);
    final response = await request.close();
    final page =
        jsonDecode(await utf8.decodeStream(response)) as Map<String, dynamic>;
    return [
      for (final user in page['users'] as List<dynamic>)
        (user as Map<String, dynamic>)[r'$id'] as String,
    ];
  } finally {
    client.close();
  }
}

/// The mock number of the test project and its code. No SMS is sent.
const _mockPhone = '+16665552791';
const _mockCode = '233217';

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final auth = AuthClient(
    realtime: Realtime(Client()),
    teams: Teams(Client()),
    account: Account(Client().setEndpoint(_endpoint).setProject('testproject')),
  );
  final created = <String>{};
  var smsAvailable = true;

  /// Runs [body] unless the server turned out to have no SMS provider.
  void phoneScenario(String description, Future<void> Function() body) =>
      _scenario(description, () async {
        if (!smsAvailable) {
          markTestSkipped('the server has no SMS provider');
          return;
        }
        await body();
      });

  // A code asked for a number nobody has creates its account, and the
  // challenge does not say which: the accounts are found by the number.
  Future<PhoneSignInChallenge<AuthUserId>> send() async {
    final challenge = _right(
      await auth.sendPhoneSignInCode(phone: _mockPhone).run(),
    );
    created.addAll(await _accountsWithPhone(_mockPhone, apiKey));
    return challenge;
  }

  tearDownAll(() async {
    await auth.close();
    created.addAll(await _accountsWithPhone(_mockPhone, apiKey));
    for (final id in created) {
      await _asServer('DELETE', '/users/$id', apiKey);
    }
  });

  // The mock number has one code for every token, and a server of 2.8
  // checks a code against the tokens of the account oldest first: while an
  // older token of the number lives, a newer one is not redeemed. So the
  // scenarios keep using the first challenge until it signs in.
  PhoneSignInChallenge<AuthUserId>? first;

  _scenario('a server without an SMS provider says so, and a server with one '
      'sends the code', () async {
    final result = await auth.sendPhoneSignInCode(phone: _mockPhone).run();

    result.match(
      (failure) {
        if (_isLimit(failure)) throw const _Limited();
        expect(failure, isA<RequestSignInSmsUnavailable>());
        smsAvailable = false;
        markTestSkipped('the server has no SMS provider');
      },
      (challenge) {
        first = challenge;
        expect(challenge.expiresAt.isAfter(DateTime.now()), isTrue);
      },
    );
  });

  phoneScenario('a number that is not one is rejected', () async {
    expect(
      _left(await auth.sendPhoneSignInCode(phone: 'not-a-number').run()),
      isA<RequestSignInRejected>(),
    );
  });

  phoneScenario('a wrong code signs nobody in', () async {
    final challenge = first ??= await send();

    expect(
      _left(await auth.signInWithPhoneCode(challenge, code: '000000').run()),
      isA<SignInInvalidToken>(),
    );
    expect(auth.state.value, isNot(isA<SignedIn<AuthUser>>()));
  });

  phoneScenario('the code signs in, and the account has the phone, '
      'confirmed', () async {
    final challenge = first ?? await send();

    final user = _right(
      await auth.signInWithPhoneCode(challenge, code: _mockCode).run(),
    );

    expect(challenge.tokenId, isNot(user.id.value));
    expect(user.phone, const Some(_mockPhone));
    expect(user.isPhoneVerified, isTrue);
    expect(user.email, const Option<String>.none());
    expect(auth.state.value, isA<SignedIn<AuthUser>>());
    final session = _right(await auth.getSessions().run()).single;
    expect(session.isCurrent, isTrue);
    printOnFailure('session provider: ${session.provider}');
  });

  phoneScenario('a code asked again for the same number signs in to the '
      'same account', () async {
    final state = auth.state.value;
    if (state is! SignedIn<AuthUser>) {
      markTestSkipped('the scenario before did not sign in');
      return;
    }
    final signedIn = state.user.id;
    _right(await auth.signOut().run());

    final challenge = await send();
    final user = _right(
      await auth.signInWithPhoneCode(challenge, code: _mockCode).run(),
    );
    _right(await auth.signOut().run());

    expect(user.id, signedIn);
  });

  // The phone of an account that signed in another way. The mock number can
  // belong to one account only, so these scenarios come after the ones
  // above, in the same file, and start by deleting their account.
  final run = DateTime.now().millisecondsSinceEpoch;
  const password = 'first-Passw0rd';
  final owner = AuthUserId('phone-owner-$run');
  final other = AuthUserId('phone-other-$run');
  final second = AuthClient(
    realtime: Realtime(Client()),
    teams: Teams(Client()),
    account: Account(Client().setEndpoint(_endpoint).setProject('testproject')),
  );
  PhoneVerificationChallenge<AuthUserId>? pending;

  phoneScenario('a guest is told nobody is signed in', () async {
    for (final id in created) {
      await _asServer('DELETE', '/users/$id', apiKey);
    }
    for (final id in [owner, other]) {
      expect(
        await _asServer(
          'POST',
          '/users',
          apiKey,
          body: {
            'userId': id.value,
            'email': '${id.value}@example.com',
            'password': password,
          },
        ),
        201,
      );
      created.add(id.value);
    }

    expect(
      _left(await auth.sendPhoneVerificationCode().run()),
      isA<RequestPhoneVerificationNotSignedIn>(),
    );
  });

  phoneScenario('an account without a phone cannot verify one', () async {
    _right(
      await auth
          .signInWithEmailPassword(
            email: '${owner.value}@example.com',
            password: password,
          )
          .run(),
    );

    expect(
      _left(await auth.sendPhoneVerificationCode().run()),
      isA<RequestPhoneVerificationNoPhone>(),
    );
  });

  phoneScenario('the phone is not changed with a wrong password or to what '
      'is not a number', () async {
    expect(
      _left(
        await auth.updatePhone(phone: _mockPhone, password: 'wrong-pass').run(),
      ),
      isA<UpdateAuthUserWrongPassword>(),
    );
    expect(
      _left(
        await auth.updatePhone(phone: 'nope', password: password).run(),
      ),
      isA<UpdateAuthUserRejected>(),
    );
  });

  phoneScenario('the phone is set with the password and is not confirmed '
      'yet', () async {
    final user = _right(
      await auth.updatePhone(phone: _mockPhone, password: password).run(),
    );

    expect(user.phone, const Some(_mockPhone));
    expect(user.isPhoneVerified, isFalse);
    expect(
      (auth.state.value as SignedIn<AuthUser>).user.phone,
      const Some(_mockPhone),
    );
  });

  phoneScenario('another account cannot take the same phone', () async {
    _right(
      await second
          .signInWithEmailPassword(
            email: '${other.value}@example.com',
            password: password,
          )
          .run(),
    );

    expect(
      _left(
        await second.updatePhone(phone: _mockPhone, password: password).run(),
      ),
      isA<UpdateAuthUserAlreadyExists>(),
    );
  });

  phoneScenario('a code is sent, and a wrong one verifies nothing', () async {
    final challenge = _right(await auth.sendPhoneVerificationCode().run());
    pending = challenge;

    expect(challenge.userId, owner);
    expect(challenge.expiresAt.isAfter(DateTime.now()), isTrue);
    expect(
      _left(
        await auth
            .confirmPhoneVerificationCode(challenge, code: '000000')
            .run(),
      ),
      isA<ConfirmPhoneVerificationInvalidToken>(),
    );
    expect(
      (auth.state.value as SignedIn<AuthUser>).user.isPhoneVerified,
      isFalse,
    );
  });

  phoneScenario(
    'the right code verifies the phone and it is announced',
    () async {
      _right(
        await auth
            .confirmPhoneVerificationCode(pending!, code: _mockCode)
            .run(),
      );

      expect(
        (auth.state.value as SignedIn<AuthUser>).user.isPhoneVerified,
        isTrue,
      );
    },
  );

  phoneScenario('a verified phone is not verified again', () async {
    expect(
      _left(await auth.sendPhoneVerificationCode().run()),
      isA<RequestPhoneVerificationAlreadyVerified>(),
    );
    await second.close();
  });
}
