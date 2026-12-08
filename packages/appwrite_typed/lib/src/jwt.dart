import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/auth.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';

/// A short-lived token that proves to another server who the user is.
///
/// Send it to the backend of the application or to a function; there the
/// server SDK takes it with `setJWT` and acts as the user, with the rights
/// of the user. [I] is the type of the account id.
final class AuthJwt<I> {
  /// Creates an [AuthJwt].
  const AuthJwt({
    required this.value,
    required this.userId,
    required this.sessionId,
    required this.expiresAt,
  });

  /// The token itself.
  final String value;

  /// The account the token speaks for.
  final I userId;

  /// The session the token was made in. The token stops working when the
  /// session ends, whatever [expiresAt] says.
  final SessionId sessionId;

  /// When the token stops working.
  final DateTime expiresAt;

  // The token is left out on purpose: this text ends up in logs.
  @override
  String toString() => 'AuthJwt(userId: $userId, expiresAt: $expiresAt)';
}

/// The ways creating a JWT can fail.
sealed class CreateJwtException implements Exception {
  const CreateJwtException();

  /// Classifies an error thrown by the SDK call.
  static CreateJwtException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const CreateJwtNoConnection(),
        AppwriteException(type: 'user_blocked') => const CreateJwtBlocked(),
        AppwriteException(type: 'user_more_factors_required') =>
          const CreateJwtMfaRequired(),
        AppwriteException(code: 401) => const CreateJwtNotSignedIn(),
        AppwriteException(code: 429) => const CreateJwtRateLimited(),
        AppwriteException(serverErrorCode: final code?) => CreateJwtServerError(
          code,
        ),
        _ => CreateJwtUnexpected(error, stackTrace),
      };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateJwtNoConnection extends CreateJwtException
    implements NoConnectionFailure {
  /// Creates a [CreateJwtNoConnection].
  const CreateJwtNoConnection();

  @override
  String toString() => 'CreateJwtNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class CreateJwtTimedOut extends CreateJwtException
    implements TimedOutFailure {
  /// Creates a [CreateJwtTimedOut].
  const CreateJwtTimedOut();

  @override
  String toString() => 'CreateJwtTimedOut()';
}

/// The account is blocked.
final class CreateJwtBlocked extends CreateJwtException
    implements BlockedFailure {
  /// Creates a [CreateJwtBlocked].
  const CreateJwtBlocked();

  @override
  String toString() => 'CreateJwtBlocked()';
}

/// The lifetime asked for is not one the server gives: it must be above
/// zero and at most [AccountAuth.maximumJwtLifetime]. Nothing was sent.
final class CreateJwtInvalidLifetime extends CreateJwtException {
  /// Creates a [CreateJwtInvalidLifetime].
  const CreateJwtInvalidLifetime();

  @override
  String toString() => 'CreateJwtInvalidLifetime()';
}

/// The server answered, but the token it sent could not be read.
final class CreateJwtMalformed extends CreateJwtException {
  /// Creates a [CreateJwtMalformed].
  const CreateJwtMalformed(this.error, this.stackTrace);

  /// Why the token could not be read.
  final Object error;

  /// The stack trace of [error].
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateJwtMalformed($error)';
}

/// The sign-in is not finished: the second factor is still to be confirmed.
final class CreateJwtMfaRequired extends CreateJwtException {
  /// Creates a [CreateJwtMfaRequired].
  const CreateJwtMfaRequired();

  @override
  String toString() => 'CreateJwtMfaRequired()';
}

/// Nobody is signed in.
final class CreateJwtNotSignedIn extends CreateJwtException
    implements NotSignedInFailure {
  /// Creates a [CreateJwtNotSignedIn].
  const CreateJwtNotSignedIn();

  @override
  String toString() => 'CreateJwtNotSignedIn()';
}

/// Too many requests: try again later.
final class CreateJwtRateLimited extends CreateJwtException
    implements RateLimitedFailure {
  /// Creates a [CreateJwtRateLimited].
  const CreateJwtRateLimited();

  @override
  String toString() => 'CreateJwtRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class CreateJwtServerError extends CreateJwtException
    implements ServerErrorFailure {
  /// Creates a [CreateJwtServerError].
  const CreateJwtServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'CreateJwtServerError(statusCode: $statusCode)';
}

/// Anything else.
final class CreateJwtUnexpected extends CreateJwtException
    implements UnexpectedFailure {
  /// Creates a [CreateJwtUnexpected].
  const CreateJwtUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateJwtUnexpected($error)';
}
