import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite/src/enums.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockAccount extends Mock implements Account {}

class _MockClient extends Mock implements Client {}

typedef _User = AuthAccount<String, Map<String, dynamic>, String>;

const _registered = '2026-01-02T03:04:05.000+00:00';

models.User _user() => models.User.fromMap({
  r'$id': 'yandex-42',
  r'$createdAt': _registered,
  r'$updatedAt': _registered,
  'name': 'Ann',
  'registration': _registered,
  'status': true,
  'labels': <String>[],
  'passwordUpdate': _registered,
  'email': 'ann@ya.ru',
  'phone': '',
  'emailVerification': true,
  'phoneVerification': false,
  'mfa': false,
  'prefs': <String, dynamic>{},
  'targets': <Map<String, dynamic>>[],
  'accessedAt': _registered,
});

Map<String, dynamic> _execution(
  int status,
  Object? body, {
  String errors = '',
}) => {
  r'$id': 'e1',
  r'$createdAt': _registered,
  r'$updatedAt': _registered,
  r'$permissions': <String>[],
  'functionId': 'appwrite-typed-auth',
  'deploymentId': 'd1',
  'trigger': 'http',
  'status': status == 200 ? 'completed' : 'failed',
  'requestMethod': 'POST',
  'requestPath': '/',
  'requestHeaders': <Map<String, dynamic>>[],
  'responseStatusCode': status,
  'responseBody': body is String ? body : jsonEncode(body),
  'responseHeaders': <Map<String, dynamic>>[],
  'logs': '',
  'errors': errors,
  'duration': 0.1,
};

void main() {
  late _MockAccount account;
  late _MockClient client;
  late AccountAuth<String, Map<String, dynamic>, String> auth;

  setUpAll(() {
    registerFallbackValue(HttpMethod.get);
    registerFallbackValue(ResponseType.json);
  });

  setUp(() {
    account = _MockAccount();
    client = _MockClient();
    when(() => account.client).thenReturn(client);
    when(() => client.config).thenReturn({'project': 'shop'});
    auth = AccountAuth(
      account: account,
      toId: (id) => id,
      toPrefs: (prefs) => prefs,
      fromPrefs: (prefs) => prefs,
      toLabel: Option.of,
    );
  });

  void functionAnswers(Map<String, dynamic> execution) => when(
    () => client.call(
      HttpMethod.post,
      path: '/functions/appwrite-typed-auth/executions',
      params: any(named: 'params'),
      headers: any(named: 'headers'),
    ),
  ).thenAnswer((_) async => Response<dynamic>(data: execution));

  Future<Either<SignInException, _User>> signIn() => auth
      .signInWithFunction(
        functionId: 'appwrite-typed-auth',
        provider: 'yandex',
        token: 'provider-token',
      )
      .run();

  test('sends the token to the function, trades the secret for a session '
      'and announces the account', () async {
    // Arrange
    functionAnswers(
      _execution(200, {
        'userId': 'yandex-42',
        'tokenId': 't-42',
        'secret': 's3cret',
      }),
    );
    when(
      () => account.createSession(
        tokenId: any(named: 'tokenId'),
        secret: any(named: 'secret'),
      ),
    ).thenAnswer((_) async => _FakeSession());
    when(() => account.get()).thenAnswer((_) async => _user());

    // Act
    final result = await signIn();

    // Assert
    expect(result.toNullable()?.id, 'yandex-42');
    expect(auth.state.value, isA<SignedIn<_User>>());
    final params =
        verify(
              () => client.call(
                HttpMethod.post,
                path: '/functions/appwrite-typed-auth/executions',
                params: captureAny(named: 'params'),
                headers: any(named: 'headers'),
              ),
            ).captured.single
            as Map<String, dynamic>;
    expect(jsonDecode(params['body'] as String), {
      'provider': 'yandex',
      'token': 'provider-token',
    });
    expect(params['async'], isFalse);
    expect(params['method'], 'POST');
    verify(
      () => account.createSession(tokenId: 't-42', secret: 's3cret'),
    ).called(1);
  });

  test('trades the account id of a function written before 2.8 in place of '
      'the token id', () async {
    // Arrange
    functionAnswers(
      _execution(200, {'userId': 'yandex-42', 'secret': 's3cret'}),
    );
    when(
      () => account.createSession(
        tokenId: any(named: 'tokenId'),
        secret: any(named: 'secret'),
      ),
    ).thenAnswer((_) async => _FakeSession());
    when(() => account.get()).thenAnswer((_) async => _user());

    // Act
    await signIn();

    // Assert
    verify(
      () => account.createSession(tokenId: 'yandex-42', secret: 's3cret'),
    ).called(1);
  });

  for (final (execution, matcher) in <(Map<String, dynamic>, Matcher)>[
    (
      _execution(401, {'type': 'token_invalid', 'message': 'no'}),
      isA<SignInInvalidToken>(),
    ),
    (
      _execution(403, {'type': 'user_blocked', 'message': 'no'}),
      isA<SignInBlocked>(),
    ),
    (
      _execution(409, {'type': 'account_exists', 'message': 'no'}),
      isA<SignInAccountExists>(),
    ),
    (
      _execution(400, {'type': 'provider_unknown', 'message': 'no'}),
      isA<SignInProviderDisabled>(),
    ),
    (
      _execution(400, {'type': 'request_invalid', 'message': 'Send both'}),
      isA<SignInRejected>().having(
        (rejected) => rejected.message,
        'message',
        const Some('Send both'),
      ),
    ),
    (
      _execution(502, {'type': 'provider_failed', 'message': 'Yandex 500'}),
      isA<SignInProviderFailed>().having(
        (failed) => failed.message,
        'message',
        const Some('Yandex 500'),
      ),
    ),
    (
      _execution(500, '', errors: 'Timed out waiting for runtime.'),
      isA<SignInProviderFailed>().having(
        (failed) => failed.message,
        'message',
        const Some('Timed out waiting for runtime.'),
      ),
    ),
    (
      _execution(200, {'userId': 'yandex-42'}),
      isA<SignInProviderFailed>(),
    ),
  ]) {
    test('answer ${execution['responseStatusCode']} '
        '${execution['responseBody']} starts no session', () async {
      // Arrange
      functionAnswers(execution);

      // Act
      final result = await signIn();

      // Assert
      expect(result.getLeft().toNullable(), matcher);
      verifyNever(
        () => account.createSession(
          tokenId: any(named: 'tokenId'),
          secret: any(named: 'secret'),
        ),
      );
      expect(auth.state.value, isA<AuthUnknown<_User>>());
    });
  }

  test('a function that is not deployed is a disabled provider', () async {
    // Arrange
    when(
      () => client.call(
        any(),
        path: any(named: 'path'),
        params: any(named: 'params'),
        headers: any(named: 'headers'),
      ),
    ).thenThrow(AppwriteException('no function', 404, 'function_not_found'));

    // Act
    final result = await signIn();

    // Assert
    expect(result.getLeft().toNullable(), isA<SignInProviderDisabled>());
  });

  test('a secret the server refuses is an invalid token', () async {
    // Arrange
    functionAnswers(_execution(200, {'userId': 'yandex-42', 'secret': 'old'}));
    when(
      () => account.createSession(
        tokenId: any(named: 'tokenId'),
        secret: any(named: 'secret'),
      ),
    ).thenThrow(AppwriteException('no', 401, 'user_invalid_token'));

    // Act
    final result = await signIn();

    // Assert
    expect(result.getLeft().toNullable(), isA<SignInInvalidToken>());
  });
}

class _FakeSession extends Fake implements models.Session {}
