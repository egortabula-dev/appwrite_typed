import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:planner_app/login/yandex_token_provider.dart';
import 'package:planner_repository/planner_repository.dart';

part 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit({
    required this._sessionRepository,
    required this._yandexTokenProvider,
  }) : super(const LoginState());

  final SessionRepository _sessionRepository;
  final YandexTokenProvider _yandexTokenProvider;

  /// Shows the Yandex login sheet and signs in with the token it gives.
  Future<void> signInWithYandex() async {
    emit(const LoginState(status: LoginStatus.submitting));
    final token = await _yandexTokenProvider.getToken();
    if (token == null) return emit(const LoginState());
    try {
      final member = await _sessionRepository.signInWithYandex(token);
      emit(LoginState(member: member));
    } on PlannerFailure {
      emit(const LoginState(status: LoginStatus.failure));
    }
  }

  Future<void> signOut() async {
    try {
      await _sessionRepository.signOut();
      emit(const LoginState());
    } on PlannerFailure {
      emit(LoginState(status: LoginStatus.failure, member: state.member));
    }
  }
}
