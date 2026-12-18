import 'package:auth_client/auth_client.dart';
import 'package:auth_repository/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _Client extends Mock implements AuthClient {}

class _Store implements PendingCodeStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String? value) async => this.value = value;
}

void main() {
  setUpAll(() => registerFallbackValue(const AuthUserId('any')));

  test('a pending code survives a restart', () async {
    final store = _Store();
    await AuthRepository(client: _Client(), pending: store).remember(
      EmailSignInChallenge(
        userId: const AuthUserId('u1'),
        expiresAt: DateTime.utc(2030),
        phrase: const None(),
      ),
    );

    final kept = await AuthRepository(
      client: _Client(),
      pending: store,
    ).pendingChallenge();

    expect(kept.toNullable()!.userId, const AuthUserId('u1'));
    expect(kept.toNullable()!.expiresAt, DateTime.utc(2030));
  });

  test('signs in with the answer of our server', () async {
    final client = _Client();
    when(
      () => client.signInWithCustomToken(
        userId: any(named: 'userId'),
        secret: any(named: 'secret'),
      ),
    ).thenReturn(TaskEither.left(const SignInNoConnection()));

    await AuthRepository(
      client: client,
      pending: _Store(),
    ).signInWithPartner({'userId': 'u1', 'secret': 's'}).run();

    verify(
      () => client.signInWithCustomToken(
        userId: const AuthUserId('u1'),
        secret: 's',
      ),
    ).called(1);
  });
}
