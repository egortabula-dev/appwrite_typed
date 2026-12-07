part of 'login_cubit.dart';

enum LoginStatus { initial, submitting, success, failure }

/// What went wrong, in the terms the page can show.
enum LoginError { invalidCredentials, emailTaken, tooManyAttempts, unknown }

class LoginState extends Equatable {
  const LoginState({
    this.status = LoginStatus.initial,
    this.error,
    this.recoveryEmailSent = false,
  });

  final LoginStatus status;
  final LoginError? error;
  final bool recoveryEmailSent;

  @override
  List<Object?> get props => [status, error, recoveryEmailSent];
}
