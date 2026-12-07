import 'package:auth_repository/auth_repository.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

part 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit({required this._authRepository}) : super(const LoginState());

  final AuthRepository _authRepository;

  Future<void> signIn({required String email, required String password}) =>
      _submit(() => _authRepository.signIn(email: email, password: password));

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  }) => _submit(
    () => _authRepository.signUp(email: email, password: password, name: name),
  );

  /// Sends the email with the link that lets the user set a new password.
  Future<void> forgotPassword(String email) async {
    emit(const LoginState(status: LoginStatus.submitting));
    try {
      await _authRepository.sendPasswordRecovery(email);
      emit(const LoginState(recoveryEmailSent: true));
    } on AuthFailure catch (failure) {
      emit(_failed(failure));
    }
  }

  Future<void> _submit(Future<void> Function() request) async {
    emit(const LoginState(status: LoginStatus.submitting));
    try {
      await request();
      emit(const LoginState(status: LoginStatus.success));
    } on AuthFailure catch (failure) {
      emit(_failed(failure));
    }
  }

  LoginState _failed(AuthFailure failure) => LoginState(
    status: LoginStatus.failure,
    error: switch (failure) {
      InvalidCredentials() => LoginError.invalidCredentials,
      EmailAlreadyInUse() => LoginError.emailTaken,
      TooManyAttempts() => LoginError.tooManyAttempts,
      AuthUnknownFailure() => LoginError.unknown,
    },
  );
}
