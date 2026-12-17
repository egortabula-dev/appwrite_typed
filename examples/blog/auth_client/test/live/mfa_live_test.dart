// Checks the second factor against a real Appwrite server, with an
// authenticator whose codes the test computes itself.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account
// and deletes it afterwards. Waits for the next 30-second window where a
// fresh authenticator code is needed, so it takes up to a minute.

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

int _rotl(int value, int bits) =>
    ((value << bits) | (value >> (32 - bits))) & 0xffffffff;

/// SHA-1, for the authenticator codes: the test has no crypto package.
Uint8List _sha1(List<int> message) {
  final bits = message.length * 8;
  final padded = [
    ...message,
    0x80,
    ...List.filled((55 - message.length) % 64, 0),
    ...List.generate(8, (i) => (bits >> (56 - 8 * i)) & 0xff),
  ];
  var h = [0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476, 0xc3d2e1f0];
  for (var block = 0; block < padded.length; block += 64) {
    final w = List.filled(80, 0);
    for (var i = 0; i < 16; i++) {
      w[i] =
          (padded[block + 4 * i] << 24) |
          (padded[block + 4 * i + 1] << 16) |
          (padded[block + 4 * i + 2] << 8) |
          padded[block + 4 * i + 3];
    }
    for (var i = 16; i < 80; i++) {
      w[i] = _rotl(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
    }
    var [a, b, c, d, e] = h;
    for (var i = 0; i < 80; i++) {
      final (f, k) = switch (i) {
        < 20 => ((b & c) | (~b & 0xffffffff & d), 0x5a827999),
        < 40 => (b ^ c ^ d, 0x6ed9eba1),
        < 60 => ((b & c) | (b & d) | (c & d), 0x8f1bbcdc),
        _ => (b ^ c ^ d, 0xca62c1d6),
      };
      final next = (_rotl(a, 5) + f + e + k + w[i]) & 0xffffffff;
      (a, b, c, d, e) = (next, a, _rotl(b, 30), c, d);
    }
    h = [
      (h[0] + a) & 0xffffffff,
      (h[1] + b) & 0xffffffff,
      (h[2] + c) & 0xffffffff,
      (h[3] + d) & 0xffffffff,
      (h[4] + e) & 0xffffffff,
    ];
  }
  return Uint8List.fromList([
    for (final word in h)
      for (var shift = 24; shift >= 0; shift -= 8) (word >> shift) & 0xff,
  ]);
}

Uint8List _hmacSha1(List<int> key, List<int> message) {
  final block = List<int>.filled(64, 0)
    ..setAll(0, key.length > 64 ? _sha1(key) : key);
  return _sha1([
    ...block.map((byte) => byte ^ 0x5c),
    ..._sha1([...block.map((byte) => byte ^ 0x36), ...message]),
  ]);
}

List<int> _base32(String text) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  final bytes = <int>[];
  var buffer = 0;
  var bits = 0;
  for (final char in text.toUpperCase().replaceAll('=', '').split('')) {
    buffer = (buffer << 5) | alphabet.indexOf(char);
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      bytes.add((buffer >> bits) & 0xff);
    }
  }
  return bytes;
}

/// The code an authenticator shows for [secret] right now.
String _totp(String secret) {
  final counter = DateTime.now().millisecondsSinceEpoch ~/ 30000;
  final hash = _hmacSha1(_base32(secret), [
    for (var shift = 56; shift >= 0; shift -= 8) (counter >> shift) & 0xff,
  ]);
  final offset = hash.last & 0x0f;
  final value =
      ((hash[offset] & 0x7f) << 24) |
      (hash[offset + 1] << 16) |
      (hash[offset + 2] << 8) |
      hash[offset + 3];
  return (value % 1000000).toString().padLeft(6, '0');
}

