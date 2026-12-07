import 'package:auth_api_client/auth_api_client.dart';
import 'package:auth_repository/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthApiClient extends Mock implements AuthApiClient {}

class _MemoryUserCache implements UserCache {
  String? saved;

  @override
  Future<String?> read() async => saved;

  @override
  Future<void> write(String user) async => saved = user;

  @override
  Future<void> clear() async => saved = null;
}

void main() {
  const dto = UserDto(
    id: 'user-1',
    email: 'ada@example.com',
    name: 'Ada',
    labels: ['premium'],
    prefs: {'theme': 'dark', 'onboarded': true},
  );
  const user = User(
    id: 'user-1',
    email: 'ada@example.com',
    name: 'Ada',
    isPremium: true,
    theme: AppTheme.dark,
    onboarded: true,
  );

  late AuthApiClient client;
  late _MemoryUserCache cache;
  late AuthRepository repository;

  setUp(() {
    client = _MockAuthApiClient();
    cache = _MemoryUserCache();
    repository = AuthRepository(authApiClient: client, userCache: cache);
  });

  tearDown(() => repository.dispose());

  test('status starts unknown', () {
    expect(repository.status, emits(const AuthStatusUnknown()));
  });

  group('restore', () {
    test('announces the cached user, then the one of the server', () async {
      cache.saved = const UserDto(
        id: 'user-1',
        email: 'ada@example.com',
        name: 'Old name',
      ).toJson();
      when(() => client.getCurrentUser()).thenAnswer((_) async => dto);

      final statuses = expectLater(
        repository.status,
        emitsInOrder(const [
          AuthStatusUnknown(),
          Authenticated(
            User(id: 'user-1', email: 'ada@example.com', name: 'Old name'),
            isFromCache: true,
          ),
          Authenticated(user),
        ]),
      );
      await repository.restore();

      await statuses;
      expect(UserDto.fromJson(cache.saved!).name, 'Ada');
    });

    test(
      'signs out and clears the cache when the server knows nobody',
      () async {
        cache.saved = dto.toJson();
        when(() => client.getCurrentUser()).thenAnswer((_) async => null);

        await repository.restore();

        expect(repository.status, emits(const Unauthenticated()));
        expect(cache.saved, isNull);
      },
    );

    test('keeps the cached user when the server is unreachable', () async {
      cache.saved = dto.toJson();
      when(
        () => client.getCurrentUser(),
      ).thenThrow(const AuthRequestException('offline'));

      await repository.restore();

      expect(
        repository.status,
        emits(const Authenticated(user, isFromCache: true)),
      );
      expect(cache.saved, isNotNull);
    });

    test('is unauthenticated without a cache and without the server', () async {
      when(
        () => client.getCurrentUser(),
      ).thenThrow(const AuthRequestException('offline'));

      await repository.restore();

      expect(repository.status, emits(const Unauthenticated()));
    });
  });

  group('signIn', () {
    test('announces the user and caches them', () async {
      when(
        () => client.signIn(email: 'ada@example.com', password: 'secret12'),
      ).thenAnswer((_) async => dto);

      await repository.signIn(email: 'ada@example.com', password: 'secret12');

      expect(repository.status, emits(const Authenticated(user)));
      expect(cache.saved, isNotNull);
    });

    test('throws InvalidCredentials and keeps the status', () async {
      when(
        () => client.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(const InvalidCredentialsException());

      await expectLater(
        repository.signIn(email: 'ada@example.com', password: 'nope'),
        throwsA(isA<InvalidCredentials>()),
      );
      expect(repository.status, emits(const AuthStatusUnknown()));
    });
  });

  group('signUp', () {
    test('throws EmailAlreadyInUse for a taken email', () {
      when(
        () => client.signUp(
          email: any(named: 'email'),
          password: any(named: 'password'),
          name: any(named: 'name'),
        ),
      ).thenThrow(const EmailAlreadyUsedException());

      expect(
        repository.signUp(
          email: 'ada@example.com',
          password: 'secret12',
          name: 'Ada',
        ),
        throwsA(isA<EmailAlreadyInUse>()),
      );
    });
  });

  group('signOut', () {
    test('clears the cache and announces Unauthenticated', () async {
      cache.saved = dto.toJson();
      when(() => client.signOut()).thenAnswer((_) async {});

      await repository.signOut();

      expect(repository.status, emits(const Unauthenticated()));
      expect(cache.saved, isNull);
    });
  });

  group('confirmPasswordRecovery', () {
    test('takes the user id and the secret from the link', () async {
      when(
        () => client.confirmPasswordRecovery(
          userId: 'user-1',
          secret: 'abc',
          newPassword: 'new secret',
        ),
      ).thenAnswer((_) async {});

      await repository.confirmPasswordRecovery(
        link: Uri.parse(
          'https://cabinet.example.com/recovery?userId=user-1&secret=abc',
        ),
        newPassword: 'new secret',
      );

      verify(
        () => client.confirmPasswordRecovery(
          userId: 'user-1',
          secret: 'abc',
          newPassword: 'new secret',
        ),
      ).called(1);
    });
  });

  group('setTheme', () {
    test('saves the theme in the preferences of the account', () async {
      when(
        () => client.updatePrefs(theme: 'dark'),
      ).thenAnswer((_) async => dto);

      await repository.setTheme(AppTheme.dark);

      expect(repository.status, emits(const Authenticated(user)));
    });
  });
}
