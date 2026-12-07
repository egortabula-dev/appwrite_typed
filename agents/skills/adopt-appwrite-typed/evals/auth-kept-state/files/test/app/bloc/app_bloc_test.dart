import 'dart:async';

import 'package:auth_repository/auth_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:cabinet_app/app/bloc/app_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  const user = User(
    id: 'user-1',
    email: 'ada@example.com',
    name: 'Ada',
    isPremium: true,
    theme: AppTheme.dark,
    onboarded: true,
  );

  late AuthRepository authRepository;
  late StreamController<AuthStatus> statuses;

  setUp(() {
    authRepository = _MockAuthRepository();
    statuses = StreamController<AuthStatus>();
    when(() => authRepository.status).thenAnswer((_) => statuses.stream);
    when(() => authRepository.restore()).thenAnswer((_) async {});
    when(() => authRepository.signOut()).thenAnswer((_) async {});
  });

  tearDown(() => statuses.close());

  group('AppBloc', () {
    test('starts unknown', () {
      expect(AppBloc(authRepository: authRepository).state, const AppState());
    });

    blocTest<AppBloc, AppState>(
      'AppStarted asks the repository who is signed in',
      build: () => AppBloc(authRepository: authRepository),
      act: (bloc) => bloc.add(const AppStarted()),
      verify: (_) => verify(() => authRepository.restore()).called(1),
    );

    blocTest<AppBloc, AppState>(
      'routes to the cabinet when an onboarded user is signed in',
      build: () => AppBloc(authRepository: authRepository),
      act: (_) => statuses.add(const Authenticated(user)),
      expect: () => const [
        AppState(status: AppStatus.authenticated, user: user),
      ],
    );

    blocTest<AppBloc, AppState>(
      'routes to the onboarding when the user has not passed it',
      build: () => AppBloc(authRepository: authRepository),
      act: (_) => statuses.add(
        const Authenticated(
          User(id: 'user-2', email: 'bob@example.com', name: 'Bob'),
        ),
      ),
      expect: () => const [
        AppState(
          status: AppStatus.onboarding,
          user: User(id: 'user-2', email: 'bob@example.com', name: 'Bob'),
        ),
      ],
    );

    blocTest<AppBloc, AppState>(
      'shows the cached user first and the sign-in page once the server '
      'says nobody is signed in',
      build: () => AppBloc(authRepository: authRepository),
      act: (_) => statuses
        ..add(const Authenticated(user, isFromCache: true))
        ..add(const Unauthenticated()),
      expect: () => const [
        AppState(status: AppStatus.authenticated, user: user),
        AppState(status: AppStatus.unauthenticated),
      ],
    );

    blocTest<AppBloc, AppState>(
      'AppSignOutRequested signs out through the repository',
      build: () => AppBloc(authRepository: authRepository),
      act: (bloc) => bloc.add(const AppSignOutRequested()),
      verify: (_) => verify(() => authRepository.signOut()).called(1),
    );
  });
}
