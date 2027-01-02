import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// The ways reading presences can fail.
sealed class GetPresencesException implements ClientFailure {
  const GetPresencesException();

  /// Classifies an error thrown by the SDK call.
  static GetPresencesException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const GetPresencesNoConnection(),
    AppwriteException(type: 'user_blocked') => const GetPresencesBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const GetPresencesMfaRequired(),
    AppwriteException(code: 400, :final message) => GetPresencesRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(code: 401) => const GetPresencesNotSignedIn(),
    AppwriteException(code: 429) => const GetPresencesRateLimited(),
    AppwriteException(serverErrorCode: final code?) => GetPresencesServerError(
      code,
    ),
    _ => GetPresencesUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    GetPresencesNoConnection() => FailureKind.noConnection,
    GetPresencesTimedOut() => FailureKind.timedOut,
    GetPresencesNotSignedIn() => FailureKind.notSignedIn,
    GetPresencesBlocked() => FailureKind.blocked,
    GetPresencesMfaRequired() => FailureKind.mfaRequired,
    GetPresencesRateLimited() => FailureKind.rateLimited,
    GetPresencesRejected() => FailureKind.rejected,
    GetPresencesServerError() => FailureKind.serverError,
    GetPresencesMalformed() => FailureKind.malformed,
    GetPresencesUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
final class GetPresencesNoConnection extends GetPresencesException
    implements NoConnectionFailure {
  /// Creates a [GetPresencesNoConnection].
  const GetPresencesNoConnection();

  @override
  String toString() => 'GetPresencesNoConnection()';
}

/// No answer came within the time limit of the client.
final class GetPresencesTimedOut extends GetPresencesException
    implements TimedOutFailure {
  /// Creates a [GetPresencesTimedOut].
  const GetPresencesTimedOut();

  @override
  String toString() => 'GetPresencesTimedOut()';
}

/// Nobody is signed in, or the session has ended. Guests have no
/// presence and see none.
final class GetPresencesNotSignedIn extends GetPresencesException
    implements NotSignedInFailure {
  /// Creates a [GetPresencesNotSignedIn].
  const GetPresencesNotSignedIn();

  @override
  String toString() => 'GetPresencesNotSignedIn()';
}

/// The account is blocked.
final class GetPresencesBlocked extends GetPresencesException
    implements BlockedFailure {
  /// Creates a [GetPresencesBlocked].
  const GetPresencesBlocked();

  @override
  String toString() => 'GetPresencesBlocked()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class GetPresencesMfaRequired extends GetPresencesException {
  /// Creates a [GetPresencesMfaRequired].
  const GetPresencesMfaRequired();

  @override
  String toString() => 'GetPresencesMfaRequired()';
}

/// Too many requests: try again later.
final class GetPresencesRateLimited extends GetPresencesException
    implements RateLimitedFailure {
  /// Creates a [GetPresencesRateLimited].
  const GetPresencesRateLimited();

  @override
  String toString() => 'GetPresencesRateLimited()';
}

/// The server refused what was sent: a status that is empty or longer than
/// 255 characters, a lifetime of more than 30 days, or metadata it does not
/// take.
final class GetPresencesRejected extends GetPresencesException {
  /// Creates a [GetPresencesRejected].
  const GetPresencesRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetPresencesRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501.
final class GetPresencesServerError extends GetPresencesException
    implements ServerErrorFailure {
  /// Creates a [GetPresencesServerError].
  const GetPresencesServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetPresencesServerError(statusCode: $statusCode)';
}

/// The server answered, but the presence it described could not be read.
final class GetPresencesMalformed extends GetPresencesException
    implements MalformedFailure {
  /// Creates a [GetPresencesMalformed].
  const GetPresencesMalformed(this.failure);

  /// The presence that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetPresencesMalformed($failure)';
}

/// Anything else.
final class GetPresencesUnexpected extends GetPresencesException
    implements UnexpectedFailure {
  /// Creates a [GetPresencesUnexpected].
  const GetPresencesUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetPresencesUnexpected($error)';
}

/// The ways showing the presence of the signed-in account can fail.
sealed class SetPresenceException implements ClientFailure {
  const SetPresenceException();

