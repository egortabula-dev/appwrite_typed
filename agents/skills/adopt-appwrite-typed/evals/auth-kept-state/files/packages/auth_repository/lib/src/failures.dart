/// Why an operation of the repository did not succeed.
sealed class AuthFailure implements Exception {
  const AuthFailure();
}

/// Wrong email or password.
class InvalidCredentials extends AuthFailure {
  const InvalidCredentials();
}

/// The email belongs to another account.
class EmailAlreadyInUse extends AuthFailure {
  const EmailAlreadyInUse();
}

/// The server asks to slow down.
class TooManyAttempts extends AuthFailure {
  const TooManyAttempts();
}

/// Everything else.
class AuthUnknownFailure extends AuthFailure {
  const AuthUnknownFailure(this.error);

  final Object error;
}
