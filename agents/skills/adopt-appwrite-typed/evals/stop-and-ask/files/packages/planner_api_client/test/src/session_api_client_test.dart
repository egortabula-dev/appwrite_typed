import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:planner_api_client/planner_api_client.dart';

class _MockAccount extends Mock implements Account {}

class _MockFunctions extends Mock implements Functions {}

class _MockExecution extends Mock implements models.Execution {}

class _FakeSession extends Fake implements models.Session {}

class _MockUser extends Mock implements models.User {}

void main() {
  late Account account;
  late Functions functions;
  late SessionApiClient client;

  setUp(() {
    account = _MockAccount();
    functions = _MockFunctions();
    client = SessionApiClient(account: account, functions: functions);
  });

  models.Execution execution(int statusCode, String body) {
    final execution = _MockExecution();
    when(() => execution.responseStatusCode).thenReturn(statusCode);
    when(() => execution.responseBody).thenReturn(body);
    return execution;
  }

  group('signInWithYandex', () {
    test('exchanges the answer of the function for a session', () async {
      when(
        () => functions.createExecution(
          functionId: 'yandex-sign-in',
          body: '{"token":"yandex-token"}',
        ),
      ).thenAnswer(
        (_) async => execution(200, '{"userId":"user-1","secret":"abc"}'),
      );
      when(
        () => account.createSession(userId: 'user-1', secret: 'abc'),
      ).thenAnswer((_) async => _FakeSession());
      final user = _MockUser();
      when(() => user.$id).thenReturn('user-1');
      when(() => user.name).thenReturn('Ada');
      when(() => user.email).thenReturn('ada@example.com');
      when(() => account.get()).thenAnswer((_) async => user);

      final member = await client.signInWithYandex('yandex-token');

      expect(member.id, 'user-1');
      verify(
        () => account.createSession(userId: 'user-1', secret: 'abc'),
      ).called(1);
    });

    test('throws when the function refuses the token', () {
      when(
        () => functions.createExecution(
          functionId: any(named: 'functionId'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => execution(401, '{"error":"invalid_token"}'));

      expect(
        client.signInWithYandex('yandex-token'),
        throwsA(isA<YandexSignInRefusedException>()),
      );
    });
  });
}
