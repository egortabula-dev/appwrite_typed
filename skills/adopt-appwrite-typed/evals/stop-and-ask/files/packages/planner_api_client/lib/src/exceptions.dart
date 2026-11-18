/// Base class of everything the clients of this package throw.
sealed class PlannerApiException implements Exception {
  const PlannerApiException();
}

/// The server has no such row, or the user may not read it.
class RowNotFoundException extends PlannerApiException {
  const RowNotFoundException();
}

/// The server answered 401 or 403.
class ForbiddenException extends PlannerApiException {
  const ForbiddenException();
}

/// The sign-in function refused the Yandex token.
class YandexSignInRefusedException extends PlannerApiException {
  const YandexSignInRefusedException(this.statusCode, this.body);

  final int statusCode;
  final String body;
}

/// Any other failure of a request, the network included.
class RequestException extends PlannerApiException {
  const RequestException(this.error, {this.code});

  final Object error;
  final int? code;

  @override
  String toString() => 'RequestException($code, $error)';
}
