import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:planner_api_client/planner_api_client.dart';
import 'package:planner_repository/planner_repository.dart';

class _MockSessionApiClient extends Mock implements SessionApiClient {}

void main() {
  late SessionApiClient client;
  late SessionRepository repository;

  setUp(() {
    client = _MockSessionApiClient();
    repository = SessionRepository(sessionApiClient: client);
  });

  test('signInWithYandex returns the member', () async {
    when(() => client.signInWithYandex('yandex-token')).thenAnswer(
      (_) async =>
          const MemberDto(id: 'user-1', name: 'Ada', email: 'ada@example.com'),
    );

    expect(
      await repository.signInWithYandex('yandex-token'),
      const Member(id: 'user-1', name: 'Ada', email: 'ada@example.com'),
    );
  });

  test('signInWithYandex throws SignInRefused for a refused token', () {
    when(
      () => client.signInWithYandex(any()),
    ).thenThrow(const YandexSignInRefusedException(401, '{}'));

    expect(
      repository.signInWithYandex('yandex-token'),
      throwsA(isA<SignInRefused>()),
    );
  });

  test('getCurrentMember returns null for a guest', () async {
    when(() => client.getCurrentMember()).thenAnswer((_) async => null);

    expect(await repository.getCurrentMember(), isNull);
  });
}
