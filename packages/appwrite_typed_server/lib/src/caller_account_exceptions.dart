import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// The ways reading the account of the caller, its sessions, identities or factors can fail.
///
/// `CallerAccount` classifies the errors of `dart_appwrite` into these.
sealed class GetCallerException implements ClientFailure {
  const GetCallerException();

  @override
  FailureKind get kind => switch (this) {
    GetCallerNoConnection() => FailureKind.noConnection,
    GetCallerTimedOut() => FailureKind.timedOut,
    GetCallerNotSignedIn() => FailureKind.notSignedIn,
    GetCallerBlocked() => FailureKind.blocked,
    GetCallerMfaRequired() => FailureKind.mfaRequired,
    GetCallerNotFound() => FailureKind.notFound,
    GetCallerForbidden() => FailureKind.forbidden,
    GetCallerRateLimited() => FailureKind.rateLimited,
    GetCallerServerError() => FailureKind.serverError,
    GetCallerMalformed() => FailureKind.malformed,
    GetCallerUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetCallerNoConnection extends GetCallerException
    implements NoConnectionFailure {
  /// Creates a [GetCallerNoConnection].
  const GetCallerNoConnection();

  @override
  String toString() => 'GetCallerNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetCallerTimedOut extends GetCallerException
    implements TimedOutFailure {
  /// Creates a [GetCallerTimedOut].
  const GetCallerTimedOut();

  @override
  String toString() => 'GetCallerTimedOut()';
}

/// The client speaks for nobody: it has no JWT or session of a user, or the
/// one it has expired, is not valid or was ended.
final class GetCallerNotSignedIn extends GetCallerException
    implements NotSignedInFailure {
  /// Creates a [GetCallerNotSignedIn].
  const GetCallerNotSignedIn();

  @override
  String toString() => 'GetCallerNotSignedIn()';
}

/// The account of the caller is blocked.
final class GetCallerBlocked extends GetCallerException
    implements BlockedFailure {
  /// Creates a [GetCallerBlocked].
  const GetCallerBlocked();

  @override
  String toString() => 'GetCallerBlocked()';
}

/// The session of the caller has not passed the second factor yet: the
/// account is out of reach until it does.
final class GetCallerMfaRequired extends GetCallerException {
  /// Creates a [GetCallerMfaRequired].
  const GetCallerMfaRequired();

  @override
  String toString() => 'GetCallerMfaRequired()';
}

/// There is no session or identity with this id on the account.
final class GetCallerNotFound extends GetCallerException
    implements NotFoundFailure {
  /// Creates a [GetCallerNotFound].
  const GetCallerNotFound();

  @override
  String toString() => 'GetCallerNotFound()';
}

/// The caller is not allowed to do this.
final class GetCallerForbidden extends GetCallerException
    implements ForbiddenFailure {
  /// Creates a [GetCallerForbidden].
  const GetCallerForbidden();

  @override
  String toString() => 'GetCallerForbidden()';
}

/// Too many requests: try again later.
final class GetCallerRateLimited extends GetCallerException
    implements RateLimitedFailure {
  /// Creates a [GetCallerRateLimited].
  const GetCallerRateLimited();

  @override
  String toString() => 'GetCallerRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetCallerServerError extends GetCallerException
    implements ServerErrorFailure {
  /// Creates a [GetCallerServerError].
  const GetCallerServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetCallerServerError(statusCode: $statusCode)';
}

/// The server answered, but the answer could not be read: the preferences
/// do not decode as the model of the spec, or a field is not what this
/// build expects.
final class GetCallerMalformed extends GetCallerException
    implements MalformedFailure {
  /// Creates a [GetCallerMalformed].
  const GetCallerMalformed(this.failure);

  /// What failed to decode and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetCallerMalformed($failure)';
}

/// Nothing this operation knows about.
final class GetCallerUnexpected extends GetCallerException
    implements UnexpectedFailure {
  /// Creates a [GetCallerUnexpected].
  const GetCallerUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetCallerUnexpected($error)';
}

/// The ways changing the account of the caller or ending its sessions can fail.
///
/// `CallerAccount` classifies the errors of `dart_appwrite` into these.
sealed class UpdateCallerException implements ClientFailure {
  const UpdateCallerException();

  @override
  FailureKind get kind => switch (this) {
    UpdateCallerNoConnection() => FailureKind.noConnection,
    UpdateCallerTimedOut() => FailureKind.timedOut,
    UpdateCallerNotSignedIn() => FailureKind.notSignedIn,
    UpdateCallerBlocked() => FailureKind.blocked,
    UpdateCallerMfaRequired() => FailureKind.mfaRequired,
    UpdateCallerNotFound() => FailureKind.notFound,
    UpdateCallerWrongPassword() => FailureKind.rejected,
    UpdateCallerAlreadyExists() => FailureKind.alreadyExists,
    UpdateCallerPasswordRejected() => FailureKind.rejected,
    UpdateCallerForbidden() => FailureKind.forbidden,
    UpdateCallerRateLimited() => FailureKind.rateLimited,
    UpdateCallerRejected() => FailureKind.rejected,
    UpdateCallerServerError() => FailureKind.serverError,
    UpdateCallerMalformed() => FailureKind.malformed,
    UpdateCallerUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateCallerNoConnection extends UpdateCallerException
    implements NoConnectionFailure {
  /// Creates an [UpdateCallerNoConnection].
  const UpdateCallerNoConnection();

  @override
  String toString() => 'UpdateCallerNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UpdateCallerTimedOut extends UpdateCallerException
    implements TimedOutFailure {
  /// Creates an [UpdateCallerTimedOut].
  const UpdateCallerTimedOut();

  @override
  String toString() => 'UpdateCallerTimedOut()';
}

/// The client speaks for nobody: it has no JWT or session of a user, or the
/// one it has expired, is not valid or was ended.
final class UpdateCallerNotSignedIn extends UpdateCallerException
    implements NotSignedInFailure {
  /// Creates an [UpdateCallerNotSignedIn].
  const UpdateCallerNotSignedIn();

  @override
  String toString() => 'UpdateCallerNotSignedIn()';
}

/// The account of the caller is blocked.
final class UpdateCallerBlocked extends UpdateCallerException
    implements BlockedFailure {
  /// Creates an [UpdateCallerBlocked].
  const UpdateCallerBlocked();

  @override
  String toString() => 'UpdateCallerBlocked()';
}

/// The session of the caller has not passed the second factor yet: the
/// account is out of reach until it does.
final class UpdateCallerMfaRequired extends UpdateCallerException {
  /// Creates an [UpdateCallerMfaRequired].
  const UpdateCallerMfaRequired();

  @override
  String toString() => 'UpdateCallerMfaRequired()';
}

/// There is no session or identity with this id on the account.
final class UpdateCallerNotFound extends UpdateCallerException
    implements NotFoundFailure {
  /// Creates an [UpdateCallerNotFound].
  const UpdateCallerNotFound();

  @override
  String toString() => 'UpdateCallerNotFound()';
}

/// The current password given to confirm the change is wrong.
final class UpdateCallerWrongPassword extends UpdateCallerException {
  /// Creates an [UpdateCallerWrongPassword].
  const UpdateCallerWrongPassword();

  @override
  String toString() => 'UpdateCallerWrongPassword()';
}

/// Another account already has this email or phone number.
final class UpdateCallerAlreadyExists extends UpdateCallerException
    implements AlreadyExistsFailure {
  /// Creates an [UpdateCallerAlreadyExists].
  const UpdateCallerAlreadyExists();

  @override
  String toString() => 'UpdateCallerAlreadyExists()';
}

/// The password policy of the project refuses the new password: it is one
/// of the last passwords of the user, or it holds the name, the email or
/// the phone number of the user.
final class UpdateCallerPasswordRejected extends UpdateCallerException {
  /// Creates an [UpdateCallerPasswordRejected].
  const UpdateCallerPasswordRejected(this.reason);

  /// Why the policy refuses it.
  final PasswordRejection reason;

  @override
  String toString() => 'UpdateCallerPasswordRejected(reason: ${reason.name})';
}

/// The caller is not allowed to do this.
final class UpdateCallerForbidden extends UpdateCallerException
    implements ForbiddenFailure {
  /// Creates an [UpdateCallerForbidden].
  const UpdateCallerForbidden();

  @override
  String toString() => 'UpdateCallerForbidden()';
}

/// Too many requests: try again later.
final class UpdateCallerRateLimited extends UpdateCallerException
    implements RateLimitedFailure {
  /// Creates an [UpdateCallerRateLimited].
  const UpdateCallerRateLimited();

  @override
  String toString() => 'UpdateCallerRateLimited()';
}

/// The server refused a value: an email or a phone number that is not
/// valid, a password that is too short. [message] is what the server said,
/// for a log.
final class UpdateCallerRejected extends UpdateCallerException {
  /// Creates an [UpdateCallerRejected].
  const UpdateCallerRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'UpdateCallerRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UpdateCallerServerError extends UpdateCallerException
    implements ServerErrorFailure {
  /// Creates an [UpdateCallerServerError].
  const UpdateCallerServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateCallerServerError(statusCode: $statusCode)';
}

/// The server answered, but the answer could not be read: the preferences
/// do not decode as the model of the spec, or a field is not what this
/// build expects.
final class UpdateCallerMalformed extends UpdateCallerException
    implements MalformedFailure {
  /// Creates an [UpdateCallerMalformed].
  const UpdateCallerMalformed(this.failure);

  /// What failed to decode and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateCallerMalformed($failure)';
}

/// Nothing this operation knows about.
final class UpdateCallerUnexpected extends UpdateCallerException
    implements UnexpectedFailure {
  /// Creates an [UpdateCallerUnexpected].
  const UpdateCallerUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateCallerUnexpected($error)';
}
