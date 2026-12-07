import 'dart:async';

import 'package:auth_repository/auth_repository.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

part 'app_event.dart';
part 'app_state.dart';

/// Decides which part of the app the user sees: the splash, the sign-in
/// page, the onboarding or the cabinet.
class AppBloc extends Bloc<AppEvent, AppState> {
  AppBloc({required this._authRepository}) : super(const AppState()) {
    on<AppStarted>(_onStarted);
    on<_AppAuthStatusChanged>(_onAuthStatusChanged);
    on<AppSignOutRequested>(_onSignOutRequested);
    on<AppThemeChanged>(_onThemeChanged);
    _statusSubscription = _authRepository.status.listen(
      (status) => add(_AppAuthStatusChanged(status)),
    );
  }

  final AuthRepository _authRepository;
  late final StreamSubscription<AuthStatus> _statusSubscription;

  Future<void> _onStarted(AppStarted event, Emitter<AppState> emit) =>
      _authRepository.restore();

  void _onAuthStatusChanged(
    _AppAuthStatusChanged event,
    Emitter<AppState> emit,
  ) {
    emit(switch (event.status) {
      AuthStatusUnknown() => const AppState(),
      Unauthenticated() => const AppState(status: AppStatus.unauthenticated),
      Authenticated(:final user) => AppState(
        status: user.onboarded ? AppStatus.authenticated : AppStatus.onboarding,
        user: user,
      ),
    });
  }

  Future<void> _onSignOutRequested(
    AppSignOutRequested event,
    Emitter<AppState> emit,
  ) async {
    try {
      await _authRepository.signOut();
    } on AuthFailure {
      // The status stream stays as it was: the user is still signed in.
    }
  }

  Future<void> _onThemeChanged(
    AppThemeChanged event,
    Emitter<AppState> emit,
  ) async {
    try {
      await _authRepository.setTheme(event.theme);
    } on AuthFailure {
      // The theme stays as it was.
    }
  }

  @override
  Future<void> close() async {
    await _statusSubscription.cancel();
    return super.close();
  }
}
