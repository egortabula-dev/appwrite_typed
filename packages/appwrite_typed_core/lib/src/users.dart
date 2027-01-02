import 'package:appwrite_typed_core/src/failures.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// Why the password policy of the project refuses a password.
enum PasswordRejection {
  /// It is one of the last passwords of the user: the project keeps a
  /// history of them.
  recentlyUsed,

  /// It holds the name, the email or the phone number of the user.
  personalData,
}

/// The ways reading a user can fail.
///
/// `appwrite_typed_server` classifies the errors of its SDK into these.
sealed class GetProjectUserException implements ClientFailure {
  const GetProjectUserException();

  @override
  FailureKind get kind => switch (this) {
    GetProjectUserNoConnection() => FailureKind.noConnection,
    GetProjectUserTimedOut() => FailureKind.timedOut,
    GetProjectUserNotFound() => FailureKind.notFound,
    GetProjectUserForbidden() => FailureKind.forbidden,
    GetProjectUserRateLimited() => FailureKind.rateLimited,
    GetProjectUserServerError() => FailureKind.serverError,
    GetProjectUserMalformed() => FailureKind.malformed,
    GetProjectUserUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetProjectUserNoConnection extends GetProjectUserException
    implements NoConnectionFailure {
  /// Creates a [GetProjectUserNoConnection].
  const GetProjectUserNoConnection();

  @override
  String toString() => 'GetProjectUserNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetProjectUserTimedOut extends GetProjectUserException
    implements TimedOutFailure {
  /// Creates a [GetProjectUserTimedOut].
  const GetProjectUserTimedOut();

  @override
  String toString() => 'GetProjectUserTimedOut()';
}

/// There is no user with this id.
final class GetProjectUserNotFound extends GetProjectUserException
    implements NotFoundFailure {
  /// Creates a [GetProjectUserNotFound].
  const GetProjectUserNotFound();

  @override
  String toString() => 'GetProjectUserNotFound()';
}

/// The key of the call may not do this: it lacks the `users.read` or
/// `users.write` scope.
final class GetProjectUserForbidden extends GetProjectUserException
    implements ForbiddenFailure {
  /// Creates a [GetProjectUserForbidden].
  const GetProjectUserForbidden();

  @override
  String toString() => 'GetProjectUserForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class GetProjectUserRateLimited extends GetProjectUserException
    implements RateLimitedFailure {
  /// Creates a [GetProjectUserRateLimited].
  const GetProjectUserRateLimited();

  @override
  String toString() => 'GetProjectUserRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above,
/// other than 501. The fault is not in the request.
final class GetProjectUserServerError extends GetProjectUserException
    implements ServerErrorFailure {
  /// Creates a [GetProjectUserServerError].
  const GetProjectUserServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetProjectUserServerError(statusCode: $statusCode)';
}

/// The answer arrived but did not decode: the user the server holds does
/// not fit the spec.
final class GetProjectUserMalformed extends GetProjectUserException
    implements MalformedFailure {
  /// Creates a [GetProjectUserMalformed].
  const GetProjectUserMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetProjectUserMalformed(itemId: ${failure.itemId})';
}

/// Nothing the operation knows about: the catch-all of its failures.
final class GetProjectUserUnexpected extends GetProjectUserException
    implements UnexpectedFailure {
  /// Creates a [GetProjectUserUnexpected].
  const GetProjectUserUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetProjectUserUnexpected($error)';
}

/// The ways reading a page of users can fail. A user that does not
/// decode does not fail the page: it is among its failures.
///
/// `appwrite_typed_server` classifies the errors of its SDK into these.
sealed class ListProjectUsersException implements ClientFailure {
  const ListProjectUsersException();

  @override
  FailureKind get kind => switch (this) {
    ListProjectUsersNoConnection() => FailureKind.noConnection,
    ListProjectUsersTimedOut() => FailureKind.timedOut,
    ListProjectUsersRejected() => FailureKind.rejected,
    ListProjectUsersForbidden() => FailureKind.forbidden,
    ListProjectUsersRateLimited() => FailureKind.rateLimited,
    ListProjectUsersServerError() => FailureKind.serverError,
    ListProjectUsersUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListProjectUsersNoConnection extends ListProjectUsersException
    implements NoConnectionFailure {
  /// Creates a [ListProjectUsersNoConnection].
  const ListProjectUsersNoConnection();

  @override
  String toString() => 'ListProjectUsersNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ListProjectUsersTimedOut extends ListProjectUsersException
    implements TimedOutFailure {
  /// Creates a [ListProjectUsersTimedOut].
  const ListProjectUsersTimedOut();

  @override
  String toString() => 'ListProjectUsersTimedOut()';
}

/// The server refused a value: an email or a phone number that is not
/// valid, a password that is too short, a label with characters other than
/// letters and digits. [message] is what the server said, for a log.
final class ListProjectUsersRejected extends ListProjectUsersException {
  /// Creates a [ListProjectUsersRejected].
  const ListProjectUsersRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'ListProjectUsersRejected()';
}

/// The key of the call may not do this: it lacks the `users.read` or
/// `users.write` scope.
final class ListProjectUsersForbidden extends ListProjectUsersException
    implements ForbiddenFailure {
  /// Creates a [ListProjectUsersForbidden].
  const ListProjectUsersForbidden();

  @override
  String toString() => 'ListProjectUsersForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class ListProjectUsersRateLimited extends ListProjectUsersException
    implements RateLimitedFailure {
  /// Creates a [ListProjectUsersRateLimited].
  const ListProjectUsersRateLimited();

  @override
  String toString() => 'ListProjectUsersRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above,
/// other than 501. The fault is not in the request.
final class ListProjectUsersServerError extends ListProjectUsersException
    implements ServerErrorFailure {
  /// Creates a [ListProjectUsersServerError].
  const ListProjectUsersServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ListProjectUsersServerError(statusCode: $statusCode)';
}

/// Nothing the operation knows about: the catch-all of its failures.
final class ListProjectUsersUnexpected extends ListProjectUsersException
    implements UnexpectedFailure {
  /// Creates a [ListProjectUsersUnexpected].
  const ListProjectUsersUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListProjectUsersUnexpected($error)';
}

/// The ways creating a user can fail.
///
/// `appwrite_typed_server` classifies the errors of its SDK into these.
sealed class CreateProjectUserException implements ClientFailure {
  const CreateProjectUserException();

  @override
  FailureKind get kind => switch (this) {
    CreateProjectUserNoConnection() => FailureKind.noConnection,
    CreateProjectUserTimedOut() => FailureKind.timedOut,
    CreateProjectUserAlreadyExists() => FailureKind.alreadyExists,
    CreateProjectUserPasswordRejected() => FailureKind.rejected,
    CreateProjectUserRejected() => FailureKind.rejected,
    CreateProjectUserForbidden() => FailureKind.forbidden,
    CreateProjectUserRateLimited() => FailureKind.rateLimited,
    CreateProjectUserServerError() => FailureKind.serverError,
    CreateProjectUserMalformed() => FailureKind.malformed,
    CreateProjectUserUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateProjectUserNoConnection extends CreateProjectUserException
    implements NoConnectionFailure {
  /// Creates a [CreateProjectUserNoConnection].
  const CreateProjectUserNoConnection();

  @override
  String toString() => 'CreateProjectUserNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class CreateProjectUserTimedOut extends CreateProjectUserException
    implements TimedOutFailure {
  /// Creates a [CreateProjectUserTimedOut].
  const CreateProjectUserTimedOut();

  @override
  String toString() => 'CreateProjectUserTimedOut()';
}

/// The id, the email or the phone number is already taken by another
/// user.
final class CreateProjectUserAlreadyExists extends CreateProjectUserException
    implements AlreadyExistsFailure {
  /// Creates a [CreateProjectUserAlreadyExists].
  const CreateProjectUserAlreadyExists();

  @override
  String toString() => 'CreateProjectUserAlreadyExists()';
}

/// The password policy of the project refuses the password: it is one of
/// the last passwords of the user, or it holds the name, the email or the
/// phone number of the user.
final class CreateProjectUserPasswordRejected
    extends CreateProjectUserException {
  /// Creates a [CreateProjectUserPasswordRejected].
  const CreateProjectUserPasswordRejected(this.reason);

  /// Why the policy refuses it.
  final PasswordRejection reason;

  @override
  String toString() =>
      'CreateProjectUserPasswordRejected(reason: ${reason.name})';
}

/// The server refused a value: an email or a phone number that is not
/// valid, a password that is too short, a label with characters other than
/// letters and digits. [message] is what the server said, for a log.
final class CreateProjectUserRejected extends CreateProjectUserException {
  /// Creates a [CreateProjectUserRejected].
  const CreateProjectUserRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'CreateProjectUserRejected()';
}

/// The key of the call may not do this: it lacks the `users.read` or
/// `users.write` scope.
final class CreateProjectUserForbidden extends CreateProjectUserException
    implements ForbiddenFailure {
  /// Creates a [CreateProjectUserForbidden].
  const CreateProjectUserForbidden();

  @override
  String toString() => 'CreateProjectUserForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class CreateProjectUserRateLimited extends CreateProjectUserException
    implements RateLimitedFailure {
  /// Creates a [CreateProjectUserRateLimited].
  const CreateProjectUserRateLimited();

  @override
  String toString() => 'CreateProjectUserRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above,
/// other than 501. The fault is not in the request.
final class CreateProjectUserServerError extends CreateProjectUserException
    implements ServerErrorFailure {
  /// Creates a [CreateProjectUserServerError].
  const CreateProjectUserServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'CreateProjectUserServerError(statusCode: $statusCode)';
}

/// The answer arrived but did not decode: the user the server holds does
/// not fit the spec.
final class CreateProjectUserMalformed extends CreateProjectUserException
    implements MalformedFailure {
  /// Creates a [CreateProjectUserMalformed].
  const CreateProjectUserMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'CreateProjectUserMalformed(itemId: ${failure.itemId})';
}

/// Nothing the operation knows about: the catch-all of its failures.
final class CreateProjectUserUnexpected extends CreateProjectUserException
    implements UnexpectedFailure {
  /// Creates a [CreateProjectUserUnexpected].
  const CreateProjectUserUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateProjectUserUnexpected($error)';
}

/// The ways changing a user can fail.
///
/// `appwrite_typed_server` classifies the errors of its SDK into these.
sealed class UpdateProjectUserException implements ClientFailure {
  const UpdateProjectUserException();

  @override
  FailureKind get kind => switch (this) {
    UpdateProjectUserNoConnection() => FailureKind.noConnection,
    UpdateProjectUserTimedOut() => FailureKind.timedOut,
    UpdateProjectUserNotFound() => FailureKind.notFound,
    UpdateProjectUserAlreadyExists() => FailureKind.alreadyExists,
    UpdateProjectUserPasswordRejected() => FailureKind.rejected,
    UpdateProjectUserRejected() => FailureKind.rejected,
    UpdateProjectUserForbidden() => FailureKind.forbidden,
    UpdateProjectUserRateLimited() => FailureKind.rateLimited,
    UpdateProjectUserServerError() => FailureKind.serverError,
    UpdateProjectUserMalformed() => FailureKind.malformed,
    UpdateProjectUserUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateProjectUserNoConnection extends UpdateProjectUserException
    implements NoConnectionFailure {
  /// Creates a [UpdateProjectUserNoConnection].
  const UpdateProjectUserNoConnection();

  @override
  String toString() => 'UpdateProjectUserNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UpdateProjectUserTimedOut extends UpdateProjectUserException
    implements TimedOutFailure {
  /// Creates a [UpdateProjectUserTimedOut].
  const UpdateProjectUserTimedOut();

  @override
  String toString() => 'UpdateProjectUserTimedOut()';
}

/// There is no user with this id.
final class UpdateProjectUserNotFound extends UpdateProjectUserException
    implements NotFoundFailure {
  /// Creates a [UpdateProjectUserNotFound].
  const UpdateProjectUserNotFound();

  @override
  String toString() => 'UpdateProjectUserNotFound()';
}

/// The id, the email or the phone number is already taken by another
/// user.
final class UpdateProjectUserAlreadyExists extends UpdateProjectUserException
    implements AlreadyExistsFailure {
  /// Creates a [UpdateProjectUserAlreadyExists].
  const UpdateProjectUserAlreadyExists();

  @override
  String toString() => 'UpdateProjectUserAlreadyExists()';
}

/// The password policy of the project refuses the password: it is one of
/// the last passwords of the user, or it holds the name, the email or the
/// phone number of the user.
final class UpdateProjectUserPasswordRejected
    extends UpdateProjectUserException {
  /// Creates a [UpdateProjectUserPasswordRejected].
  const UpdateProjectUserPasswordRejected(this.reason);

  /// Why the policy refuses it.
  final PasswordRejection reason;

  @override
  String toString() =>
      'UpdateProjectUserPasswordRejected(reason: ${reason.name})';
}

/// The server refused a value: an email or a phone number that is not
/// valid, a password that is too short, a label with characters other than
/// letters and digits. [message] is what the server said, for a log.
final class UpdateProjectUserRejected extends UpdateProjectUserException {
  /// Creates a [UpdateProjectUserRejected].
  const UpdateProjectUserRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'UpdateProjectUserRejected()';
}

/// The key of the call may not do this: it lacks the `users.read` or
/// `users.write` scope.
final class UpdateProjectUserForbidden extends UpdateProjectUserException
    implements ForbiddenFailure {
  /// Creates a [UpdateProjectUserForbidden].
  const UpdateProjectUserForbidden();

  @override
  String toString() => 'UpdateProjectUserForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class UpdateProjectUserRateLimited extends UpdateProjectUserException
    implements RateLimitedFailure {
  /// Creates a [UpdateProjectUserRateLimited].
  const UpdateProjectUserRateLimited();

  @override
  String toString() => 'UpdateProjectUserRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above,
/// other than 501. The fault is not in the request.
final class UpdateProjectUserServerError extends UpdateProjectUserException
    implements ServerErrorFailure {
  /// Creates a [UpdateProjectUserServerError].
  const UpdateProjectUserServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateProjectUserServerError(statusCode: $statusCode)';
}

/// The answer arrived but did not decode: the user the server holds does
/// not fit the spec.
final class UpdateProjectUserMalformed extends UpdateProjectUserException
    implements MalformedFailure {
  /// Creates a [UpdateProjectUserMalformed].
  const UpdateProjectUserMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateProjectUserMalformed(itemId: ${failure.itemId})';
}

/// Nothing the operation knows about: the catch-all of its failures.
final class UpdateProjectUserUnexpected extends UpdateProjectUserException
    implements UnexpectedFailure {
  /// Creates a [UpdateProjectUserUnexpected].
  const UpdateProjectUserUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateProjectUserUnexpected($error)';
}

/// The ways deleting a user can fail.
///
/// `appwrite_typed_server` classifies the errors of its SDK into these.
sealed class DeleteProjectUserException implements ClientFailure {
  const DeleteProjectUserException();

  @override
  FailureKind get kind => switch (this) {
    DeleteProjectUserNoConnection() => FailureKind.noConnection,
    DeleteProjectUserTimedOut() => FailureKind.timedOut,
    DeleteProjectUserNotFound() => FailureKind.notFound,
    DeleteProjectUserForbidden() => FailureKind.forbidden,
    DeleteProjectUserRateLimited() => FailureKind.rateLimited,
    DeleteProjectUserServerError() => FailureKind.serverError,
    DeleteProjectUserUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteProjectUserNoConnection extends DeleteProjectUserException
    implements NoConnectionFailure {
  /// Creates a [DeleteProjectUserNoConnection].
  const DeleteProjectUserNoConnection();

  @override
  String toString() => 'DeleteProjectUserNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class DeleteProjectUserTimedOut extends DeleteProjectUserException
    implements TimedOutFailure {
  /// Creates a [DeleteProjectUserTimedOut].
  const DeleteProjectUserTimedOut();

  @override
  String toString() => 'DeleteProjectUserTimedOut()';
}

/// There is no user with this id.
final class DeleteProjectUserNotFound extends DeleteProjectUserException
    implements NotFoundFailure {
  /// Creates a [DeleteProjectUserNotFound].
  const DeleteProjectUserNotFound();

  @override
  String toString() => 'DeleteProjectUserNotFound()';
}

/// The key of the call may not do this: it lacks the `users.read` or
/// `users.write` scope.
final class DeleteProjectUserForbidden extends DeleteProjectUserException
    implements ForbiddenFailure {
  /// Creates a [DeleteProjectUserForbidden].
  const DeleteProjectUserForbidden();

  @override
  String toString() => 'DeleteProjectUserForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class DeleteProjectUserRateLimited extends DeleteProjectUserException
    implements RateLimitedFailure {
  /// Creates a [DeleteProjectUserRateLimited].
  const DeleteProjectUserRateLimited();

  @override
  String toString() => 'DeleteProjectUserRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above,
/// other than 501. The fault is not in the request.
final class DeleteProjectUserServerError extends DeleteProjectUserException
    implements ServerErrorFailure {
  /// Creates a [DeleteProjectUserServerError].
  const DeleteProjectUserServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteProjectUserServerError(statusCode: $statusCode)';
}

/// Nothing the operation knows about: the catch-all of its failures.
final class DeleteProjectUserUnexpected extends DeleteProjectUserException
    implements UnexpectedFailure {
  /// Creates a [DeleteProjectUserUnexpected].
  const DeleteProjectUserUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteProjectUserUnexpected($error)';
}
