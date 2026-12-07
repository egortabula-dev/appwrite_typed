import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:auth_api_client/auth_api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAccount extends Mock implements Account {}

class _FakeSession extends Fake implements models.Session {}

models.User _user({
  List<String> labels = const [],
  Map<String, dynamic> prefs = const {},
}) => models.User.fromMap({
  r'$id': 'user-1',
  r'$createdAt': '2026-01-10T10:00:00.000+00:00',
  r'$updatedAt': '2026-01-10T10:00:00.000+00:00',
  'name': 'Ada',
  'registration': '2026-01-10T10:00:00.000+00:00',
  'status': true,
  'labels': labels,
  'passwordUpdate': '2026-01-10T10:00:00.000+00:00',
  'email': 'ada@example.com',
  'phone': '',
  'emailVerification': true,
  'phoneVerification': false,
  'mfa': false,
  'prefs': prefs,
  'targets': <dynamic>[],
  'accessedAt': '2026-01-10T10:00:00.000+00:00',
});

void main() {
  late Account account;
  late AuthApiClient client;

  setUp(() {
    account = _MockAccount();
    client = AuthApiClient(
      account: account,
      recoveryUrl: 'https://cabinet.example.com/recovery',
    );
  });

  group('signIn', () {
    test('creates a session and reads the account', () async {
      when(
        () => account.createEmailPasswordSession(
          email: 'ada@example.com',
          password: 'correct horse',
        ),
      ).thenAnswer((_) async => _FakeSession());
      when(
        () => account.get(),
      ).thenAnswer((_) async => _user(labels: ['premium']));

      final user = await client.signIn(
        email: 'ada@example.com',
        password: 'correct horse',
      );

      expect(user.id, 'user-1');
      expect(user.isPremium, isTrue);
    });

    test('throws InvalidCredentialsException on wrong password', () {
      when(
        () => account.createEmailPasswordSession(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        AppwriteException('Invalid', 401, 'user_invalid_credentials'),
      );

      expect(
        client.signIn(email: 'ada@example.com', password: 'nope'),
        throwsA(isA<InvalidCredentialsException>()),
      );
    });
  });

  group('getCurrentUser', () {
    test('returns null when nobody is signed in', () async {
      when(() => account.get()).thenThrow(
        AppwriteException('Guest', 401, 'general_unauthorized_scope'),
      );

      expect(await client.getCurrentUser(), isNull);
    });
  });

  group('sendPasswordRecovery', () {
    test('asks for the email with the link back to the app', () async {
      when(
        () => account.createRecovery(
          email: 'ada@example.com',
          url: 'https://cabinet.example.com/recovery',
        ),
      ).thenAnswer(
        (_) async => models.Token(
          $id: 'token-1',
          $createdAt: '2026-01-10T10:00:00.000+00:00',
          userId: 'user-1',
          secret: '',
          expire: '2026-01-10T11:00:00.000+00:00',
          phrase: '',
        ),
      );

      await client.sendPasswordRecovery('ada@example.com');

      verify(
        () => account.createRecovery(
          email: 'ada@example.com',
          url: 'https://cabinet.example.com/recovery',
        ),
      ).called(1);
    });
  });

  group('updatePrefs', () {
    test('keeps the preferences it was not asked to change', () async {
      when(() => account.getPrefs()).thenAnswer(
        (_) async => models.Preferences(data: {'theme': 'dark'}),
      );
      when(
        () => account.updatePrefs(prefs: any(named: 'prefs')),
      ).thenAnswer(
        (_) async => _user(prefs: {'theme': 'dark', 'onboarded': true}),
      );

      final user = await client.updatePrefs(onboarded: true);

      expect(user.prefs, {'theme': 'dark', 'onboarded': true});
      verify(
        () => account.updatePrefs(
          prefs: {'theme': 'dark', 'onboarded': true},
        ),
      ).called(1);
    });
  });
}
