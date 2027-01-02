import 'package:appwrite_typed_core/src/failures.dart';
import 'package:fpdart/fpdart.dart';

/// The widest image the server renders, for the sides of every image but a
/// QR code and a screenshot's viewport.
const maximumAvatarSize = 2000;

/// The ways reading an image of `AvatarsClient` can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetAvatarException implements ClientFailure {
  const GetAvatarException();

  @override
  FailureKind get kind => switch (this) {
    GetAvatarNoConnection() => FailureKind.noConnection,
    GetAvatarTimedOut() => FailureKind.timedOut,
    GetAvatarForbidden() => FailureKind.forbidden,
    GetAvatarNotFound() => FailureKind.notFound,
    GetAvatarRateLimited() => FailureKind.rateLimited,
    GetAvatarRejected() => FailureKind.rejected,
    GetAvatarServerError() => FailureKind.serverError,
    GetAvatarUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
final class GetAvatarNoConnection extends GetAvatarException
    implements NoConnectionFailure {
  /// Creates a [GetAvatarNoConnection].
  const GetAvatarNoConnection();

  @override
  String toString() => 'GetAvatarNoConnection()';
}

/// No answer came within the time limit of the client.
final class GetAvatarTimedOut extends GetAvatarException
    implements TimedOutFailure {
  /// Creates a [GetAvatarTimedOut].
  const GetAvatarTimedOut();

  @override
  String toString() => 'GetAvatarTimedOut()';
}

/// The caller may not read it: an API key without the `avatars.read`
/// scope.
final class GetAvatarForbidden extends GetAvatarException
    implements ForbiddenFailure {
  /// Creates a [GetAvatarForbidden].
  const GetAvatarForbidden();

  @override
  String toString() => 'GetAvatarForbidden()';
}

/// The site has no such image, or no icon.
final class GetAvatarNotFound extends GetAvatarException
    implements NotFoundFailure {
  /// Creates a [GetAvatarNotFound].
  const GetAvatarNotFound();

  @override
  String toString() => 'GetAvatarNotFound()';
}

/// Too many requests: try again later.
final class GetAvatarRateLimited extends GetAvatarException
    implements RateLimitedFailure {
  /// Creates a [GetAvatarRateLimited].
  const GetAvatarRateLimited();

  @override
  String toString() => 'GetAvatarRateLimited()';
}

/// The server refused the request as invalid: a size out of range, or an
/// address that is not public.
final class GetAvatarRejected extends GetAvatarException {
  /// Creates a [GetAvatarRejected].
  const GetAvatarRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetAvatarRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetAvatarServerError extends GetAvatarException
    implements ServerErrorFailure {
  /// Creates a [GetAvatarServerError].
  const GetAvatarServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetAvatarServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetAvatarUnexpected extends GetAvatarException
    implements UnexpectedFailure {
  /// Creates a [GetAvatarUnexpected].
  const GetAvatarUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetAvatarUnexpected($error)';
}