  /// Classifies an error thrown by the SDK call.
  static SetPresenceException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const SetPresenceNoConnection(),
    AppwriteException(type: 'user_blocked') => const SetPresenceBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const SetPresenceMfaRequired(),
    AppwriteException(code: 400, :final message) => SetPresenceRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(code: 401) => const SetPresenceNotSignedIn(),
    AppwriteException(code: 429) => const SetPresenceRateLimited(),
    AppwriteException(serverErrorCode: final code?) => SetPresenceServerError(
      code,
    ),
    _ => SetPresenceUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    SetPresenceNoConnection() => FailureKind.noConnection,
    SetPresenceTimedOut() => FailureKind.timedOut,
    SetPresenceNotSignedIn() => FailureKind.notSignedIn,
    SetPresenceBlocked() => FailureKind.blocked,
    SetPresenceMfaRequired() => FailureKind.mfaRequired,
    SetPresenceRateLimited() => FailureKind.rateLimited,
    SetPresenceRejected() => FailureKind.rejected,
    SetPresenceServerError() => FailureKind.serverError,
    SetPresenceMalformed() => FailureKind.malformed,
    SetPresenceUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
final class SetPresenceNoConnection extends SetPresenceException
    implements NoConnectionFailure {
  /// Creates a [SetPresenceNoConnection].
  const SetPresenceNoConnection();

  @override
  String toString() => 'SetPresenceNoConnection()';
}

/// No answer came within the time limit of the client.
final class SetPresenceTimedOut extends SetPresenceException
    implements TimedOutFailure {
  /// Creates a [SetPresenceTimedOut].
  const SetPresenceTimedOut();

  @override
  String toString() => 'SetPresenceTimedOut()';
}

/// Nobody is signed in, or the session has ended. Guests have no
/// presence and see none.
final class SetPresenceNotSignedIn extends SetPresenceException
    implements NotSignedInFailure {
  /// Creates a [SetPresenceNotSignedIn].
  const SetPresenceNotSignedIn();

  @override
  String toString() => 'SetPresenceNotSignedIn()';
}

/// The account is blocked.
final class SetPresenceBlocked extends SetPresenceException
    implements BlockedFailure {
  /// Creates a [SetPresenceBlocked].
  const SetPresenceBlocked();

  @override
  String toString() => 'SetPresenceBlocked()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class SetPresenceMfaRequired extends SetPresenceException {
  /// Creates a [SetPresenceMfaRequired].
  const SetPresenceMfaRequired();

  @override
  String toString() => 'SetPresenceMfaRequired()';
}

/// Too many requests: try again later.
final class SetPresenceRateLimited extends SetPresenceException
    implements RateLimitedFailure {
  /// Creates a [SetPresenceRateLimited].
  const SetPresenceRateLimited();

  @override
  String toString() => 'SetPresenceRateLimited()';
}

/// The server refused what was sent: a status that is empty or longer than
/// 255 characters, a lifetime of more than 30 days, or metadata it does not
/// take.
final class SetPresenceRejected extends SetPresenceException {
  /// Creates a [SetPresenceRejected].
  const SetPresenceRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'SetPresenceRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501.
final class SetPresenceServerError extends SetPresenceException
    implements ServerErrorFailure {
  /// Creates a [SetPresenceServerError].
  const SetPresenceServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'SetPresenceServerError(statusCode: $statusCode)';
}

/// The server answered, but the presence it described could not be read.
final class SetPresenceMalformed extends SetPresenceException
    implements MalformedFailure {
  /// Creates a [SetPresenceMalformed].
  const SetPresenceMalformed(this.failure);

  /// The presence that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'SetPresenceMalformed($failure)';
}

/// Anything else.
final class SetPresenceUnexpected extends SetPresenceException
    implements UnexpectedFailure {
  /// Creates a [SetPresenceUnexpected].
  const SetPresenceUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'SetPresenceUnexpected($error)';
}

/// The ways changing the presence of the signed-in account can fail.
sealed class UpdatePresenceException implements ClientFailure {
  const UpdatePresenceException();

