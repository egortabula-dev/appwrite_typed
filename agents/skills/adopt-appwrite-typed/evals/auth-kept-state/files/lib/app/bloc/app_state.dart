part of 'app_bloc.dart';

enum AppStatus { unknown, unauthenticated, onboarding, authenticated }

class AppState extends Equatable {
  const AppState({this.status = AppStatus.unknown, this.user});

  final AppStatus status;

  /// The signed-in user; `null` unless [status] is
  /// [AppStatus.authenticated] or [AppStatus.onboarding].
  final User? user;

  @override
  List<Object?> get props => [status, user];
}
