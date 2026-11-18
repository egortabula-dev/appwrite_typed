import 'package:auth_repository/auth_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:cabinet_app/login/cubit/login_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late AuthRepository authRepository;

  setUp(() {
    authRepository = _MockAuthRepository();
  });

  group('LoginCubit', () {
    blocTest<LoginCubit, LoginState>(
      'signIn succeeds',
      setUp: () {
        when(
          () => authRepository.signIn(
            email: 'ada@example.com',
            password: 'correct horse',
          ),
        ).thenAnswer((_) async {});
      },
      build: () => LoginCubit(authRepository: authRepository),
      act: (cubit) =>
          cubit.signIn(email: 'ada@example.com', password: 'correct horse'),
      expect: () => const [
        LoginState(status: LoginStatus.submitting),
        LoginState(status: LoginStatus.success),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'signIn reports wrong credentials',
      setUp: () {
        when(
          () => authRepository.signIn(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenThrow(const InvalidCredentials());
      },
      build: () => LoginCubit(authRepository: authRepository),
      act: (cubit) => cubit.signIn(email: 'ada@example.com', password: 'nope'),
      expect: () => const [
        LoginState(status: LoginStatus.submitting),
        LoginState(
          status: LoginStatus.failure,
          error: LoginError.invalidCredentials,
        ),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'signUp reports a taken email',
      setUp: () {
        when(
          () => authRepository.signUp(
            email: any(named: 'email'),
            password: any(named: 'password'),
            name: any(named: 'name'),
          ),
        ).thenThrow(const EmailAlreadyInUse());
      },
      build: () => LoginCubit(authRepository: authRepository),
      act: (cubit) => cubit.signUp(
        email: 'ada@example.com',
        password: 'correct horse',
        name: 'Ada',
      ),
      expect: () => const [
        LoginState(status: LoginStatus.submitting),
        LoginState(status: LoginStatus.failure, error: LoginError.emailTaken),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'forgotPassword sends the recovery email',
      setUp: () {
        when(
          () => authRepository.sendPasswordRecovery('ada@example.com'),
        ).thenAnswer((_) async {});
      },
      build: () => LoginCubit(authRepository: authRepository),
      act: (cubit) => cubit.forgotPassword('ada@example.com'),
      expect: () => const [
        LoginState(status: LoginStatus.submitting),
        LoginState(recoveryEmailSent: true),
      ],
    );
  });
}