  /// Classifies an error thrown by the SDK call.
  static UpdatePresenceException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const UpdatePresenceNoConnection(),
    AppwriteException(type: 'user_blocked') => const UpdatePresenceBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const UpdatePresenceMfaRequired(),
    AppwriteException(type: 'presence_not_found') =>
      const UpdatePresenceNotSet(),
    AppwriteException(code: 400, :final message) => UpdatePresenceRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(code: 401) => const UpdatePresenceNotSignedIn(),
    AppwriteException(code: 429) => const UpdatePresenceRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      UpdatePresenceServerError(
        code,
      ),
    _ => UpdatePresenceUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    UpdatePresenceNoConnection() => FailureKind.noConnection,
    UpdatePresenceTimedOut() => FailureKind.timedOut,
    UpdatePresenceNotSignedIn() => FailureKind.notSignedIn,
    UpdatePresenceBlocked() => FailureKind.blocked,
    UpdatePresenceMfaRequired() => FailureKind.mfaRequired,
    UpdatePresenceNotSet() => FailureKind.notFound,
    UpdatePresenceRateLimited() => FailureKind.rateLimited,
    UpdatePresenceRejected() => FailureKind.rejected,
    UpdatePresenceServerError() => FailureKind.serverError,
    UpdatePresenceUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
final class UpdatePresenceNoConnection extends UpdatePresenceException
    implements NoConnectionFailure {
  /// Creates a [UpdatePresenceNoConnection].
  const UpdatePresenceNoConnection();

  @override
  String toString() => 'UpdatePresenceNoConnection()';
}

/// No answer came within the time limit of the client.
final class UpdatePresenceTimedOut extends UpdatePresenceException
    implements TimedOutFailure {
  /// Creates a [UpdatePresenceTimedOut].
  const UpdatePresenceTimedOut();

  @override
  String toString() => 'UpdatePresenceTimedOut()';
}

/// Nobody is signed in, or the session has ended. Guests have no
/// presence and see none.
final class UpdatePresenceNotSignedIn extends UpdatePresenceException
    implements NotSignedInFailure {
  /// Creates a [UpdatePresenceNotSignedIn].
  const UpdatePresenceNotSignedIn();

  @override
  String toString() => 'UpdatePresenceNotSignedIn()';
}

/// The account is blocked.
final class UpdatePresenceBlocked extends UpdatePresenceException
    implements BlockedFailure {
  /// Creates a [UpdatePresenceBlocked].
  const UpdatePresenceBlocked();

  @override
  String toString() => 'UpdatePresenceBlocked()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class UpdatePresenceMfaRequired extends UpdatePresenceException {
  /// Creates a [UpdatePresenceMfaRequired].
  const UpdatePresenceMfaRequired();

  @override
  String toString() => 'UpdatePresenceMfaRequired()';
}

/// The account shows no presence: it was never set, it expired, or it
/// was removed. Set one with `PresenceClient.set` or `goOnline`.
final class UpdatePresenceNotSet extends UpdatePresenceException
    implements NotFoundFailure {
  /// Creates a [UpdatePresenceNotSet].
  const UpdatePresenceNotSet();

  @override
  String toString() => 'UpdatePresenceNotSet()';
}

/// Too many requests: try again later.
final class UpdatePresenceRateLimited extends UpdatePresenceException
    implements RateLimitedFailure {
  /// Creates a [UpdatePresenceRateLimited].
  const UpdatePresenceRateLimited();

  @override
  String toString() => 'UpdatePresenceRateLimited()';
}

/// The server refused what was sent: a status that is empty or longer than
/// 255 characters, a lifetime of more than 30 days, or metadata it does not
/// take.
final class UpdatePresenceRejected extends UpdatePresenceException {
  /// Creates a [UpdatePresenceRejected].
  const UpdatePresenceRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'UpdatePresenceRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501.
final class UpdatePresenceServerError extends UpdatePresenceException
    implements ServerErrorFailure {
  /// Creates a [UpdatePresenceServerError].
  const UpdatePresenceServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdatePresenceServerError(statusCode: $statusCode)';
}

/// Anything else.
final class UpdatePresenceUnexpected extends UpdatePresenceException
    implements UnexpectedFailure {
  /// Creates a [UpdatePresenceUnexpected].
  const UpdatePresenceUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdatePresenceUnexpected($error)';
}

/// The ways removing the presence of the signed-in account can fail.
sealed class ClearPresenceException implements ClientFailure {
  const ClearPresenceException();