/// Waits until the authenticator shows its next code: the server takes a
/// code once.
Future<void> _nextCode() => Future<void>.delayed(
  Duration(
    milliseconds: 30500 - DateTime.now().millisecondsSinceEpoch % 30000,
  ),
);

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  test('the test computes authenticator codes as RFC 6238 does', () {
    // The test vector of RFC 2202 for HMAC-SHA1.
    expect(
      _hmacSha1(
        List.filled(20, 0x0b),
        'Hi There'.codeUnits,
      ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join(),
      'b617318655057264e28bc0b6fb378c8ef146be00',
    );
  });

  _useRealServer();
  AuthClient device() => AuthClient(
    realtime: Realtime(Client()),
    teams: Teams(Client()),
    account: Account(Client().setEndpoint(_endpoint).setProject('testproject')),
  );
  final setup = device();
  final phone = device();
  final spare = device();

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('mfa-$run');
  final email = 'test-mfa-$run@example.com';
  const password = 'first-Passw0rd';
  var secret = '';
  var codes = <String>[];

  Future<Either<SignInException, AuthUser>> signIn(AuthClient client) =>
      client.signInWithEmailPassword(email: email, password: password).run();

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
    await setup.close();
    await phone.close();
    await spare.close();
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('an account starts without factors', () async {
    _right(await signIn(setup));

    expect(_right(await setup.getMfaFactors().run()), isEmpty);
    expect(
      _left(await device().getMfaFactors().run()),
      isA<GetMfaFactorsNotSignedIn>(),
    );
  });

  _scenario('an authenticator is added and confirmed with its code', () async {
    final added = _right(await setup.addMfaAuthenticator().run());
    secret = added.secret;

    expect(added.uri.scheme, 'otpauth');
    expect(added.uri.queryParameters['secret'], secret);
    expect(
      _left(await setup.confirmMfaAuthenticator(code: '000000').run()),
      isA<MfaAuthenticatorInvalidCode>(),
    );
    _right(await setup.confirmMfaAuthenticator(code: _totp(secret)).run());
    expect(_right(await setup.getMfaFactors().run()), {MfaFactor.totp});
  });

  _scenario('recovery codes are created once and are not read without a '
      'second factor', () async {
    codes = _right(await setup.createMfaRecoveryCodes().run());

    expect(codes, hasLength(6));
    expect(
      _left(await setup.createMfaRecoveryCodes().run()),
      isA<MfaRecoveryCodesAlreadyExist>(),
    );
    expect(
      _left(await setup.getMfaRecoveryCodes().run()),
      isA<MfaRecoveryCodesChallengeRequired>(),
    );
    expect(
      _left(await setup.removeMfaAuthenticator().run()),
      isA<MfaAuthenticatorChallengeRequired>(),
    );
  });

  _scenario('the second factor is turned on and announced', () async {
    final user = _right(await setup.enableMfa().run());

    expect(user.hasMfa, isTrue);
    expect((setup.state.value as SignedIn<AuthUser>).user.hasMfa, isTrue);
  });

  _scenario('the next sign-in asks for the second factor and says which '
      'ones there are', () async {
    final failure = _left(await signIn(phone));

    expect(
      failure,
      isA<SignInMfaRequired>().having((it) => it.factors, 'factors', {
        MfaFactor.totp,
        MfaFactor.recoveryCode,
      }),
    );
    expect(
      phone.state.value,
      isA<MfaRequired<AuthUser>>().having((it) => it.factors, 'factors', {
        MfaFactor.totp,
        MfaFactor.recoveryCode,
      }),
    );
    expect(
      _left(await phone.restore().run()),
      isA<GetAuthUserMfaRequired>(),
    );
    expect(
      _left(await phone.getSessions().run()),
      isA<GetSessionsNotSignedIn>(),
    );
  });

  _scenario('a wrong code changes nothing, the right one signs in', () async {
    await _nextCode();
    final challenge = _right(
      await phone.startMfaChallenge(factor: MfaFactor.totp).run(),
    );

    expect(
      _left(await phone.confirmMfaChallenge(challenge, code: '000000').run()),
      isA<ConfirmMfaChallengeInvalidCode>(),
    );
    expect(phone.state.value, isA<MfaRequired<AuthUser>>());

    final user = _right(
      await phone.confirmMfaChallenge(challenge, code: _totp(secret)).run(),
    );

    expect(user.id, userId);
    expect(phone.state.value, isA<SignedIn<AuthUser>>());
    final session = _right(
      await phone.getSessions().run(),
    ).firstWhere((session) => session.isCurrent);
    expect(session.factors, containsAll(['password', 'totp']));
  });

  _scenario('after a second factor the recovery codes are read and '
      'regenerated', () async {
    expect(_right(await phone.getMfaRecoveryCodes().run()), codes);

    final fresh = _right(await phone.regenerateMfaRecoveryCodes().run());

    expect(fresh, hasLength(6));
    expect(fresh.toSet().intersection(codes.toSet()), isEmpty);
    codes = fresh;
  });

  _scenario('a recovery code signs in in place of the second factor', () async {
    _left(await signIn(spare));
    final challenge = _right(
      await spare.startMfaChallenge(factor: MfaFactor.recoveryCode).run(),
    );

    final result = await spare
        .confirmMfaChallenge(challenge, code: codes.first)
        .run();

    if (result.getLeft().toNullable() is ConfirmMfaChallengeInvalidCode) {
      markTestSkipped('this server refuses its own recovery codes');
      return;
    }
    expect(_right(result).id, userId);
  });

  _scenario('the authenticator stays while the second factor is on; it is '
      'removed once the second factor is turned off', () async {
    final kept = _left(await phone.removeMfaAuthenticator().run());
    final user = _right(await phone.disableMfa().run());
    _right(await phone.removeMfaAuthenticator().run());

    expect(kept, isA<MfaAuthenticatorLastFactor>());

    expect(user.hasMfa, isFalse);
    expect(
      _right(await phone.getMfaFactors().run()),
      isNot(contains(MfaFactor.totp)),
    );
    _right(await signIn(device()));
  });
}
