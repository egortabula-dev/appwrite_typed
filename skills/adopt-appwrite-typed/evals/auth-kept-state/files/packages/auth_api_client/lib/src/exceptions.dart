/// Base class of everything `AuthApiClient` throws.
sealed class AuthApiException implements Exception {
  const AuthApiException();
}

/// Wrong email or password.
class InvalidCredentialsException extends AuthApiException {
  const InvalidCredentialsException();
}

/// An account with this email already exists.
class EmailAlreadyUsedException extends AuthApiException {
  const EmailAlreadyUsedException();
}

/// The server answered 429.
class TooManyRequestsException extends AuthApiException {
  const TooManyRequestsException();
}

/// Nobody is signed in, and the request needs a session.
class NotSignedInException extends AuthApiException {
  const NotSignedInException();
}

/// Any other failure of a request, the network included.
class AuthRequestException extends AuthApiException {
  const AuthRequestException(this.error, {this.code});

  final Object error;
  final int? code;

  @override
  String toString() => 'AuthRequestException($code, $error)';
}
