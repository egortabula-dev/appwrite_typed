import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// The ways creating a team can fail.
sealed class CreateTeamException implements ClientFailure {
  const CreateTeamException();

  /// Classifies an error thrown by the SDK call.
  static CreateTeamException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const CreateTeamNoConnection(),
    AppwriteException(type: 'user_blocked') => const CreateTeamBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const CreateTeamMfaRequired(),
    AppwriteException(type: 'team_already_exists') ||
    AppwriteException(code: 409) => const CreateTeamAlreadyExists(),
    AppwriteException(code: 400, :final message) => CreateTeamRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(code: 401) => const CreateTeamNotSignedIn(),
    AppwriteException(code: 429) => const CreateTeamRateLimited(),
    AppwriteException(serverErrorCode: final code?) => CreateTeamServerError(
      code,
    ),
    _ => CreateTeamUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    CreateTeamNoConnection() => FailureKind.noConnection,
    CreateTeamTimedOut() => FailureKind.timedOut,
    CreateTeamAlreadyExists() => FailureKind.alreadyExists,
    CreateTeamBlocked() => FailureKind.blocked,
    CreateTeamInvalidName() => FailureKind.rejected,
    CreateTeamMalformed() => FailureKind.malformed,
    CreateTeamMfaRequired() => FailureKind.mfaRequired,
    CreateTeamNotSignedIn() => FailureKind.notSignedIn,
    CreateTeamRateLimited() => FailureKind.rateLimited,
    CreateTeamRejected() => FailureKind.rejected,
    CreateTeamServerError() => FailureKind.serverError,
    CreateTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateTeamNoConnection extends CreateTeamException
    implements NoConnectionFailure {
  /// Creates a [CreateTeamNoConnection].
  const CreateTeamNoConnection();

  @override
  String toString() => 'CreateTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class CreateTeamTimedOut extends CreateTeamException
    implements TimedOutFailure {
  /// Creates a [CreateTeamTimedOut].
  const CreateTeamTimedOut();

  @override
  String toString() => 'CreateTeamTimedOut()';
}

/// A team with this id exists already.
final class CreateTeamAlreadyExists extends CreateTeamException
    implements AlreadyExistsFailure {
  /// Creates a [CreateTeamAlreadyExists].
  const CreateTeamAlreadyExists();

  @override
  String toString() => 'CreateTeamAlreadyExists()';
}

/// The account is blocked.
final class CreateTeamBlocked extends CreateTeamException
    implements BlockedFailure {
  /// Creates a [CreateTeamBlocked].
  const CreateTeamBlocked();

  @override
  String toString() => 'CreateTeamBlocked()';
}

/// The name is empty, or longer than 128 characters. Nothing was sent.
final class CreateTeamInvalidName extends CreateTeamException {
  /// Creates a [CreateTeamInvalidName].
  const CreateTeamInvalidName();

  @override
  String toString() => 'CreateTeamInvalidName()';
}

/// The server answered, but the team it described could not be read.
final class CreateTeamMalformed extends CreateTeamException
    implements MalformedFailure {
  /// Creates a [CreateTeamMalformed].
  const CreateTeamMalformed(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'CreateTeamMalformed($failure)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class CreateTeamMfaRequired extends CreateTeamException {
  /// Creates a [CreateTeamMfaRequired].
  const CreateTeamMfaRequired();

  @override
  String toString() => 'CreateTeamMfaRequired()';
}

/// Nobody is signed in, or the session has ended.
final class CreateTeamNotSignedIn extends CreateTeamException
    implements NotSignedInFailure {
  /// Creates a [CreateTeamNotSignedIn].
  const CreateTeamNotSignedIn();

  @override
  String toString() => 'CreateTeamNotSignedIn()';
}

/// Too many requests: try again later.
final class CreateTeamRateLimited extends CreateTeamException
    implements RateLimitedFailure {
  /// Creates a [CreateTeamRateLimited].
  const CreateTeamRateLimited();

  @override
  String toString() => 'CreateTeamRateLimited()';
}

/// The server refused the request as invalid.
final class CreateTeamRejected extends CreateTeamException {
  /// Creates a [CreateTeamRejected].
  const CreateTeamRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'CreateTeamRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class CreateTeamServerError extends CreateTeamException
    implements ServerErrorFailure {
  /// Creates a [CreateTeamServerError].
  const CreateTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'CreateTeamServerError(statusCode: $statusCode)';
}

/// Anything else.
final class CreateTeamUnexpected extends CreateTeamException
    implements UnexpectedFailure {
  /// Creates a [CreateTeamUnexpected].
  const CreateTeamUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateTeamUnexpected($error)';
}

/// The ways listing the teams of the signed-in account can fail.
sealed class GetTeamsException implements ClientFailure {
  const GetTeamsException();

  /// Classifies an error thrown by the SDK call.
  static GetTeamsException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const GetTeamsNoConnection(),
    AppwriteException(type: 'user_blocked') => const GetTeamsBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const GetTeamsMfaRequired(),
    AppwriteException(code: 400, :final message) => GetTeamsRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(code: 401) => const GetTeamsNotSignedIn(),
    AppwriteException(code: 429) => const GetTeamsRateLimited(),
    AppwriteException(serverErrorCode: final code?) => GetTeamsServerError(
      code,
    ),
    _ => GetTeamsUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    GetTeamsNoConnection() => FailureKind.noConnection,
    GetTeamsTimedOut() => FailureKind.timedOut,
    GetTeamsBlocked() => FailureKind.blocked,
    GetTeamsMfaRequired() => FailureKind.mfaRequired,
    GetTeamsNotSignedIn() => FailureKind.notSignedIn,
    GetTeamsRateLimited() => FailureKind.rateLimited,
    GetTeamsRejected() => FailureKind.rejected,
    GetTeamsServerError() => FailureKind.serverError,
    GetTeamsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetTeamsNoConnection extends GetTeamsException
    implements NoConnectionFailure {
  /// Creates a [GetTeamsNoConnection].
  const GetTeamsNoConnection();

  @override
  String toString() => 'GetTeamsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetTeamsTimedOut extends GetTeamsException
    implements TimedOutFailure {
  /// Creates a [GetTeamsTimedOut].
  const GetTeamsTimedOut();

  @override
  String toString() => 'GetTeamsTimedOut()';
}

/// The account is blocked.
final class GetTeamsBlocked extends GetTeamsException
    implements BlockedFailure {
  /// Creates a [GetTeamsBlocked].
  const GetTeamsBlocked();

  @override
  String toString() => 'GetTeamsBlocked()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class GetTeamsMfaRequired extends GetTeamsException {
  /// Creates a [GetTeamsMfaRequired].
  const GetTeamsMfaRequired();

  @override
  String toString() => 'GetTeamsMfaRequired()';
}

/// Nobody is signed in, or the session has ended.
final class GetTeamsNotSignedIn extends GetTeamsException
    implements NotSignedInFailure {
  /// Creates a [GetTeamsNotSignedIn].
  const GetTeamsNotSignedIn();

  @override
  String toString() => 'GetTeamsNotSignedIn()';
}

/// Too many requests: try again later.
final class GetTeamsRateLimited extends GetTeamsException
    implements RateLimitedFailure {
  /// Creates a [GetTeamsRateLimited].
  const GetTeamsRateLimited();

  @override
  String toString() => 'GetTeamsRateLimited()';
}

/// The server refused the request as invalid, for example a
/// query or a role it does not take.
final class GetTeamsRejected extends GetTeamsException {
  /// Creates a [GetTeamsRejected].
  const GetTeamsRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetTeamsRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetTeamsServerError extends GetTeamsException
    implements ServerErrorFailure {
  /// Creates a [GetTeamsServerError].
  const GetTeamsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetTeamsServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetTeamsUnexpected extends GetTeamsException
    implements UnexpectedFailure {
  /// Creates a [GetTeamsUnexpected].
  const GetTeamsUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetTeamsUnexpected($error)';
}

/// The ways reading a team, or its preferences, can fail.
sealed class GetTeamException implements ClientFailure {
  const GetTeamException();

  /// Classifies an error thrown by the SDK call.
  static GetTeamException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const GetTeamNoConnection(),
    AppwriteException(type: 'user_blocked') => const GetTeamBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const GetTeamMfaRequired(),
    AppwriteException(type: 'team_not_found') ||
    AppwriteException(code: 404) => const GetTeamNotFound(),
    AppwriteException(code: 401) => const GetTeamNotSignedIn(),
    AppwriteException(code: 429) => const GetTeamRateLimited(),
    AppwriteException(serverErrorCode: final code?) => GetTeamServerError(code),
    _ => GetTeamUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    GetTeamNoConnection() => FailureKind.noConnection,
    GetTeamTimedOut() => FailureKind.timedOut,
    GetTeamBlocked() => FailureKind.blocked,
    GetTeamMalformed() => FailureKind.malformed,
    GetTeamMfaRequired() => FailureKind.mfaRequired,
    GetTeamNotFound() => FailureKind.notFound,
    GetTeamNotSignedIn() => FailureKind.notSignedIn,
    GetTeamRateLimited() => FailureKind.rateLimited,
    GetTeamServerError() => FailureKind.serverError,
    GetTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetTeamNoConnection extends GetTeamException
    implements NoConnectionFailure {
  /// Creates a [GetTeamNoConnection].
  const GetTeamNoConnection();

  @override
  String toString() => 'GetTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetTeamTimedOut extends GetTeamException
    implements TimedOutFailure {
  /// Creates a [GetTeamTimedOut].
  const GetTeamTimedOut();

  @override
  String toString() => 'GetTeamTimedOut()';
}

/// The account is blocked.
final class GetTeamBlocked extends GetTeamException implements BlockedFailure {
  /// Creates a [GetTeamBlocked].
  const GetTeamBlocked();

  @override
  String toString() => 'GetTeamBlocked()';
}

/// The server answered, but the team it described could not be read.
final class GetTeamMalformed extends GetTeamException
    implements MalformedFailure {
  /// Creates a [GetTeamMalformed].
  const GetTeamMalformed(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetTeamMalformed($failure)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class GetTeamMfaRequired extends GetTeamException {
  /// Creates a [GetTeamMfaRequired].
  const GetTeamMfaRequired();

  @override
  String toString() => 'GetTeamMfaRequired()';
}

/// There is no such team, or the account is not a member of it. An
/// invitation that is not accepted yet does not make one a member.
final class GetTeamNotFound extends GetTeamException
    implements NotFoundFailure {
  /// Creates a [GetTeamNotFound].
  const GetTeamNotFound();

  @override
  String toString() => 'GetTeamNotFound()';
}

/// Nobody is signed in, or the session has ended.
final class GetTeamNotSignedIn extends GetTeamException
    implements NotSignedInFailure {
  /// Creates a [GetTeamNotSignedIn].
  const GetTeamNotSignedIn();

  @override
  String toString() => 'GetTeamNotSignedIn()';
}

/// Too many requests: try again later.
final class GetTeamRateLimited extends GetTeamException
    implements RateLimitedFailure {
  /// Creates a [GetTeamRateLimited].
  const GetTeamRateLimited();

  @override
  String toString() => 'GetTeamRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetTeamServerError extends GetTeamException
    implements ServerErrorFailure {
  /// Creates a [GetTeamServerError].
  const GetTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetTeamServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetTeamUnexpected extends GetTeamException
    implements UnexpectedFailure {
  /// Creates a [GetTeamUnexpected].
  const GetTeamUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetTeamUnexpected($error)';
}

/// The ways renaming a team, or changing its preferences, can fail.
sealed class UpdateTeamException implements ClientFailure {
  const UpdateTeamException();

  /// Classifies an error thrown by the SDK call.
  static UpdateTeamException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const UpdateTeamNoConnection(),
    AppwriteException(type: 'user_blocked') => const UpdateTeamBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const UpdateTeamMfaRequired(),
    AppwriteException(type: 'team_not_found') ||
    AppwriteException(code: 404) => const UpdateTeamNotFound(),
    AppwriteException(code: 400, :final message) => UpdateTeamRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(type: 'user_unauthorized') ||
    AppwriteException(code: 403) => const UpdateTeamForbidden(),
    AppwriteException(code: 401) => const UpdateTeamNotSignedIn(),
    AppwriteException(code: 429) => const UpdateTeamRateLimited(),
    AppwriteException(serverErrorCode: final code?) => UpdateTeamServerError(
      code,
    ),
    _ => UpdateTeamUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    UpdateTeamNoConnection() => FailureKind.noConnection,
    UpdateTeamTimedOut() => FailureKind.timedOut,
    UpdateTeamBlocked() => FailureKind.blocked,
    UpdateTeamForbidden() => FailureKind.forbidden,
    UpdateTeamInvalidName() => FailureKind.rejected,
    UpdateTeamMalformed() => FailureKind.malformed,
    UpdateTeamMfaRequired() => FailureKind.mfaRequired,
    UpdateTeamNotFound() => FailureKind.notFound,
    UpdateTeamNotSignedIn() => FailureKind.notSignedIn,
    UpdateTeamRateLimited() => FailureKind.rateLimited,
    UpdateTeamRejected() => FailureKind.rejected,
    UpdateTeamServerError() => FailureKind.serverError,
    UpdateTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateTeamNoConnection extends UpdateTeamException
    implements NoConnectionFailure {
  /// Creates a [UpdateTeamNoConnection].
  const UpdateTeamNoConnection();

  @override
  String toString() => 'UpdateTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UpdateTeamTimedOut extends UpdateTeamException
    implements TimedOutFailure {
  /// Creates a [UpdateTeamTimedOut].
  const UpdateTeamTimedOut();

  @override
  String toString() => 'UpdateTeamTimedOut()';
}

/// The account is blocked.
final class UpdateTeamBlocked extends UpdateTeamException
    implements BlockedFailure {
  /// Creates a [UpdateTeamBlocked].
  const UpdateTeamBlocked();

  @override
  String toString() => 'UpdateTeamBlocked()';
}

/// Only an owner of the team can change it.
final class UpdateTeamForbidden extends UpdateTeamException
    implements ForbiddenFailure {
  /// Creates a [UpdateTeamForbidden].
  const UpdateTeamForbidden();

  @override
  String toString() => 'UpdateTeamForbidden()';
}

/// The name is empty, or longer than 128 characters. Nothing was sent.
final class UpdateTeamInvalidName extends UpdateTeamException {
  /// Creates a [UpdateTeamInvalidName].
  const UpdateTeamInvalidName();

  @override
  String toString() => 'UpdateTeamInvalidName()';
}

/// The server answered, but the team it described could not be read.
final class UpdateTeamMalformed extends UpdateTeamException
    implements MalformedFailure {
  /// Creates a [UpdateTeamMalformed].
  const UpdateTeamMalformed(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateTeamMalformed($failure)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class UpdateTeamMfaRequired extends UpdateTeamException {
  /// Creates a [UpdateTeamMfaRequired].
  const UpdateTeamMfaRequired();

  @override
  String toString() => 'UpdateTeamMfaRequired()';
}

/// There is no such team, or the account is not a member of it.
final class UpdateTeamNotFound extends UpdateTeamException
    implements NotFoundFailure {
  /// Creates a [UpdateTeamNotFound].
  const UpdateTeamNotFound();

  @override
  String toString() => 'UpdateTeamNotFound()';
}

/// Nobody is signed in, or the session has ended.
final class UpdateTeamNotSignedIn extends UpdateTeamException
    implements NotSignedInFailure {
  /// Creates a [UpdateTeamNotSignedIn].
  const UpdateTeamNotSignedIn();

  @override
  String toString() => 'UpdateTeamNotSignedIn()';
}

/// Too many requests: try again later.
final class UpdateTeamRateLimited extends UpdateTeamException
    implements RateLimitedFailure {
  /// Creates a [UpdateTeamRateLimited].
  const UpdateTeamRateLimited();

  @override
  String toString() => 'UpdateTeamRateLimited()';
}

/// The server refused the request as invalid.
final class UpdateTeamRejected extends UpdateTeamException {
  /// Creates a [UpdateTeamRejected].
  const UpdateTeamRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'UpdateTeamRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UpdateTeamServerError extends UpdateTeamException
    implements ServerErrorFailure {
  /// Creates a [UpdateTeamServerError].
  const UpdateTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateTeamServerError(statusCode: $statusCode)';
}

/// Anything else.
final class UpdateTeamUnexpected extends UpdateTeamException
    implements UnexpectedFailure {
  /// Creates a [UpdateTeamUnexpected].
  const UpdateTeamUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateTeamUnexpected($error)';
}

/// The ways deleting a team can fail.
sealed class DeleteTeamException implements ClientFailure {
  const DeleteTeamException();

  /// Classifies an error thrown by the SDK call.
  static DeleteTeamException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const DeleteTeamNoConnection(),
    AppwriteException(type: 'user_blocked') => const DeleteTeamBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const DeleteTeamMfaRequired(),
    AppwriteException(type: 'team_not_found') ||
    AppwriteException(code: 404) => const DeleteTeamNotFound(),
    AppwriteException(type: 'user_unauthorized') ||
    AppwriteException(code: 403) => const DeleteTeamForbidden(),
    AppwriteException(code: 401) => const DeleteTeamNotSignedIn(),
    AppwriteException(code: 429) => const DeleteTeamRateLimited(),
    AppwriteException(serverErrorCode: final code?) => DeleteTeamServerError(
      code,
    ),
    _ => DeleteTeamUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    DeleteTeamNoConnection() => FailureKind.noConnection,
    DeleteTeamTimedOut() => FailureKind.timedOut,
    DeleteTeamBlocked() => FailureKind.blocked,
    DeleteTeamForbidden() => FailureKind.forbidden,
    DeleteTeamMfaRequired() => FailureKind.mfaRequired,
    DeleteTeamNotFound() => FailureKind.notFound,
    DeleteTeamNotSignedIn() => FailureKind.notSignedIn,
    DeleteTeamRateLimited() => FailureKind.rateLimited,
    DeleteTeamServerError() => FailureKind.serverError,
    DeleteTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteTeamNoConnection extends DeleteTeamException
    implements NoConnectionFailure {
  /// Creates a [DeleteTeamNoConnection].
  const DeleteTeamNoConnection();

  @override
  String toString() => 'DeleteTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class DeleteTeamTimedOut extends DeleteTeamException
    implements TimedOutFailure {
  /// Creates a [DeleteTeamTimedOut].
  const DeleteTeamTimedOut();

  @override
  String toString() => 'DeleteTeamTimedOut()';
}

/// The account is blocked.
final class DeleteTeamBlocked extends DeleteTeamException
    implements BlockedFailure {
  /// Creates a [DeleteTeamBlocked].
  const DeleteTeamBlocked();

  @override
  String toString() => 'DeleteTeamBlocked()';
}

/// Only an owner of the team can delete it.
final class DeleteTeamForbidden extends DeleteTeamException
    implements ForbiddenFailure {
  /// Creates a [DeleteTeamForbidden].
  const DeleteTeamForbidden();

  @override
  String toString() => 'DeleteTeamForbidden()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class DeleteTeamMfaRequired extends DeleteTeamException {
  /// Creates a [DeleteTeamMfaRequired].
  const DeleteTeamMfaRequired();

  @override
  String toString() => 'DeleteTeamMfaRequired()';
}

/// There is no such team, or the account is not a member of it.
final class DeleteTeamNotFound extends DeleteTeamException
    implements NotFoundFailure {
  /// Creates a [DeleteTeamNotFound].
  const DeleteTeamNotFound();

  @override
  String toString() => 'DeleteTeamNotFound()';
}

/// Nobody is signed in, or the session has ended.
final class DeleteTeamNotSignedIn extends DeleteTeamException
    implements NotSignedInFailure {
  /// Creates a [DeleteTeamNotSignedIn].
  const DeleteTeamNotSignedIn();

  @override
  String toString() => 'DeleteTeamNotSignedIn()';
}

/// Too many requests: try again later.
final class DeleteTeamRateLimited extends DeleteTeamException
    implements RateLimitedFailure {
  /// Creates a [DeleteTeamRateLimited].
  const DeleteTeamRateLimited();

  @override
  String toString() => 'DeleteTeamRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class DeleteTeamServerError extends DeleteTeamException
    implements ServerErrorFailure {
  /// Creates a [DeleteTeamServerError].
  const DeleteTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteTeamServerError(statusCode: $statusCode)';
}

/// Anything else.
final class DeleteTeamUnexpected extends DeleteTeamException
    implements UnexpectedFailure {
  /// Creates a [DeleteTeamUnexpected].
  const DeleteTeamUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteTeamUnexpected($error)';
}

/// The ways reading the members of a team can fail.
sealed class GetTeamMembersException implements ClientFailure {
  const GetTeamMembersException();

  /// Classifies an error thrown by the SDK call.
  static GetTeamMembersException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const GetTeamMembersNoConnection(),
    AppwriteException(type: 'user_blocked') => const GetTeamMembersBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const GetTeamMembersMfaRequired(),
    AppwriteException(type: 'team_not_found') =>
      const GetTeamMembersTeamNotFound(),
    AppwriteException(
      type: 'membership_not_found' || 'team_membership_mismatch',
    ) =>
      const GetTeamMembersMemberNotFound(),
    AppwriteException(code: 400, :final message) => GetTeamMembersRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(code: 401) => const GetTeamMembersNotSignedIn(),
    AppwriteException(code: 429) => const GetTeamMembersRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      GetTeamMembersServerError(code),
    _ => GetTeamMembersUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    GetTeamMembersNoConnection() => FailureKind.noConnection,
    GetTeamMembersTimedOut() => FailureKind.timedOut,
    GetTeamMembersBlocked() => FailureKind.blocked,
    GetTeamMembersMalformed() => FailureKind.malformed,
    GetTeamMembersMemberNotFound() => FailureKind.notFound,
    GetTeamMembersMfaRequired() => FailureKind.mfaRequired,
    GetTeamMembersNotSignedIn() => FailureKind.notSignedIn,
    GetTeamMembersRateLimited() => FailureKind.rateLimited,
    GetTeamMembersRejected() => FailureKind.rejected,
    GetTeamMembersServerError() => FailureKind.serverError,
    GetTeamMembersTeamNotFound() => FailureKind.notFound,
    GetTeamMembersUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetTeamMembersNoConnection extends GetTeamMembersException
    implements NoConnectionFailure {
  /// Creates a [GetTeamMembersNoConnection].
  const GetTeamMembersNoConnection();

  @override
  String toString() => 'GetTeamMembersNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetTeamMembersTimedOut extends GetTeamMembersException
    implements TimedOutFailure {
  /// Creates a [GetTeamMembersTimedOut].
  const GetTeamMembersTimedOut();

  @override
  String toString() => 'GetTeamMembersTimedOut()';
}

/// The account is blocked.
final class GetTeamMembersBlocked extends GetTeamMembersException
    implements BlockedFailure {
  /// Creates a [GetTeamMembersBlocked].
  const GetTeamMembersBlocked();

  @override
  String toString() => 'GetTeamMembersBlocked()';
}

/// The server answered, but the membership it described could not be read.
final class GetTeamMembersMalformed extends GetTeamMembersException
    implements MalformedFailure {
  /// Creates a [GetTeamMembersMalformed].
  const GetTeamMembersMalformed(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetTeamMembersMalformed($failure)';
}

/// The team has no such membership.
final class GetTeamMembersMemberNotFound extends GetTeamMembersException
    implements NotFoundFailure {
  /// Creates a [GetTeamMembersMemberNotFound].
  const GetTeamMembersMemberNotFound();

  @override
  String toString() => 'GetTeamMembersMemberNotFound()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class GetTeamMembersMfaRequired extends GetTeamMembersException {
  /// Creates a [GetTeamMembersMfaRequired].
  const GetTeamMembersMfaRequired();

  @override
  String toString() => 'GetTeamMembersMfaRequired()';
}

/// Nobody is signed in, or the session has ended.
final class GetTeamMembersNotSignedIn extends GetTeamMembersException
    implements NotSignedInFailure {
  /// Creates a [GetTeamMembersNotSignedIn].
  const GetTeamMembersNotSignedIn();

  @override
  String toString() => 'GetTeamMembersNotSignedIn()';
}

/// Too many requests: try again later.
final class GetTeamMembersRateLimited extends GetTeamMembersException
    implements RateLimitedFailure {
  /// Creates a [GetTeamMembersRateLimited].
  const GetTeamMembersRateLimited();

  @override
  String toString() => 'GetTeamMembersRateLimited()';
}

/// The server refused the request as invalid, for example a
/// query or a role it does not take.
final class GetTeamMembersRejected extends GetTeamMembersException {
  /// Creates a [GetTeamMembersRejected].
  const GetTeamMembersRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetTeamMembersRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetTeamMembersServerError extends GetTeamMembersException
    implements ServerErrorFailure {
  /// Creates a [GetTeamMembersServerError].
  const GetTeamMembersServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetTeamMembersServerError(statusCode: $statusCode)';
}

/// There is no such team, or the account is not a member of it.
final class GetTeamMembersTeamNotFound extends GetTeamMembersException
    implements NotFoundFailure {
  /// Creates a [GetTeamMembersTeamNotFound].
  const GetTeamMembersTeamNotFound();

  @override
  String toString() => 'GetTeamMembersTeamNotFound()';
}

/// Anything else.
final class GetTeamMembersUnexpected extends GetTeamMembersException
    implements UnexpectedFailure {
  /// Creates a [GetTeamMembersUnexpected].
  const GetTeamMembersUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetTeamMembersUnexpected($error)';
}

/// The ways inviting somebody to a team can fail.
sealed class InviteToTeamException implements ClientFailure {
  const InviteToTeamException();

  /// Classifies an error thrown by the SDK call.
  static InviteToTeamException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const InviteToTeamNoConnection(),
    AppwriteException(type: 'user_blocked') => const InviteToTeamBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const InviteToTeamMfaRequired(),
    AppwriteException(type: 'team_not_found') =>
      const InviteToTeamTeamNotFound(),
    AppwriteException(
      type: 'membership_already_confirmed' || 'membership_already_exists',
    ) =>
      const InviteToTeamAlreadyMember(),
    AppwriteException(type: 'user_not_found') =>
      const InviteToTeamUserNotFound(),
    AppwriteException(type: 'general_smtp_disabled') =>
      const InviteToTeamEmailUnavailable(),
    AppwriteException(type: 'general_phone_disabled') =>
      const InviteToTeamSmsUnavailable(),
    AppwriteException(type: 'user_count_exceeded') =>
      const InviteToTeamUserLimitReached(),
    AppwriteException(code: 400, :final message?)
        when message.contains('`url`') =>
      const InviteToTeamUrlNotAllowed(),
    AppwriteException(code: 400, :final message) => InviteToTeamRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(type: 'user_unauthorized') ||
    AppwriteException(code: 403) => const InviteToTeamForbidden(),
    AppwriteException(code: 401) => const InviteToTeamNotSignedIn(),
    AppwriteException(code: 429) => const InviteToTeamRateLimited(),
    AppwriteException(serverErrorCode: final code?) => InviteToTeamServerError(
      code,
    ),
    _ => InviteToTeamUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    InviteToTeamNoConnection() => FailureKind.noConnection,
    InviteToTeamTimedOut() => FailureKind.timedOut,
    InviteToTeamAlreadyMember() => FailureKind.alreadyExists,
    InviteToTeamBlocked() => FailureKind.blocked,
    InviteToTeamEmailUnavailable() => FailureKind.unavailable,
    InviteToTeamForbidden() => FailureKind.forbidden,
    InviteToTeamMalformed() => FailureKind.malformed,
    InviteToTeamMfaRequired() => FailureKind.mfaRequired,
    InviteToTeamNoRoles() => FailureKind.rejected,
    InviteToTeamNotSignedIn() => FailureKind.notSignedIn,
    InviteToTeamRateLimited() => FailureKind.rateLimited,
    InviteToTeamRejected() => FailureKind.rejected,
    InviteToTeamServerError() => FailureKind.serverError,
    InviteToTeamSmsUnavailable() => FailureKind.unavailable,
    InviteToTeamTeamNotFound() => FailureKind.notFound,
    InviteToTeamUrlNotAllowed() => FailureKind.rejected,
    InviteToTeamUserLimitReached() => FailureKind.unavailable,
    InviteToTeamUserNotFound() => FailureKind.notFound,
    InviteToTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class InviteToTeamNoConnection extends InviteToTeamException
    implements NoConnectionFailure {
  /// Creates a [InviteToTeamNoConnection].
  const InviteToTeamNoConnection();

  @override
  String toString() => 'InviteToTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class InviteToTeamTimedOut extends InviteToTeamException
    implements TimedOutFailure {
  /// Creates a [InviteToTeamTimedOut].
  const InviteToTeamTimedOut();

  @override
  String toString() => 'InviteToTeamTimedOut()';
}

/// The account is a member of the team already, the one inviting
/// included.
final class InviteToTeamAlreadyMember extends InviteToTeamException
    implements AlreadyExistsFailure {
  /// Creates a [InviteToTeamAlreadyMember].
  const InviteToTeamAlreadyMember();

  @override
  String toString() => 'InviteToTeamAlreadyMember()';
}

/// The account is blocked.
final class InviteToTeamBlocked extends InviteToTeamException
    implements BlockedFailure {
  /// Creates a [InviteToTeamBlocked].
  const InviteToTeamBlocked();

  @override
  String toString() => 'InviteToTeamBlocked()';
}

/// The server cannot send emails: no SMTP is set up for the project.
final class InviteToTeamEmailUnavailable extends InviteToTeamException {
  /// Creates a [InviteToTeamEmailUnavailable].
  const InviteToTeamEmailUnavailable();

  @override
  String toString() => 'InviteToTeamEmailUnavailable()';
}

/// Only an owner of the team can invite to it.
final class InviteToTeamForbidden extends InviteToTeamException
    implements ForbiddenFailure {
  /// Creates a [InviteToTeamForbidden].
  const InviteToTeamForbidden();

  @override
  String toString() => 'InviteToTeamForbidden()';
}

/// The server answered, but the membership it described could not be read.
final class InviteToTeamMalformed extends InviteToTeamException
    implements MalformedFailure {
  /// Creates a [InviteToTeamMalformed].
  const InviteToTeamMalformed(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'InviteToTeamMalformed($failure)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class InviteToTeamMfaRequired extends InviteToTeamException {
  /// Creates a [InviteToTeamMfaRequired].
  const InviteToTeamMfaRequired();

  @override
  String toString() => 'InviteToTeamMfaRequired()';
}

/// No role was given. Nothing was sent.
final class InviteToTeamNoRoles extends InviteToTeamException {
  /// Creates a [InviteToTeamNoRoles].
  const InviteToTeamNoRoles();

  @override
  String toString() => 'InviteToTeamNoRoles()';
}

/// Nobody is signed in, or the session has ended.
final class InviteToTeamNotSignedIn extends InviteToTeamException
    implements NotSignedInFailure {
  /// Creates a [InviteToTeamNotSignedIn].
  const InviteToTeamNotSignedIn();

  @override
  String toString() => 'InviteToTeamNotSignedIn()';
}

/// Too many requests: try again later.
final class InviteToTeamRateLimited extends InviteToTeamException
    implements RateLimitedFailure {
  /// Creates a [InviteToTeamRateLimited].
  const InviteToTeamRateLimited();

  @override
  String toString() => 'InviteToTeamRateLimited()';
}

/// The server refused the request as invalid.
final class InviteToTeamRejected extends InviteToTeamException {
  /// Creates a [InviteToTeamRejected].
  const InviteToTeamRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'InviteToTeamRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class InviteToTeamServerError extends InviteToTeamException
    implements ServerErrorFailure {
  /// Creates a [InviteToTeamServerError].
  const InviteToTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'InviteToTeamServerError(statusCode: $statusCode)';
}

/// The server cannot send SMS: no SMS provider is set up for the
/// project.
final class InviteToTeamSmsUnavailable extends InviteToTeamException {
  /// Creates a [InviteToTeamSmsUnavailable].
  const InviteToTeamSmsUnavailable();

  @override
  String toString() => 'InviteToTeamSmsUnavailable()';
}

/// There is no such team, or the account is not a member of it.
final class InviteToTeamTeamNotFound extends InviteToTeamException
    implements NotFoundFailure {
  /// Creates a [InviteToTeamTeamNotFound].
  const InviteToTeamTeamNotFound();

  @override
  String toString() => 'InviteToTeamTeamNotFound()';
}

/// The address to come back to is not a platform of the project, or is
/// not an absolute address. Add the platform in the console.
final class InviteToTeamUrlNotAllowed extends InviteToTeamException {
  /// Creates a [InviteToTeamUrlNotAllowed].
  const InviteToTeamUrlNotAllowed();

  @override
  String toString() => 'InviteToTeamUrlNotAllowed()';
}

/// Inviting an email that has no account would create one, and the
/// project has as many accounts as it allows.
final class InviteToTeamUserLimitReached extends InviteToTeamException {
  /// Creates a [InviteToTeamUserLimitReached].
  const InviteToTeamUserLimitReached();

  @override
  String toString() => 'InviteToTeamUserLimitReached()';
}

/// There is no account with this id.
final class InviteToTeamUserNotFound extends InviteToTeamException
    implements NotFoundFailure {
  /// Creates a [InviteToTeamUserNotFound].
  const InviteToTeamUserNotFound();

  @override
  String toString() => 'InviteToTeamUserNotFound()';
}

/// Anything else.
final class InviteToTeamUnexpected extends InviteToTeamException
    implements UnexpectedFailure {
  /// Creates a [InviteToTeamUnexpected].
  const InviteToTeamUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'InviteToTeamUnexpected($error)';
}

/// The ways changing the roles of a member can fail.
sealed class UpdateTeamMemberRolesException implements ClientFailure {
  const UpdateTeamMemberRolesException();

  /// Classifies an error thrown by the SDK call.
  static UpdateTeamMemberRolesException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const UpdateTeamMemberRolesNoConnection(),
    AppwriteException(type: 'user_blocked') =>
      const UpdateTeamMemberRolesBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const UpdateTeamMemberRolesMfaRequired(),
    AppwriteException(type: 'team_not_found') =>
      const UpdateTeamMemberRolesTeamNotFound(),
    AppwriteException(
      type: 'membership_not_found' || 'team_membership_mismatch',
    ) =>
      const UpdateTeamMemberRolesMemberNotFound(),
    AppwriteException(type: 'membership_downgrade_prohibited') =>
      const UpdateTeamMemberRolesLastOwner(),
    AppwriteException(code: 400, :final message) =>
      UpdateTeamMemberRolesRejected(
        Option.fromNullable(message),
      ),
    AppwriteException(type: 'user_unauthorized') ||
    AppwriteException(code: 403) => const UpdateTeamMemberRolesForbidden(),
    AppwriteException(code: 401) => const UpdateTeamMemberRolesNotSignedIn(),
    AppwriteException(code: 429) => const UpdateTeamMemberRolesRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      UpdateTeamMemberRolesServerError(code),
    _ => UpdateTeamMemberRolesUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    UpdateTeamMemberRolesNoConnection() => FailureKind.noConnection,
    UpdateTeamMemberRolesTimedOut() => FailureKind.timedOut,
    UpdateTeamMemberRolesBlocked() => FailureKind.blocked,
    UpdateTeamMemberRolesForbidden() => FailureKind.forbidden,
    UpdateTeamMemberRolesLastOwner() => FailureKind.conflict,
    UpdateTeamMemberRolesMalformed() => FailureKind.malformed,
    UpdateTeamMemberRolesMemberNotFound() => FailureKind.notFound,
    UpdateTeamMemberRolesMfaRequired() => FailureKind.mfaRequired,
    UpdateTeamMemberRolesNoRoles() => FailureKind.rejected,
    UpdateTeamMemberRolesNotSignedIn() => FailureKind.notSignedIn,
    UpdateTeamMemberRolesRateLimited() => FailureKind.rateLimited,
    UpdateTeamMemberRolesRejected() => FailureKind.rejected,
    UpdateTeamMemberRolesServerError() => FailureKind.serverError,
    UpdateTeamMemberRolesTeamNotFound() => FailureKind.notFound,
    UpdateTeamMemberRolesUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateTeamMemberRolesNoConnection
    extends UpdateTeamMemberRolesException
    implements NoConnectionFailure {
  /// Creates a [UpdateTeamMemberRolesNoConnection].
  const UpdateTeamMemberRolesNoConnection();

  @override
  String toString() => 'UpdateTeamMemberRolesNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UpdateTeamMemberRolesTimedOut extends UpdateTeamMemberRolesException
    implements TimedOutFailure {
  /// Creates a [UpdateTeamMemberRolesTimedOut].
  const UpdateTeamMemberRolesTimedOut();

  @override
  String toString() => 'UpdateTeamMemberRolesTimedOut()';
}

/// The account is blocked.
final class UpdateTeamMemberRolesBlocked extends UpdateTeamMemberRolesException
    implements BlockedFailure {
  /// Creates a [UpdateTeamMemberRolesBlocked].
  const UpdateTeamMemberRolesBlocked();

  @override
  String toString() => 'UpdateTeamMemberRolesBlocked()';
}

/// Only an owner of the team can change the roles in it.
final class UpdateTeamMemberRolesForbidden
    extends UpdateTeamMemberRolesException
    implements ForbiddenFailure {
  /// Creates a [UpdateTeamMemberRolesForbidden].
  const UpdateTeamMemberRolesForbidden();

  @override
  String toString() => 'UpdateTeamMemberRolesForbidden()';
}

/// The member is the last confirmed owner of the team: without an owner
/// nobody could manage it. Make another member an owner first, or delete the
/// team.
final class UpdateTeamMemberRolesLastOwner
    extends UpdateTeamMemberRolesException {
  /// Creates a [UpdateTeamMemberRolesLastOwner].
  const UpdateTeamMemberRolesLastOwner();

  @override
  String toString() => 'UpdateTeamMemberRolesLastOwner()';
}

/// The server answered, but the membership it described could not be read.
final class UpdateTeamMemberRolesMalformed
    extends UpdateTeamMemberRolesException
    implements MalformedFailure {
  /// Creates a [UpdateTeamMemberRolesMalformed].
  const UpdateTeamMemberRolesMalformed(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateTeamMemberRolesMalformed($failure)';
}

/// The team has no such membership.
final class UpdateTeamMemberRolesMemberNotFound
    extends UpdateTeamMemberRolesException
    implements NotFoundFailure {
  /// Creates a [UpdateTeamMemberRolesMemberNotFound].
  const UpdateTeamMemberRolesMemberNotFound();

  @override
  String toString() => 'UpdateTeamMemberRolesMemberNotFound()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class UpdateTeamMemberRolesMfaRequired
    extends UpdateTeamMemberRolesException {
  /// Creates a [UpdateTeamMemberRolesMfaRequired].
  const UpdateTeamMemberRolesMfaRequired();

  @override
  String toString() => 'UpdateTeamMemberRolesMfaRequired()';
}

/// No role was given. Nothing was sent.
final class UpdateTeamMemberRolesNoRoles
    extends UpdateTeamMemberRolesException {
  /// Creates a [UpdateTeamMemberRolesNoRoles].
  const UpdateTeamMemberRolesNoRoles();

  @override
  String toString() => 'UpdateTeamMemberRolesNoRoles()';
}

/// Nobody is signed in, or the session has ended.
final class UpdateTeamMemberRolesNotSignedIn
    extends UpdateTeamMemberRolesException
    implements NotSignedInFailure {
  /// Creates a [UpdateTeamMemberRolesNotSignedIn].
  const UpdateTeamMemberRolesNotSignedIn();

  @override
  String toString() => 'UpdateTeamMemberRolesNotSignedIn()';
}

/// Too many requests: try again later.
final class UpdateTeamMemberRolesRateLimited
    extends UpdateTeamMemberRolesException
    implements RateLimitedFailure {
  /// Creates a [UpdateTeamMemberRolesRateLimited].
  const UpdateTeamMemberRolesRateLimited();

  @override
  String toString() => 'UpdateTeamMemberRolesRateLimited()';
}

/// The server refused the request as invalid, for example a
/// query or a role it does not take.
final class UpdateTeamMemberRolesRejected
    extends UpdateTeamMemberRolesException {
  /// Creates a [UpdateTeamMemberRolesRejected].
  const UpdateTeamMemberRolesRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'UpdateTeamMemberRolesRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UpdateTeamMemberRolesServerError
    extends UpdateTeamMemberRolesException
    implements ServerErrorFailure {
  /// Creates a [UpdateTeamMemberRolesServerError].
  const UpdateTeamMemberRolesServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'UpdateTeamMemberRolesServerError(statusCode: $statusCode)';
}

/// There is no such team, or the account is not a member of it.
final class UpdateTeamMemberRolesTeamNotFound
    extends UpdateTeamMemberRolesException
    implements NotFoundFailure {
  /// Creates a [UpdateTeamMemberRolesTeamNotFound].
  const UpdateTeamMemberRolesTeamNotFound();

  @override
  String toString() => 'UpdateTeamMemberRolesTeamNotFound()';
}

/// Anything else.
final class UpdateTeamMemberRolesUnexpected
    extends UpdateTeamMemberRolesException
    implements UnexpectedFailure {
  /// Creates a [UpdateTeamMemberRolesUnexpected].
  const UpdateTeamMemberRolesUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateTeamMemberRolesUnexpected($error)';
}

/// The ways removing a member from a team, or cancelling an invitation,
/// can fail.
sealed class RemoveTeamMemberException implements ClientFailure {
  const RemoveTeamMemberException();

  /// Classifies an error thrown by the SDK call.
  static RemoveTeamMemberException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const RemoveTeamMemberNoConnection(),
    AppwriteException(type: 'user_blocked') => const RemoveTeamMemberBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const RemoveTeamMemberMfaRequired(),
    AppwriteException(type: 'team_not_found') =>
      const RemoveTeamMemberTeamNotFound(),
    AppwriteException(
      type: 'membership_not_found' || 'team_membership_mismatch',
    ) =>
      const RemoveTeamMemberMemberNotFound(),
    AppwriteException(type: 'membership_deletion_prohibited') =>
      const RemoveTeamMemberLastOwner(),
    AppwriteException(type: 'user_unauthorized') ||
    AppwriteException(code: 403) => const RemoveTeamMemberForbidden(),
    AppwriteException(code: 401) => const RemoveTeamMemberNotSignedIn(),
    AppwriteException(code: 429) => const RemoveTeamMemberRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      RemoveTeamMemberServerError(code),
    _ => RemoveTeamMemberUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    RemoveTeamMemberNoConnection() => FailureKind.noConnection,
    RemoveTeamMemberTimedOut() => FailureKind.timedOut,
    RemoveTeamMemberBlocked() => FailureKind.blocked,
    RemoveTeamMemberForbidden() => FailureKind.forbidden,
    RemoveTeamMemberLastOwner() => FailureKind.conflict,
    RemoveTeamMemberMemberNotFound() => FailureKind.notFound,
    RemoveTeamMemberMfaRequired() => FailureKind.mfaRequired,
    RemoveTeamMemberNotSignedIn() => FailureKind.notSignedIn,
    RemoveTeamMemberRateLimited() => FailureKind.rateLimited,
    RemoveTeamMemberServerError() => FailureKind.serverError,
    RemoveTeamMemberTeamNotFound() => FailureKind.notFound,
    RemoveTeamMemberUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class RemoveTeamMemberNoConnection extends RemoveTeamMemberException
    implements NoConnectionFailure {
  /// Creates a [RemoveTeamMemberNoConnection].
  const RemoveTeamMemberNoConnection();

  @override
  String toString() => 'RemoveTeamMemberNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RemoveTeamMemberTimedOut extends RemoveTeamMemberException
    implements TimedOutFailure {
  /// Creates a [RemoveTeamMemberTimedOut].
  const RemoveTeamMemberTimedOut();

  @override
  String toString() => 'RemoveTeamMemberTimedOut()';
}

/// The account is blocked.
final class RemoveTeamMemberBlocked extends RemoveTeamMemberException
    implements BlockedFailure {
  /// Creates a [RemoveTeamMemberBlocked].
  const RemoveTeamMemberBlocked();

  @override
  String toString() => 'RemoveTeamMemberBlocked()';
}

/// Only an owner of the team can remove others from it.
final class RemoveTeamMemberForbidden extends RemoveTeamMemberException
    implements ForbiddenFailure {
  /// Creates a [RemoveTeamMemberForbidden].
  const RemoveTeamMemberForbidden();

  @override
  String toString() => 'RemoveTeamMemberForbidden()';
}

/// The member is the last confirmed owner of the team: without an owner
/// nobody could manage it. Make another member an owner first, or delete the
/// team.
final class RemoveTeamMemberLastOwner extends RemoveTeamMemberException {
  /// Creates a [RemoveTeamMemberLastOwner].
  const RemoveTeamMemberLastOwner();

  @override
  String toString() => 'RemoveTeamMemberLastOwner()';
}

/// The team has no such membership.
final class RemoveTeamMemberMemberNotFound extends RemoveTeamMemberException
    implements NotFoundFailure {
  /// Creates a [RemoveTeamMemberMemberNotFound].
  const RemoveTeamMemberMemberNotFound();

  @override
  String toString() => 'RemoveTeamMemberMemberNotFound()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class RemoveTeamMemberMfaRequired extends RemoveTeamMemberException {
  /// Creates a [RemoveTeamMemberMfaRequired].
  const RemoveTeamMemberMfaRequired();

  @override
  String toString() => 'RemoveTeamMemberMfaRequired()';
}

/// Nobody is signed in, or the session has ended.
final class RemoveTeamMemberNotSignedIn extends RemoveTeamMemberException
    implements NotSignedInFailure {
  /// Creates a [RemoveTeamMemberNotSignedIn].
  const RemoveTeamMemberNotSignedIn();

  @override
  String toString() => 'RemoveTeamMemberNotSignedIn()';
}

/// Too many requests: try again later.
final class RemoveTeamMemberRateLimited extends RemoveTeamMemberException
    implements RateLimitedFailure {
  /// Creates a [RemoveTeamMemberRateLimited].
  const RemoveTeamMemberRateLimited();

  @override
  String toString() => 'RemoveTeamMemberRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class RemoveTeamMemberServerError extends RemoveTeamMemberException
    implements ServerErrorFailure {
  /// Creates a [RemoveTeamMemberServerError].
  const RemoveTeamMemberServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'RemoveTeamMemberServerError(statusCode: $statusCode)';
}

/// There is no such team, or the account is not a member of it.
final class RemoveTeamMemberTeamNotFound extends RemoveTeamMemberException
    implements NotFoundFailure {
  /// Creates a [RemoveTeamMemberTeamNotFound].
  const RemoveTeamMemberTeamNotFound();

  @override
  String toString() => 'RemoveTeamMemberTeamNotFound()';
}

/// Anything else.
final class RemoveTeamMemberUnexpected extends RemoveTeamMemberException
    implements UnexpectedFailure {
  /// Creates a [RemoveTeamMemberUnexpected].
  const RemoveTeamMemberUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'RemoveTeamMemberUnexpected($error)';
}

/// The ways leaving a team can fail.
sealed class LeaveTeamException implements ClientFailure {
  const LeaveTeamException();

  /// Classifies an error thrown by the SDK call.
  static LeaveTeamException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const LeaveTeamNoConnection(),
    AppwriteException(type: 'user_blocked') => const LeaveTeamBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const LeaveTeamMfaRequired(),
    AppwriteException(
      type: 'team_not_found' || 'membership_not_found',
    ) =>
      const LeaveTeamNotMember(),
    AppwriteException(type: 'membership_deletion_prohibited') =>
      const LeaveTeamLastOwner(),
    AppwriteException(code: 401) => const LeaveTeamNotSignedIn(),
    AppwriteException(code: 429) => const LeaveTeamRateLimited(),
    AppwriteException(serverErrorCode: final code?) => LeaveTeamServerError(
      code,
    ),
    _ => LeaveTeamUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    LeaveTeamNoConnection() => FailureKind.noConnection,
    LeaveTeamTimedOut() => FailureKind.timedOut,
    LeaveTeamBlocked() => FailureKind.blocked,
    LeaveTeamLastOwner() => FailureKind.conflict,
    LeaveTeamMfaRequired() => FailureKind.mfaRequired,
    LeaveTeamNotMember() => FailureKind.notFound,
    LeaveTeamNotSignedIn() => FailureKind.notSignedIn,
    LeaveTeamRateLimited() => FailureKind.rateLimited,
    LeaveTeamServerError() => FailureKind.serverError,
    LeaveTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class LeaveTeamNoConnection extends LeaveTeamException
    implements NoConnectionFailure {
  /// Creates a [LeaveTeamNoConnection].
  const LeaveTeamNoConnection();

  @override
  String toString() => 'LeaveTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class LeaveTeamTimedOut extends LeaveTeamException
    implements TimedOutFailure {
  /// Creates a [LeaveTeamTimedOut].
  const LeaveTeamTimedOut();

  @override
  String toString() => 'LeaveTeamTimedOut()';
}

/// The account is blocked.
final class LeaveTeamBlocked extends LeaveTeamException
    implements BlockedFailure {
  /// Creates a [LeaveTeamBlocked].
  const LeaveTeamBlocked();

  @override
  String toString() => 'LeaveTeamBlocked()';
}

/// The account is the last confirmed owner of the team: without an owner
/// nobody could manage it. Make another member an owner first, or delete the
/// team.
final class LeaveTeamLastOwner extends LeaveTeamException {
  /// Creates a [LeaveTeamLastOwner].
  const LeaveTeamLastOwner();

  @override
  String toString() => 'LeaveTeamLastOwner()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class LeaveTeamMfaRequired extends LeaveTeamException {
  /// Creates a [LeaveTeamMfaRequired].
  const LeaveTeamMfaRequired();

  @override
  String toString() => 'LeaveTeamMfaRequired()';
}

/// The account is not a member of the team, or there is no such team.
final class LeaveTeamNotMember extends LeaveTeamException
    implements NotFoundFailure {
  /// Creates a [LeaveTeamNotMember].
  const LeaveTeamNotMember();

  @override
  String toString() => 'LeaveTeamNotMember()';
}

/// Nobody is signed in, or the session has ended.
final class LeaveTeamNotSignedIn extends LeaveTeamException
    implements NotSignedInFailure {
  /// Creates a [LeaveTeamNotSignedIn].
  const LeaveTeamNotSignedIn();

  @override
  String toString() => 'LeaveTeamNotSignedIn()';
}

/// Too many requests: try again later.
final class LeaveTeamRateLimited extends LeaveTeamException
    implements RateLimitedFailure {
  /// Creates a [LeaveTeamRateLimited].
  const LeaveTeamRateLimited();

  @override
  String toString() => 'LeaveTeamRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class LeaveTeamServerError extends LeaveTeamException
    implements ServerErrorFailure {
  /// Creates a [LeaveTeamServerError].
  const LeaveTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'LeaveTeamServerError(statusCode: $statusCode)';
}

/// Anything else.
final class LeaveTeamUnexpected extends LeaveTeamException
    implements UnexpectedFailure {
  /// Creates a [LeaveTeamUnexpected].
  const LeaveTeamUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'LeaveTeamUnexpected($error)';
}

/// The ways listing the teams of the account can fail.
sealed class GetMembershipsException implements ClientFailure {
  const GetMembershipsException();

  /// Classifies an error thrown by the SDK call.
  static GetMembershipsException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const GetMembershipsNoConnection(),
    AppwriteException(type: 'user_blocked') => const GetMembershipsBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const GetMembershipsMfaRequired(),
    AppwriteException(code: 400, :final message) => GetMembershipsRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(code: 401) => const GetMembershipsNotSignedIn(),
    AppwriteException(code: 429) => const GetMembershipsRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      GetMembershipsServerError(code),
    _ => GetMembershipsUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    GetMembershipsNoConnection() => FailureKind.noConnection,
    GetMembershipsTimedOut() => FailureKind.timedOut,
    GetMembershipsBlocked() => FailureKind.blocked,
    GetMembershipsMfaRequired() => FailureKind.mfaRequired,
    GetMembershipsNotSignedIn() => FailureKind.notSignedIn,
    GetMembershipsRateLimited() => FailureKind.rateLimited,
    GetMembershipsRejected() => FailureKind.rejected,
    GetMembershipsServerError() => FailureKind.serverError,
    GetMembershipsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetMembershipsNoConnection extends GetMembershipsException
    implements NoConnectionFailure {
  /// Creates a [GetMembershipsNoConnection].
  const GetMembershipsNoConnection();

  @override
  String toString() => 'GetMembershipsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetMembershipsTimedOut extends GetMembershipsException
    implements TimedOutFailure {
  /// Creates a [GetMembershipsTimedOut].
  const GetMembershipsTimedOut();

  @override
  String toString() => 'GetMembershipsTimedOut()';
}

/// The account is blocked.
final class GetMembershipsBlocked extends GetMembershipsException
    implements BlockedFailure {
  /// Creates a [GetMembershipsBlocked].
  const GetMembershipsBlocked();

  @override
  String toString() => 'GetMembershipsBlocked()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class GetMembershipsMfaRequired extends GetMembershipsException {
  /// Creates a [GetMembershipsMfaRequired].
  const GetMembershipsMfaRequired();

  @override
  String toString() => 'GetMembershipsMfaRequired()';
}

/// Nobody is signed in, or the session has ended.
final class GetMembershipsNotSignedIn extends GetMembershipsException
    implements NotSignedInFailure {
  /// Creates a [GetMembershipsNotSignedIn].
  const GetMembershipsNotSignedIn();

  @override
  String toString() => 'GetMembershipsNotSignedIn()';
}

/// Too many requests: try again later.
final class GetMembershipsRateLimited extends GetMembershipsException
    implements RateLimitedFailure {
  /// Creates a [GetMembershipsRateLimited].
  const GetMembershipsRateLimited();

  @override
  String toString() => 'GetMembershipsRateLimited()';
}

/// The server refused the request as invalid, for example a
/// query or a role it does not take.
final class GetMembershipsRejected extends GetMembershipsException {
  /// Creates a [GetMembershipsRejected].
  const GetMembershipsRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetMembershipsRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetMembershipsServerError extends GetMembershipsException
    implements ServerErrorFailure {
  /// Creates a [GetMembershipsServerError].
  const GetMembershipsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetMembershipsServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetMembershipsUnexpected extends GetMembershipsException
    implements UnexpectedFailure {
  /// Creates a [GetMembershipsUnexpected].
  const GetMembershipsUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetMembershipsUnexpected($error)';
}

/// The ways accepting an invitation to a team can fail.
sealed class AcceptTeamInvitationException implements ClientFailure {
  const AcceptTeamInvitationException();

  /// Classifies an error thrown by the SDK call.
  static AcceptTeamInvitationException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const AcceptTeamInvitationNoConnection(),
    AppwriteException(type: 'user_blocked') =>
      const AcceptTeamInvitationBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const AcceptTeamInvitationMfaRequired({}),
    AppwriteException(type: 'team_invalid_secret') =>
      const AcceptTeamInvitationInvalidSecret(),
    AppwriteException(type: 'team_invite_mismatch') =>
      const AcceptTeamInvitationOtherAccount(),
    AppwriteException(type: 'membership_already_confirmed') =>
      const AcceptTeamInvitationAlreadyAccepted(),
    AppwriteException(
      type: 'team_invite_not_found' ||
          'membership_not_found' ||
          'team_not_found',
    ) =>
      const AcceptTeamInvitationNotFound(),
    AppwriteException(code: 401) => const AcceptTeamInvitationNotSignedIn(),
    AppwriteException(code: 429) => const AcceptTeamInvitationRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      AcceptTeamInvitationServerError(code),
    _ => AcceptTeamInvitationUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    AcceptTeamInvitationNoConnection() => FailureKind.noConnection,
    AcceptTeamInvitationTimedOut() => FailureKind.timedOut,
    AcceptTeamInvitationAlreadyAccepted() => FailureKind.conflict,
    AcceptTeamInvitationBlocked() => FailureKind.blocked,
    AcceptTeamInvitationInvalidSecret() => FailureKind.rejected,
    AcceptTeamInvitationMalformedUser() => FailureKind.malformed,
    AcceptTeamInvitationMfaRequired() => FailureKind.mfaRequired,
    AcceptTeamInvitationNotFound() => FailureKind.notFound,
    AcceptTeamInvitationNotSignedIn() => FailureKind.notSignedIn,
    AcceptTeamInvitationOtherAccount() => FailureKind.conflict,
    AcceptTeamInvitationRateLimited() => FailureKind.rateLimited,
    AcceptTeamInvitationServerError() => FailureKind.serverError,
    AcceptTeamInvitationUnexpected() => FailureKind.unexpected,
  };

  // These answer the read of the account, which follows the write.
  @override
  bool get mayHaveBeenApplied => switch (this) {
    AcceptTeamInvitationMfaRequired() ||
    AcceptTeamInvitationNotSignedIn() => true,
    _ => kind.canFollowAppliedWrite,
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class AcceptTeamInvitationNoConnection
    extends AcceptTeamInvitationException
    implements NoConnectionFailure {
  /// Creates a [AcceptTeamInvitationNoConnection].
  const AcceptTeamInvitationNoConnection();

  @override
  String toString() => 'AcceptTeamInvitationNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class AcceptTeamInvitationTimedOut extends AcceptTeamInvitationException
    implements TimedOutFailure {
  /// Creates a [AcceptTeamInvitationTimedOut].
  const AcceptTeamInvitationTimedOut();

  @override
  String toString() => 'AcceptTeamInvitationTimedOut()';
}

/// The invitation was accepted already.
final class AcceptTeamInvitationAlreadyAccepted
    extends AcceptTeamInvitationException {
  /// Creates a [AcceptTeamInvitationAlreadyAccepted].
  const AcceptTeamInvitationAlreadyAccepted();

  @override
  String toString() => 'AcceptTeamInvitationAlreadyAccepted()';
}

/// The account is blocked.
final class AcceptTeamInvitationBlocked extends AcceptTeamInvitationException
    implements BlockedFailure {
  /// Creates a [AcceptTeamInvitationBlocked].
  const AcceptTeamInvitationBlocked();

  @override
  String toString() => 'AcceptTeamInvitationBlocked()';
}

/// The secret of the invitation is wrong, or it is not the invitation of
/// this account.
final class AcceptTeamInvitationInvalidSecret
    extends AcceptTeamInvitationException {
  /// Creates a [AcceptTeamInvitationInvalidSecret].
  const AcceptTeamInvitationInvalidSecret();

  @override
  String toString() => 'AcceptTeamInvitationInvalidSecret()';
}

/// The server answered, but the account it described could not be read.
final class AcceptTeamInvitationMalformedUser
    extends AcceptTeamInvitationException
    implements MalformedFailure {
  /// Creates a [AcceptTeamInvitationMalformedUser].
  const AcceptTeamInvitationMalformedUser(this.failure);

  /// What failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'AcceptTeamInvitationMalformedUser($failure)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class AcceptTeamInvitationMfaRequired
    extends AcceptTeamInvitationException {
  /// Creates a [AcceptTeamInvitationMfaRequired].
  const AcceptTeamInvitationMfaRequired(this.factors);

  /// The second factors the account can use.
  final Set<MfaFactor> factors;

  @override
  String toString() => 'AcceptTeamInvitationMfaRequired($factors)';
}

/// The invitation is not there any more: it was cancelled, or the team
/// was deleted.
final class AcceptTeamInvitationNotFound extends AcceptTeamInvitationException
    implements NotFoundFailure {
  /// Creates a [AcceptTeamInvitationNotFound].
  const AcceptTeamInvitationNotFound();

  @override
  String toString() => 'AcceptTeamInvitationNotFound()';
}

/// Nobody is signed in, or the session has ended.
final class AcceptTeamInvitationNotSignedIn
    extends AcceptTeamInvitationException
    implements NotSignedInFailure {
  /// Creates a [AcceptTeamInvitationNotSignedIn].
  const AcceptTeamInvitationNotSignedIn();

  @override
  String toString() => 'AcceptTeamInvitationNotSignedIn()';
}

/// Another account is signed in on this device. Nothing was sent: sign
/// out first, or let the invitee open the link where they are signed in.
final class AcceptTeamInvitationOtherAccount
    extends AcceptTeamInvitationException {
  /// Creates a [AcceptTeamInvitationOtherAccount].
  const AcceptTeamInvitationOtherAccount();

  @override
  String toString() => 'AcceptTeamInvitationOtherAccount()';
}

/// Too many requests: try again later.
final class AcceptTeamInvitationRateLimited
    extends AcceptTeamInvitationException
    implements RateLimitedFailure {
  /// Creates a [AcceptTeamInvitationRateLimited].
  const AcceptTeamInvitationRateLimited();

  @override
  String toString() => 'AcceptTeamInvitationRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class AcceptTeamInvitationServerError
    extends AcceptTeamInvitationException
    implements ServerErrorFailure {
  /// Creates a [AcceptTeamInvitationServerError].
  const AcceptTeamInvitationServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'AcceptTeamInvitationServerError(statusCode: $statusCode)';
}

/// Anything else.
final class AcceptTeamInvitationUnexpected extends AcceptTeamInvitationException
    implements UnexpectedFailure {
  /// Creates a [AcceptTeamInvitationUnexpected].
  const AcceptTeamInvitationUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'AcceptTeamInvitationUnexpected($error)';
}
