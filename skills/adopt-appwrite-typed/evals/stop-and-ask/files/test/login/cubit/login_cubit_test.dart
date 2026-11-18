import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:planner_app/login/cubit/login_cubit.dart';
import 'package:planner_app/login/yandex_token_provider.dart';
import 'package:planner_repository/planner_repository.dart';

class _MockSessionRepository extends Mock implements SessionRepository {}

class _MockYandexTokenProvider extends Mock implements YandexTokenProvider {}

void main() {
  const member = Member(id: 'user-1', name: 'Ada', email: 'ada@example.com');

  late SessionRepository sessionRepository;
  late YandexTokenProvider yandexTokenProvider;

  setUp(() {
    sessionRepository = _MockSessionRepository();
    yandexTokenProvider = _MockYandexTokenProvider();
  });

  LoginCubit build() => LoginCubit(
    sessionRepository: sessionRepository,
    yandexTokenProvider: yandexTokenProvider,
  );

  group('LoginCubit', () {
    blocTest<LoginCubit, LoginState>(
      'signs in with the token of the login sheet',
      setUp: () {
        when(
          () => yandexTokenProvider.getToken(),
        ).thenAnswer((_) async => 'yandex-token');
        when(
          () => sessionRepository.signInWithYandex('yandex-token'),
        ).thenAnswer((_) async => member);
      },
      build: build,
      act: (cubit) => cubit.signInWithYandex(),
      expect: () => const [
        LoginState(status: LoginStatus.submitting),
        LoginState(member: member),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'goes back to initial when the user closes the login sheet',
      setUp: () {
        when(
          () => yandexTokenProvider.getToken(),
        ).thenAnswer((_) async => null);
      },
      build: build,
      act: (cubit) => cubit.signInWithYandex(),
      expect: () => const [
        LoginState(status: LoginStatus.submitting),
        LoginState(),
      ],
      verify: (_) =>
          verifyNever(() => sessionRepository.signInWithYandex(any())),
    );

    blocTest<LoginCubit, LoginState>(
      'reports a failure when the server refuses the token',
      setUp: () {
        when(
          () => yandexTokenProvider.getToken(),
        ).thenAnswer((_) async => 'yandex-token');
        when(
          () => sessionRepository.signInWithYandex(any()),
        ).thenThrow(const SignInRefused());
      },
      build: build,
      act: (cubit) => cubit.signInWithYandex(),
      expect: () => const [
        LoginState(status: LoginStatus.submitting),
        LoginState(status: LoginStatus.failure),
      ],
    );
  });
}
