import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// The ceremony of WebAuthn on the device: it gets the `publicKey` options
/// the server made and gives the credential of the authenticator in the JSON
/// form of `PublicKeyCredential.toJSON()`, or `None` when the user cancelled.
///
/// The application performs it with what its platform has: a passkey
/// plugin on Android and iOS, `navigator.credentials` on the web. The same
/// function serves both ways: the options of `addPasskey` are
/// for `create`, those of `signInWithPasskey` for `get`, and
/// they say which by themselves (`user` is only in the first).
typedef PasskeyCeremony =
    Future<Option<Map<String, dynamic>>> Function(
      Map<String, dynamic> publicKey,
    );

/// Thrown inside the package when a [PasskeyCeremony] gives `None`.
///
/// Part of the machinery of the auth client; not exported from the package.
final class PasskeyCeremonyCancelled implements Exception {
  /// Creates a [PasskeyCeremonyCancelled].
  const PasskeyCeremonyCancelled();
}

/// The ways reading, adding, renaming or removing a passkey of the account
/// can fail.
sealed class PasskeyException implements ClientFailure {
  const PasskeyException();

  /// Classifies an error thrown by the SDK call.
  static PasskeyException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const PasskeyNoConnection(),
        PasskeyCeremonyCancelled() => const PasskeyCancelled(),
        // `user_invalid_token` is what verifying a passkey answers when the
        // project has no relying party to check it against.
        AppwriteException(
          type: 'user_auth_method_unsupported' || 'user_invalid_token',
        ) =>
          const PasskeyDisabled(),
        AppwriteException(type: 'user_reauthentication_required') =>
          const PasskeyReauthenticationRequired(),
        AppwriteException(type: 'user_passkey_not_found') =>
          const PasskeyNotFound(),
        AppwriteException(type: 'user_passkey_already_exists') =>
          const PasskeyAlreadyExists(),
        AppwriteException(type: 'user_passkey_limit_exceeded') =>
          const PasskeyLimitReached(),
        AppwriteException(type: 'user_passkey_invalid', :final message) =>
          PasskeyInvalid(Option.fromNullable(message)),
        AppwriteException(type: 'user_more_factors_required') =>
          const PasskeyMfaRequired(),
        AppwriteException(code: 401) => const PasskeyNotSignedIn(),
        AppwriteException(code: 429) => const PasskeyRateLimited(),
        AppwriteException(code: 400, :final message) => PasskeyRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) => PasskeyServerError(
          code,
        ),
        _ => PasskeyUnexpected(error, stackTrace),
      };

  @override
  FailureKind get kind => switch (this) {
    PasskeyNoConnection() => FailureKind.noConnection,
    PasskeyTimedOut() => FailureKind.timedOut,
    PasskeyCancelled() => FailureKind.cancelled,
    PasskeyDisabled() => FailureKind.unavailable,
    PasskeyReauthenticationRequired() => FailureKind.conflict,
    PasskeyNotFound() => FailureKind.notFound,
    PasskeyAlreadyExists() => FailureKind.alreadyExists,
    PasskeyLimitReached() => FailureKind.conflict,
    PasskeyInvalid() => FailureKind.rejected,
    PasskeyMfaRequired() => FailureKind.mfaRequired,
    PasskeyMalformed() => FailureKind.malformed,
    PasskeyNotSignedIn() => FailureKind.notSignedIn,
    PasskeyRateLimited() => FailureKind.rateLimited,
    PasskeyRejected() => FailureKind.rejected,
    PasskeyServerError() => FailureKind.serverError,
    PasskeyUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class PasskeyNoConnection extends PasskeyException
    implements NoConnectionFailure {
  /// Creates a [PasskeyNoConnection].
  const PasskeyNoConnection();

  @override
  String toString() => 'PasskeyNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class PasskeyTimedOut extends PasskeyException
    implements TimedOutFailure {
  /// Creates a [PasskeyTimedOut].
  const PasskeyTimedOut();

  @override
  String toString() => 'PasskeyTimedOut()';
}

/// The user cancelled the ceremony on the device: nothing was added.
final class PasskeyCancelled extends PasskeyException {
  /// Creates a [PasskeyCancelled].
  const PasskeyCancelled();

  @override
  String toString() => 'PasskeyCancelled()';
}

/// Passkeys are turned off in the project, or it has no relying party: a
/// domain of the application set in the passkey policy and added as a web
/// platform.
final class PasskeyDisabled extends PasskeyException {
  /// Creates a [PasskeyDisabled].
  const PasskeyDisabled();

  @override
  String toString() => 'PasskeyDisabled()';
}

/// Adding or removing a passkey asks for a session made, or a second factor
/// confirmed, in the last ten minutes: sign in again, then repeat.
final class PasskeyReauthenticationRequired extends PasskeyException {
  /// Creates a [PasskeyReauthenticationRequired].
  const PasskeyReauthenticationRequired();

  @override
  String toString() => 'PasskeyReauthenticationRequired()';
}

/// The account has no passkey with this id, or its registration was not
/// finished.
final class PasskeyNotFound extends PasskeyException
    implements NotFoundFailure {
  /// Creates a [PasskeyNotFound].
  const PasskeyNotFound();

  @override
  String toString() => 'PasskeyNotFound()';
}

/// The passkey is registered in the project already, or the id is taken.
final class PasskeyAlreadyExists extends PasskeyException
    implements AlreadyExistsFailure {
  /// Creates a [PasskeyAlreadyExists].
  const PasskeyAlreadyExists();

  @override
  String toString() => 'PasskeyAlreadyExists()';
}

/// The account has the most passkeys the server allows, ten: remove one
/// first.
final class PasskeyLimitReached extends PasskeyException {
  /// Creates a [PasskeyLimitReached].
  const PasskeyLimitReached();

  @override
  String toString() => 'PasskeyLimitReached()';
}

/// The server could not verify the credential of the authenticator: the
/// ceremony has to start again.
final class PasskeyInvalid extends PasskeyException {
  /// Creates a [PasskeyInvalid].
  const PasskeyInvalid(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'PasskeyInvalid($message)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class PasskeyMfaRequired extends PasskeyException {
  /// Creates a [PasskeyMfaRequired].
  const PasskeyMfaRequired();

  @override
  String toString() => 'PasskeyMfaRequired()';
}

/// A passkey the server sent could not be read.
final class PasskeyMalformed extends PasskeyException
    implements MalformedFailure {
  /// Creates a [PasskeyMalformed].
  const PasskeyMalformed(this.failure);

  /// The passkey that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'PasskeyMalformed($failure)';
}

/// Nobody is signed in.
final class PasskeyNotSignedIn extends PasskeyException
    implements NotSignedInFailure {
  /// Creates a [PasskeyNotSignedIn].
  const PasskeyNotSignedIn();

  @override
  String toString() => 'PasskeyNotSignedIn()';
}

/// Too many requests: try again later.
final class PasskeyRateLimited extends PasskeyException
    implements RateLimitedFailure {
  /// Creates a [PasskeyRateLimited].
  const PasskeyRateLimited();

  @override
  String toString() => 'PasskeyRateLimited()';
}

/// The server refused the request as invalid, for example a name longer
/// than 128 characters.
final class PasskeyRejected extends PasskeyException {
  /// Creates a [PasskeyRejected].
  const PasskeyRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'PasskeyRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class PasskeyServerError extends PasskeyException
    implements ServerErrorFailure {
  /// Creates a [PasskeyServerError].
  const PasskeyServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'PasskeyServerError(statusCode: $statusCode)';
}

/// Anything else.
final class PasskeyUnexpected extends PasskeyException
    implements UnexpectedFailure {
  /// Creates a [PasskeyUnexpected].
  const PasskeyUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'PasskeyUnexpected($error)';
}
