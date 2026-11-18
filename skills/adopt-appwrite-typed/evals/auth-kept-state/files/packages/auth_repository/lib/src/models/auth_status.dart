import 'package:auth_repository/src/models/user.dart';
import 'package:equatable/equatable.dart';

/// Who is signed in, as far as the app knows.
sealed class AuthStatus extends Equatable {
  const AuthStatus();
}

/// The app has just started and has asked nobody yet.
final class AuthStatusUnknown extends AuthStatus {
  const AuthStatusUnknown();

  @override
  List<Object?> get props => [];
}

final class Unauthenticated extends AuthStatus {
  const Unauthenticated();

  @override
  List<Object?> get props => [];
}

final class Authenticated extends AuthStatus {
  const Authenticated(this.user, {this.isFromCache = false});

  final User user;

  /// `true` while the user comes from the last run of the app and the server
  /// has not confirmed them yet.
  final bool isFromCache;

  @override
  List<Object?> get props => [user, isFromCache];
}
