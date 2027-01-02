import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';

/// The ways reading a presence can fail.
sealed class GetProjectPresenceException implements ClientFailure {
  const GetProjectPresenceException();

  @override
  FailureKind get kind => switch (this) {
    GetProjectPresenceNoConnection() => FailureKind.noConnection,
    GetProjectPresenceTimedOut() => FailureKind.timedOut,
    GetProjectPresenceNotFound() => FailureKind.notFound,
    GetProjectPresenceMalformed() => FailureKind.malformed,
    GetProjectPresenceForbidden() => FailureKind.forbidden,
    GetProjectPresenceRateLimited() => FailureKind.rateLimited,
    GetProjectPresenceServerError() => FailureKind.serverError,
    GetProjectPresenceUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetProjectPresenceNoConnection extends GetProjectPresenceException
    implements NoConnectionFailure {
  /// Creates a [GetProjectPresenceNoConnection].
  const GetProjectPresenceNoConnection();

  @override
  String toString() => 'GetProjectPresenceNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class GetProjectPresenceTimedOut extends GetProjectPresenceException
    implements TimedOutFailure {
  /// Creates a [GetProjectPresenceTimedOut].
  const GetProjectPresenceTimedOut();

  @override
  String toString() => 'GetProjectPresenceTimedOut()';
}

/// The presence is not there, or it has expired.
final class GetProjectPresenceNotFound extends GetProjectPresenceException
    implements NotFoundFailure {
  /// Creates a [GetProjectPresenceNotFound].
  const GetProjectPresenceNotFound();

  @override
  String toString() => 'GetProjectPresenceNotFound()';
}

/// The server answered with something that could not be read.
final class GetProjectPresenceMalformed extends GetProjectPresenceException
    implements MalformedFailure {
  /// Creates a [GetProjectPresenceMalformed].
  const GetProjectPresenceMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetProjectPresenceMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class GetProjectPresenceForbidden extends GetProjectPresenceException
    implements ForbiddenFailure {
  /// Creates a [GetProjectPresenceForbidden].
  const GetProjectPresenceForbidden();

  @override
  String toString() => 'GetProjectPresenceForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class GetProjectPresenceRateLimited extends GetProjectPresenceException
    implements RateLimitedFailure {
  /// Creates a [GetProjectPresenceRateLimited].
  const GetProjectPresenceRateLimited();

  @override
  String toString() => 'GetProjectPresenceRateLimited()';
}

/// The server failed with a status of 500 or more.
final class GetProjectPresenceServerError extends GetProjectPresenceException
    implements ServerErrorFailure {
  /// Creates a [GetProjectPresenceServerError].
  const GetProjectPresenceServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetProjectPresenceServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class GetProjectPresenceUnexpected extends GetProjectPresenceException
    implements UnexpectedFailure {
  /// Creates a [GetProjectPresenceUnexpected].
  const GetProjectPresenceUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetProjectPresenceUnexpected($error)';
}

/// What an error thrown by reading a presence means.
GetProjectPresenceException getProjectPresenceExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetProjectPresenceNoConnection(),
  AppwriteException(type: 'presence_not_found') =>
    const GetProjectPresenceNotFound(),
  AppwriteException(code: 401 || 403) => const GetProjectPresenceForbidden(),
  AppwriteException(code: 429) => const GetProjectPresenceRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    GetProjectPresenceServerError(code),
  _ => GetProjectPresenceUnexpected(error, stackTrace),
};

/// The ways reading a page of presences can fail.
sealed class ListProjectPresencesException implements ClientFailure {
  const ListProjectPresencesException();

  @override
  FailureKind get kind => switch (this) {
    ListProjectPresencesNoConnection() => FailureKind.noConnection,
    ListProjectPresencesTimedOut() => FailureKind.timedOut,
    ListProjectPresencesRejected() => FailureKind.rejected,
    ListProjectPresencesMalformed() => FailureKind.malformed,
    ListProjectPresencesForbidden() => FailureKind.forbidden,
    ListProjectPresencesRateLimited() => FailureKind.rateLimited,
    ListProjectPresencesServerError() => FailureKind.serverError,
    ListProjectPresencesUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListProjectPresencesNoConnection
    extends ListProjectPresencesException
    implements NoConnectionFailure {
  /// Creates a [ListProjectPresencesNoConnection].
  const ListProjectPresencesNoConnection();

  @override
  String toString() => 'ListProjectPresencesNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class ListProjectPresencesTimedOut extends ListProjectPresencesException
    implements TimedOutFailure {
  /// Creates a [ListProjectPresencesTimedOut].
  const ListProjectPresencesTimedOut();

  @override
  String toString() => 'ListProjectPresencesTimedOut()';
}

/// The server refused the request as invalid, such as an empty name or
/// an unknown query.
final class ListProjectPresencesRejected extends ListProjectPresencesException {
  /// Creates a [ListProjectPresencesRejected].
  const ListProjectPresencesRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'ListProjectPresencesRejected($message)';
}

/// The server answered with something that could not be read.
final class ListProjectPresencesMalformed extends ListProjectPresencesException
    implements MalformedFailure {
  /// Creates a [ListProjectPresencesMalformed].
  const ListProjectPresencesMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() =>
      'ListProjectPresencesMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class ListProjectPresencesForbidden extends ListProjectPresencesException
    implements ForbiddenFailure {
  /// Creates a [ListProjectPresencesForbidden].
  const ListProjectPresencesForbidden();

  @override
  String toString() => 'ListProjectPresencesForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class ListProjectPresencesRateLimited
    extends ListProjectPresencesException
    implements RateLimitedFailure {
  /// Creates a [ListProjectPresencesRateLimited].
  const ListProjectPresencesRateLimited();

  @override
  String toString() => 'ListProjectPresencesRateLimited()';
}

/// The server failed with a status of 500 or more.
final class ListProjectPresencesServerError
    extends ListProjectPresencesException
    implements ServerErrorFailure {
  /// Creates a [ListProjectPresencesServerError].
  const ListProjectPresencesServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'ListProjectPresencesServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class ListProjectPresencesUnexpected extends ListProjectPresencesException
    implements UnexpectedFailure {
  /// Creates a [ListProjectPresencesUnexpected].
  const ListProjectPresencesUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListProjectPresencesUnexpected($error)';
}

/// What an error thrown by reading a page of presences means.
ListProjectPresencesException listProjectPresencesExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListProjectPresencesNoConnection(),
  AppwriteException(code: 401 || 403) => const ListProjectPresencesForbidden(),
  AppwriteException(code: 429) => const ListProjectPresencesRateLimited(),
  AppwriteException(code: 400, :final message) => ListProjectPresencesRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    ListProjectPresencesServerError(code),
  _ => ListProjectPresencesUnexpected(error, stackTrace),
};

/// The ways writing the presence of a user can fail.
sealed class SetProjectPresenceException implements ClientFailure {
  const SetProjectPresenceException();

  @override
  FailureKind get kind => switch (this) {
    SetProjectPresenceNoConnection() => FailureKind.noConnection,
    SetProjectPresenceTimedOut() => FailureKind.timedOut,
    SetProjectPresenceNotFound() => FailureKind.notFound,
    SetProjectPresenceRejected() => FailureKind.rejected,
    SetProjectPresenceMalformed() => FailureKind.malformed,
    SetProjectPresenceForbidden() => FailureKind.forbidden,
    SetProjectPresenceRateLimited() => FailureKind.rateLimited,
    SetProjectPresenceServerError() => FailureKind.serverError,
    SetProjectPresenceUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class SetProjectPresenceNoConnection extends SetProjectPresenceException
    implements NoConnectionFailure {
  /// Creates a [SetProjectPresenceNoConnection].
  const SetProjectPresenceNoConnection();

  @override
  String toString() => 'SetProjectPresenceNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class SetProjectPresenceTimedOut extends SetProjectPresenceException
    implements TimedOutFailure {
  /// Creates a [SetProjectPresenceTimedOut].
  const SetProjectPresenceTimedOut();

  @override
  String toString() => 'SetProjectPresenceTimedOut()';
}

/// The user is not there.
final class SetProjectPresenceNotFound extends SetProjectPresenceException
    implements NotFoundFailure {
  /// Creates a [SetProjectPresenceNotFound].
  const SetProjectPresenceNotFound();

  @override
  String toString() => 'SetProjectPresenceNotFound()';
}

/// The server refused the request as invalid, such as an empty name or
/// an unknown query.
final class SetProjectPresenceRejected extends SetProjectPresenceException {
  /// Creates a [SetProjectPresenceRejected].
  const SetProjectPresenceRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'SetProjectPresenceRejected($message)';
}

/// The server answered with something that could not be read.
final class SetProjectPresenceMalformed extends SetProjectPresenceException
    implements MalformedFailure {
  /// Creates a [SetProjectPresenceMalformed].
  const SetProjectPresenceMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'SetProjectPresenceMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class SetProjectPresenceForbidden extends SetProjectPresenceException
    implements ForbiddenFailure {
  /// Creates a [SetProjectPresenceForbidden].
  const SetProjectPresenceForbidden();

  @override
  String toString() => 'SetProjectPresenceForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class SetProjectPresenceRateLimited extends SetProjectPresenceException
    implements RateLimitedFailure {
  /// Creates a [SetProjectPresenceRateLimited].
  const SetProjectPresenceRateLimited();

  @override
  String toString() => 'SetProjectPresenceRateLimited()';
}

/// The server failed with a status of 500 or more.
final class SetProjectPresenceServerError extends SetProjectPresenceException
    implements ServerErrorFailure {
  /// Creates a [SetProjectPresenceServerError].
  const SetProjectPresenceServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'SetProjectPresenceServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class SetProjectPresenceUnexpected extends SetProjectPresenceException
    implements UnexpectedFailure {
  /// Creates a [SetProjectPresenceUnexpected].
  const SetProjectPresenceUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'SetProjectPresenceUnexpected($error)';
}

/// What an error thrown by writing the presence of a user means.
SetProjectPresenceException setProjectPresenceExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const SetProjectPresenceNoConnection(),
  AppwriteException(type: 'user_not_found') =>
    const SetProjectPresenceNotFound(),
  AppwriteException(code: 401 || 403) => const SetProjectPresenceForbidden(),
  AppwriteException(code: 429) => const SetProjectPresenceRateLimited(),
  AppwriteException(code: 400, :final message) => SetProjectPresenceRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    SetProjectPresenceServerError(code),
  _ => SetProjectPresenceUnexpected(error, stackTrace),
};

/// The ways changing a presence can fail.
sealed class UpdateProjectPresenceException implements ClientFailure {
  const UpdateProjectPresenceException();

  @override
  FailureKind get kind => switch (this) {
    UpdateProjectPresenceNoConnection() => FailureKind.noConnection,
    UpdateProjectPresenceTimedOut() => FailureKind.timedOut,
    UpdateProjectPresenceNotFound() => FailureKind.notFound,
    UpdateProjectPresenceRejected() => FailureKind.rejected,
    UpdateProjectPresenceMalformed() => FailureKind.malformed,
    UpdateProjectPresenceForbidden() => FailureKind.forbidden,
    UpdateProjectPresenceRateLimited() => FailureKind.rateLimited,
    UpdateProjectPresenceServerError() => FailureKind.serverError,
    UpdateProjectPresenceUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateProjectPresenceNoConnection
    extends UpdateProjectPresenceException
    implements NoConnectionFailure {
  /// Creates an [UpdateProjectPresenceNoConnection].
  const UpdateProjectPresenceNoConnection();

  @override
  String toString() => 'UpdateProjectPresenceNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class UpdateProjectPresenceTimedOut extends UpdateProjectPresenceException
    implements TimedOutFailure {
  /// Creates an [UpdateProjectPresenceTimedOut].
  const UpdateProjectPresenceTimedOut();

  @override
  String toString() => 'UpdateProjectPresenceTimedOut()';
}

/// The presence or its user is not there, or the presence has expired.
final class UpdateProjectPresenceNotFound extends UpdateProjectPresenceException
    implements NotFoundFailure {
  /// Creates an [UpdateProjectPresenceNotFound].
  const UpdateProjectPresenceNotFound();

  @override
  String toString() => 'UpdateProjectPresenceNotFound()';
}

/// The server refused the request as invalid, such as an empty name or
/// an unknown query.
final class UpdateProjectPresenceRejected
    extends UpdateProjectPresenceException {
  /// Creates an [UpdateProjectPresenceRejected].
  const UpdateProjectPresenceRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'UpdateProjectPresenceRejected($message)';
}

/// The server answered with something that could not be read.
final class UpdateProjectPresenceMalformed
    extends UpdateProjectPresenceException
    implements MalformedFailure {
  /// Creates an [UpdateProjectPresenceMalformed].
  const UpdateProjectPresenceMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() =>
      'UpdateProjectPresenceMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class UpdateProjectPresenceForbidden
    extends UpdateProjectPresenceException
    implements ForbiddenFailure {
  /// Creates an [UpdateProjectPresenceForbidden].
  const UpdateProjectPresenceForbidden();

  @override
  String toString() => 'UpdateProjectPresenceForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class UpdateProjectPresenceRateLimited
    extends UpdateProjectPresenceException
    implements RateLimitedFailure {
  /// Creates an [UpdateProjectPresenceRateLimited].
  const UpdateProjectPresenceRateLimited();

  @override
  String toString() => 'UpdateProjectPresenceRateLimited()';
}

/// The server failed with a status of 500 or more.
final class UpdateProjectPresenceServerError
    extends UpdateProjectPresenceException
    implements ServerErrorFailure {
  /// Creates an [UpdateProjectPresenceServerError].
  const UpdateProjectPresenceServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'UpdateProjectPresenceServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class UpdateProjectPresenceUnexpected
    extends UpdateProjectPresenceException
    implements UnexpectedFailure {
  /// Creates an [UpdateProjectPresenceUnexpected].
  const UpdateProjectPresenceUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateProjectPresenceUnexpected($error)';
}

/// What an error thrown by changing a presence means.
UpdateProjectPresenceException updateProjectPresenceExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateProjectPresenceNoConnection(),
  AppwriteException(type: 'presence_not_found' || 'user_not_found') =>
    const UpdateProjectPresenceNotFound(),
  AppwriteException(code: 401 || 403) => const UpdateProjectPresenceForbidden(),
  AppwriteException(code: 429) => const UpdateProjectPresenceRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateProjectPresenceRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    UpdateProjectPresenceServerError(code),
  _ => UpdateProjectPresenceUnexpected(error, stackTrace),
};

/// The ways removing a presence can fail.
sealed class DeleteProjectPresenceException implements ClientFailure {
  const DeleteProjectPresenceException();

  @override
  FailureKind get kind => switch (this) {
    DeleteProjectPresenceNoConnection() => FailureKind.noConnection,
    DeleteProjectPresenceTimedOut() => FailureKind.timedOut,
    DeleteProjectPresenceNotFound() => FailureKind.notFound,
    DeleteProjectPresenceForbidden() => FailureKind.forbidden,
    DeleteProjectPresenceRateLimited() => FailureKind.rateLimited,
    DeleteProjectPresenceServerError() => FailureKind.serverError,
    DeleteProjectPresenceUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteProjectPresenceNoConnection
    extends DeleteProjectPresenceException
    implements NoConnectionFailure {
  /// Creates a [DeleteProjectPresenceNoConnection].
  const DeleteProjectPresenceNoConnection();

  @override
  String toString() => 'DeleteProjectPresenceNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class DeleteProjectPresenceTimedOut extends DeleteProjectPresenceException
    implements TimedOutFailure {
  /// Creates a [DeleteProjectPresenceTimedOut].
  const DeleteProjectPresenceTimedOut();

  @override
  String toString() => 'DeleteProjectPresenceTimedOut()';
}

/// The presence is not there, or it has expired.
final class DeleteProjectPresenceNotFound extends DeleteProjectPresenceException
    implements NotFoundFailure {
  /// Creates a [DeleteProjectPresenceNotFound].
  const DeleteProjectPresenceNotFound();

  @override
  String toString() => 'DeleteProjectPresenceNotFound()';
}

/// The API key has no scope for this.
final class DeleteProjectPresenceForbidden
    extends DeleteProjectPresenceException
    implements ForbiddenFailure {
  /// Creates a [DeleteProjectPresenceForbidden].
  const DeleteProjectPresenceForbidden();

  @override
  String toString() => 'DeleteProjectPresenceForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class DeleteProjectPresenceRateLimited
    extends DeleteProjectPresenceException
    implements RateLimitedFailure {
  /// Creates a [DeleteProjectPresenceRateLimited].
  const DeleteProjectPresenceRateLimited();

  @override
  String toString() => 'DeleteProjectPresenceRateLimited()';
}

/// The server failed with a status of 500 or more.
final class DeleteProjectPresenceServerError
    extends DeleteProjectPresenceException
    implements ServerErrorFailure {
  /// Creates a [DeleteProjectPresenceServerError].
  const DeleteProjectPresenceServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'DeleteProjectPresenceServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class DeleteProjectPresenceUnexpected
    extends DeleteProjectPresenceException
    implements UnexpectedFailure {
  /// Creates a [DeleteProjectPresenceUnexpected].
  const DeleteProjectPresenceUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteProjectPresenceUnexpected($error)';
}

/// What an error thrown by removing a presence means.
DeleteProjectPresenceException deleteProjectPresenceExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteProjectPresenceNoConnection(),
  AppwriteException(type: 'presence_not_found') =>
    const DeleteProjectPresenceNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteProjectPresenceForbidden(),
  AppwriteException(code: 429) => const DeleteProjectPresenceRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    DeleteProjectPresenceServerError(code),
  _ => DeleteProjectPresenceUnexpected(error, stackTrace),
};