  /// Classifies an error thrown by the SDK call.
  static ClearPresenceException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const ClearPresenceNoConnection(),
    AppwriteException(type: 'user_blocked') => const ClearPresenceBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const ClearPresenceMfaRequired(),
    AppwriteException(code: 400, :final message) => ClearPresenceRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(code: 401) => const ClearPresenceNotSignedIn(),
    AppwriteException(code: 429) => const ClearPresenceRateLimited(),
    AppwriteException(serverErrorCode: final code?) => ClearPresenceServerError(
      code,
    ),
    _ => ClearPresenceUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    ClearPresenceNoConnection() => FailureKind.noConnection,
    ClearPresenceTimedOut() => FailureKind.timedOut,
    ClearPresenceNotSignedIn() => FailureKind.notSignedIn,
    ClearPresenceBlocked() => FailureKind.blocked,
    ClearPresenceMfaRequired() => FailureKind.mfaRequired,
    ClearPresenceRateLimited() => FailureKind.rateLimited,
    ClearPresenceRejected() => FailureKind.rejected,
    ClearPresenceServerError() => FailureKind.serverError,
    ClearPresenceUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
final class ClearPresenceNoConnection extends ClearPresenceException
    implements NoConnectionFailure {
  /// Creates a [ClearPresenceNoConnection].
  const ClearPresenceNoConnection();

  @override
  String toString() => 'ClearPresenceNoConnection()';
}

/// No answer came within the time limit of the client.
final class ClearPresenceTimedOut extends ClearPresenceException
    implements TimedOutFailure {
  /// Creates a [ClearPresenceTimedOut].
  const ClearPresenceTimedOut();

  @override
  String toString() => 'ClearPresenceTimedOut()';
}

/// Nobody is signed in, or the session has ended. Guests have no
/// presence and see none.
final class ClearPresenceNotSignedIn extends ClearPresenceException
    implements NotSignedInFailure {
  /// Creates a [ClearPresenceNotSignedIn].
  const ClearPresenceNotSignedIn();

  @override
  String toString() => 'ClearPresenceNotSignedIn()';
}

/// The account is blocked.
final class ClearPresenceBlocked extends ClearPresenceException
    implements BlockedFailure {
  /// Creates a [ClearPresenceBlocked].
  const ClearPresenceBlocked();

  @override
  String toString() => 'ClearPresenceBlocked()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class ClearPresenceMfaRequired extends ClearPresenceException {
  /// Creates a [ClearPresenceMfaRequired].
  const ClearPresenceMfaRequired();

  @override
  String toString() => 'ClearPresenceMfaRequired()';
}

/// Too many requests: try again later.
final class ClearPresenceRateLimited extends ClearPresenceException
    implements RateLimitedFailure {
  /// Creates a [ClearPresenceRateLimited].
  const ClearPresenceRateLimited();

  @override
  String toString() => 'ClearPresenceRateLimited()';
}

/// The server refused what was sent: a status that is empty or longer than
/// 255 characters, a lifetime of more than 30 days, or metadata it does not
/// take.
final class ClearPresenceRejected extends ClearPresenceException {
  /// Creates a [ClearPresenceRejected].
  const ClearPresenceRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'ClearPresenceRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501.
final class ClearPresenceServerError extends ClearPresenceException
    implements ServerErrorFailure {
  /// Creates a [ClearPresenceServerError].
  const ClearPresenceServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ClearPresenceServerError(statusCode: $statusCode)';
}

/// Anything else.
final class ClearPresenceUnexpected extends ClearPresenceException
    implements UnexpectedFailure {
  /// Creates a [ClearPresenceUnexpected].
  const ClearPresenceUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ClearPresenceUnexpected($error)';
}
