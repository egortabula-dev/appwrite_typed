part of 'login_cubit.dart';

enum LoginStatus { initial, submitting, failure }

class LoginState extends Equatable {
  const LoginState({this.status = LoginStatus.initial, this.member});

  final LoginStatus status;

  /// The signed-in member of the team, `null` until the sign-in succeeds.
  final Member? member;

  @override
  List<Object?> get props => [status, member];
}
