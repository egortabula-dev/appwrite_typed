part of 'app_bloc.dart';

sealed class AppEvent {
  const AppEvent();
}

/// The app has started: find out who is signed in.
final class AppStarted extends AppEvent {
  const AppStarted();
}

final class AppSignOutRequested extends AppEvent {
  const AppSignOutRequested();
}

final class AppThemeChanged extends AppEvent {
  const AppThemeChanged(this.theme);

  final AppTheme theme;
}

final class _AppAuthStatusChanged extends AppEvent {
  const _AppAuthStatusChanged(this.status);

  final AuthStatus status;
}
