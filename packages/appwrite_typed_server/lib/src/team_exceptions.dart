import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';

/// The ways reading a team, its preferences or one of its members can fail.
sealed class GetProjectTeamException implements ClientFailure {
  const GetProjectTeamException();

  @override
  FailureKind get kind => switch (this) {
    GetProjectTeamNoConnection() => FailureKind.noConnection,
    GetProjectTeamTimedOut() => FailureKind.timedOut,
    GetProjectTeamNotFound() => FailureKind.notFound,
    GetProjectTeamMalformed() => FailureKind.malformed,
    GetProjectTeamForbidden() => FailureKind.forbidden,
    GetProjectTeamRateLimited() => FailureKind.rateLimited,
    GetProjectTeamServerError() => FailureKind.serverError,
    GetProjectTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetProjectTeamNoConnection extends GetProjectTeamException
    implements NoConnectionFailure {
  /// Creates a [GetProjectTeamNoConnection].
  const GetProjectTeamNoConnection();

  @override
  String toString() => 'GetProjectTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class GetProjectTeamTimedOut extends GetProjectTeamException
    implements TimedOutFailure {
  /// Creates a [GetProjectTeamTimedOut].
  const GetProjectTeamTimedOut();

  @override
  String toString() => 'GetProjectTeamTimedOut()';
}

/// There is no team with this id, or no member with this id in it.
final class GetProjectTeamNotFound extends GetProjectTeamException
    implements NotFoundFailure {
  /// Creates a [GetProjectTeamNotFound].
  const GetProjectTeamNotFound();

  @override
  String toString() => 'GetProjectTeamNotFound()';
}

/// The server answered with something that could not be read.
final class GetProjectTeamMalformed extends GetProjectTeamException
    implements MalformedFailure {
  /// Creates a [GetProjectTeamMalformed].
  const GetProjectTeamMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetProjectTeamMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class GetProjectTeamForbidden extends GetProjectTeamException
    implements ForbiddenFailure {
  /// Creates a [GetProjectTeamForbidden].
  const GetProjectTeamForbidden();

  @override
  String toString() => 'GetProjectTeamForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class GetProjectTeamRateLimited extends GetProjectTeamException
    implements RateLimitedFailure {
  /// Creates a [GetProjectTeamRateLimited].
  const GetProjectTeamRateLimited();

  @override
  String toString() => 'GetProjectTeamRateLimited()';
}

/// The server failed with a status of 500 or more.
final class GetProjectTeamServerError extends GetProjectTeamException
    implements ServerErrorFailure {
  /// Creates a [GetProjectTeamServerError].
  const GetProjectTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetProjectTeamServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class GetProjectTeamUnexpected extends GetProjectTeamException
    implements UnexpectedFailure {
  /// Creates a [GetProjectTeamUnexpected].
  const GetProjectTeamUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetProjectTeamUnexpected($error)';
}

/// What an error thrown by reading a team, its preferences or one of its members means.
GetProjectTeamException getProjectTeamExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetProjectTeamNoConnection(),
  AppwriteException(
    type: 'team_not_found' || 'membership_not_found' || 'team_invite_not_found',
  ) =>
    const GetProjectTeamNotFound(),
  AppwriteException(code: 401 || 403) => const GetProjectTeamForbidden(),
  AppwriteException(code: 429) => const GetProjectTeamRateLimited(),
  AppwriteException(serverErrorCode: final code?) => GetProjectTeamServerError(
    code,
  ),
  _ => GetProjectTeamUnexpected(error, stackTrace),
};

/// The ways reading a page of teams or of the members of one can fail.
sealed class ListProjectTeamsException implements ClientFailure {
  const ListProjectTeamsException();

  @override
  FailureKind get kind => switch (this) {
    ListProjectTeamsNoConnection() => FailureKind.noConnection,
    ListProjectTeamsTimedOut() => FailureKind.timedOut,
    ListProjectTeamsNotFound() => FailureKind.notFound,
    ListProjectTeamsRejected() => FailureKind.rejected,
    ListProjectTeamsForbidden() => FailureKind.forbidden,
    ListProjectTeamsRateLimited() => FailureKind.rateLimited,
    ListProjectTeamsServerError() => FailureKind.serverError,
    ListProjectTeamsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListProjectTeamsNoConnection extends ListProjectTeamsException
    implements NoConnectionFailure {
  /// Creates a [ListProjectTeamsNoConnection].
  const ListProjectTeamsNoConnection();

  @override
  String toString() => 'ListProjectTeamsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class ListProjectTeamsTimedOut extends ListProjectTeamsException
    implements TimedOutFailure {
  /// Creates a [ListProjectTeamsTimedOut].
  const ListProjectTeamsTimedOut();

  @override
  String toString() => 'ListProjectTeamsTimedOut()';
}

/// There is no team with this id.
final class ListProjectTeamsNotFound extends ListProjectTeamsException
    implements NotFoundFailure {
  /// Creates a [ListProjectTeamsNotFound].
  const ListProjectTeamsNotFound();

  @override
  String toString() => 'ListProjectTeamsNotFound()';
}

/// The server refused the request as invalid, such as an empty name or
/// an unknown query.
final class ListProjectTeamsRejected extends ListProjectTeamsException {
  /// Creates a [ListProjectTeamsRejected].
  const ListProjectTeamsRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'ListProjectTeamsRejected($message)';
}

/// The API key has no scope for this.
final class ListProjectTeamsForbidden extends ListProjectTeamsException
    implements ForbiddenFailure {
  /// Creates a [ListProjectTeamsForbidden].
  const ListProjectTeamsForbidden();

  @override
  String toString() => 'ListProjectTeamsForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class ListProjectTeamsRateLimited extends ListProjectTeamsException
    implements RateLimitedFailure {
  /// Creates a [ListProjectTeamsRateLimited].
  const ListProjectTeamsRateLimited();

  @override
  String toString() => 'ListProjectTeamsRateLimited()';
}

/// The server failed with a status of 500 or more.
final class ListProjectTeamsServerError extends ListProjectTeamsException
    implements ServerErrorFailure {
  /// Creates a [ListProjectTeamsServerError].
  const ListProjectTeamsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ListProjectTeamsServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class ListProjectTeamsUnexpected extends ListProjectTeamsException
    implements UnexpectedFailure {
  /// Creates a [ListProjectTeamsUnexpected].
  const ListProjectTeamsUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListProjectTeamsUnexpected($error)';
}

/// What an error thrown by reading a page of teams or of the members of one means.
ListProjectTeamsException listProjectTeamsExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListProjectTeamsNoConnection(),
  AppwriteException(type: 'team_not_found') => const ListProjectTeamsNotFound(),
  AppwriteException(code: 401 || 403) => const ListProjectTeamsForbidden(),
  AppwriteException(code: 429) => const ListProjectTeamsRateLimited(),
  AppwriteException(code: 400, :final message) => ListProjectTeamsRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    ListProjectTeamsServerError(code),
  _ => ListProjectTeamsUnexpected(error, stackTrace),
};

/// The ways making a team can fail.
sealed class CreateProjectTeamException implements ClientFailure {
  const CreateProjectTeamException();

  @override
  FailureKind get kind => switch (this) {
    CreateProjectTeamNoConnection() => FailureKind.noConnection,
    CreateProjectTeamTimedOut() => FailureKind.timedOut,
    CreateProjectTeamAlreadyExists() => FailureKind.alreadyExists,
    CreateProjectTeamRejected() => FailureKind.rejected,
    CreateProjectTeamMalformed() => FailureKind.malformed,
    CreateProjectTeamForbidden() => FailureKind.forbidden,
    CreateProjectTeamRateLimited() => FailureKind.rateLimited,
    CreateProjectTeamServerError() => FailureKind.serverError,
    CreateProjectTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateProjectTeamNoConnection extends CreateProjectTeamException
    implements NoConnectionFailure {
  /// Creates a [CreateProjectTeamNoConnection].
  const CreateProjectTeamNoConnection();

  @override
  String toString() => 'CreateProjectTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class CreateProjectTeamTimedOut extends CreateProjectTeamException
    implements TimedOutFailure {
  /// Creates a [CreateProjectTeamTimedOut].
  const CreateProjectTeamTimedOut();

  @override
  String toString() => 'CreateProjectTeamTimedOut()';
}

/// A team with this id already exists.
final class CreateProjectTeamAlreadyExists extends CreateProjectTeamException
    implements AlreadyExistsFailure {
  /// Creates a [CreateProjectTeamAlreadyExists].
  const CreateProjectTeamAlreadyExists();

  @override
  String toString() => 'CreateProjectTeamAlreadyExists()';
}

/// The server refused the request as invalid, such as an empty name or
/// an unknown query.
final class CreateProjectTeamRejected extends CreateProjectTeamException {
  /// Creates a [CreateProjectTeamRejected].
  const CreateProjectTeamRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'CreateProjectTeamRejected($message)';
}

/// The server answered with something that could not be read.
final class CreateProjectTeamMalformed extends CreateProjectTeamException
    implements MalformedFailure {
  /// Creates a [CreateProjectTeamMalformed].
  const CreateProjectTeamMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'CreateProjectTeamMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class CreateProjectTeamForbidden extends CreateProjectTeamException
    implements ForbiddenFailure {
  /// Creates a [CreateProjectTeamForbidden].
  const CreateProjectTeamForbidden();

  @override
  String toString() => 'CreateProjectTeamForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class CreateProjectTeamRateLimited extends CreateProjectTeamException
    implements RateLimitedFailure {
  /// Creates a [CreateProjectTeamRateLimited].
  const CreateProjectTeamRateLimited();

  @override
  String toString() => 'CreateProjectTeamRateLimited()';
}

/// The server failed with a status of 500 or more.
final class CreateProjectTeamServerError extends CreateProjectTeamException
    implements ServerErrorFailure {
  /// Creates a [CreateProjectTeamServerError].
  const CreateProjectTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'CreateProjectTeamServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class CreateProjectTeamUnexpected extends CreateProjectTeamException
    implements UnexpectedFailure {
  /// Creates a [CreateProjectTeamUnexpected].
  const CreateProjectTeamUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateProjectTeamUnexpected($error)';
}

/// What an error thrown by making a team means.
CreateProjectTeamException createProjectTeamExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const CreateProjectTeamNoConnection(),
  AppwriteException(type: 'team_already_exists') =>
    const CreateProjectTeamAlreadyExists(),
  AppwriteException(code: 401 || 403) => const CreateProjectTeamForbidden(),
  AppwriteException(code: 429) => const CreateProjectTeamRateLimited(),
  AppwriteException(code: 400, :final message) => CreateProjectTeamRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    CreateProjectTeamServerError(code),
  _ => CreateProjectTeamUnexpected(error, stackTrace),
};

/// The ways changing a team: its name, its preferences or the roles of a member can fail.
sealed class UpdateProjectTeamException implements ClientFailure {
  const UpdateProjectTeamException();

  @override
  FailureKind get kind => switch (this) {
    UpdateProjectTeamNoConnection() => FailureKind.noConnection,
    UpdateProjectTeamTimedOut() => FailureKind.timedOut,
    UpdateProjectTeamNotFound() => FailureKind.notFound,
    UpdateProjectTeamRejected() => FailureKind.rejected,
    UpdateProjectTeamMalformed() => FailureKind.malformed,
    UpdateProjectTeamForbidden() => FailureKind.forbidden,
    UpdateProjectTeamRateLimited() => FailureKind.rateLimited,
    UpdateProjectTeamServerError() => FailureKind.serverError,
    UpdateProjectTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateProjectTeamNoConnection extends UpdateProjectTeamException
    implements NoConnectionFailure {
  /// Creates an [UpdateProjectTeamNoConnection].
  const UpdateProjectTeamNoConnection();

  @override
  String toString() => 'UpdateProjectTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class UpdateProjectTeamTimedOut extends UpdateProjectTeamException
    implements TimedOutFailure {
  /// Creates an [UpdateProjectTeamTimedOut].
  const UpdateProjectTeamTimedOut();

  @override
  String toString() => 'UpdateProjectTeamTimedOut()';
}

/// There is no team with this id, or no member with this id in it.
final class UpdateProjectTeamNotFound extends UpdateProjectTeamException
    implements NotFoundFailure {
  /// Creates an [UpdateProjectTeamNotFound].
  const UpdateProjectTeamNotFound();

  @override
  String toString() => 'UpdateProjectTeamNotFound()';
}

/// The server refused the request as invalid, such as an empty name or
/// an unknown query.
final class UpdateProjectTeamRejected extends UpdateProjectTeamException {
  /// Creates an [UpdateProjectTeamRejected].
  const UpdateProjectTeamRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'UpdateProjectTeamRejected($message)';
}

/// The server answered with something that could not be read.
final class UpdateProjectTeamMalformed extends UpdateProjectTeamException
    implements MalformedFailure {
  /// Creates an [UpdateProjectTeamMalformed].
  const UpdateProjectTeamMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateProjectTeamMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class UpdateProjectTeamForbidden extends UpdateProjectTeamException
    implements ForbiddenFailure {
  /// Creates an [UpdateProjectTeamForbidden].
  const UpdateProjectTeamForbidden();

  @override
  String toString() => 'UpdateProjectTeamForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class UpdateProjectTeamRateLimited extends UpdateProjectTeamException
    implements RateLimitedFailure {
  /// Creates an [UpdateProjectTeamRateLimited].
  const UpdateProjectTeamRateLimited();

  @override
  String toString() => 'UpdateProjectTeamRateLimited()';
}

/// The server failed with a status of 500 or more.
final class UpdateProjectTeamServerError extends UpdateProjectTeamException
    implements ServerErrorFailure {
  /// Creates an [UpdateProjectTeamServerError].
  const UpdateProjectTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateProjectTeamServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class UpdateProjectTeamUnexpected extends UpdateProjectTeamException
    implements UnexpectedFailure {
  /// Creates an [UpdateProjectTeamUnexpected].
  const UpdateProjectTeamUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateProjectTeamUnexpected($error)';
}

/// What an error thrown by changing a team: its name, its preferences or the roles of a member means.
UpdateProjectTeamException updateProjectTeamExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateProjectTeamNoConnection(),
  AppwriteException(
    type: 'team_not_found' || 'membership_not_found' || 'team_invite_not_found',
  ) =>
    const UpdateProjectTeamNotFound(),
  AppwriteException(code: 401 || 403) => const UpdateProjectTeamForbidden(),
  AppwriteException(code: 429) => const UpdateProjectTeamRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateProjectTeamRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    UpdateProjectTeamServerError(code),
  _ => UpdateProjectTeamUnexpected(error, stackTrace),
};

/// The ways deleting a team or removing a member can fail.
sealed class DeleteProjectTeamException implements ClientFailure {
  const DeleteProjectTeamException();

  @override
  FailureKind get kind => switch (this) {
    DeleteProjectTeamNoConnection() => FailureKind.noConnection,
    DeleteProjectTeamTimedOut() => FailureKind.timedOut,
    DeleteProjectTeamNotFound() => FailureKind.notFound,
    DeleteProjectTeamForbidden() => FailureKind.forbidden,
    DeleteProjectTeamRateLimited() => FailureKind.rateLimited,
    DeleteProjectTeamServerError() => FailureKind.serverError,
    DeleteProjectTeamUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteProjectTeamNoConnection extends DeleteProjectTeamException
    implements NoConnectionFailure {
  /// Creates a [DeleteProjectTeamNoConnection].
  const DeleteProjectTeamNoConnection();

  @override
  String toString() => 'DeleteProjectTeamNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class DeleteProjectTeamTimedOut extends DeleteProjectTeamException
    implements TimedOutFailure {
  /// Creates a [DeleteProjectTeamTimedOut].
  const DeleteProjectTeamTimedOut();

  @override
  String toString() => 'DeleteProjectTeamTimedOut()';
}

/// There is no team with this id, or no member with this id in it.
final class DeleteProjectTeamNotFound extends DeleteProjectTeamException
    implements NotFoundFailure {
  /// Creates a [DeleteProjectTeamNotFound].
  const DeleteProjectTeamNotFound();

  @override
  String toString() => 'DeleteProjectTeamNotFound()';
}

/// The API key has no scope for this.
final class DeleteProjectTeamForbidden extends DeleteProjectTeamException
    implements ForbiddenFailure {
  /// Creates a [DeleteProjectTeamForbidden].
  const DeleteProjectTeamForbidden();

  @override
  String toString() => 'DeleteProjectTeamForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class DeleteProjectTeamRateLimited extends DeleteProjectTeamException
    implements RateLimitedFailure {
  /// Creates a [DeleteProjectTeamRateLimited].
  const DeleteProjectTeamRateLimited();

  @override
  String toString() => 'DeleteProjectTeamRateLimited()';
}

/// The server failed with a status of 500 or more.
final class DeleteProjectTeamServerError extends DeleteProjectTeamException
    implements ServerErrorFailure {
  /// Creates a [DeleteProjectTeamServerError].
  const DeleteProjectTeamServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteProjectTeamServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class DeleteProjectTeamUnexpected extends DeleteProjectTeamException
    implements UnexpectedFailure {
  /// Creates a [DeleteProjectTeamUnexpected].
  const DeleteProjectTeamUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteProjectTeamUnexpected($error)';
}

/// What an error thrown by deleting a team or removing a member means.
DeleteProjectTeamException deleteProjectTeamExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteProjectTeamNoConnection(),
  AppwriteException(
    type: 'team_not_found' || 'membership_not_found' || 'team_invite_not_found',
  ) =>
    const DeleteProjectTeamNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteProjectTeamForbidden(),
  AppwriteException(code: 429) => const DeleteProjectTeamRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    DeleteProjectTeamServerError(code),
  _ => DeleteProjectTeamUnexpected(error, stackTrace),
};

/// The ways adding a member to a team can fail.
sealed class AddTeamMemberException implements ClientFailure {
  const AddTeamMemberException();

  @override
  FailureKind get kind => switch (this) {
    AddTeamMemberNoConnection() => FailureKind.noConnection,
    AddTeamMemberTimedOut() => FailureKind.timedOut,
    AddTeamMemberNotFound() => FailureKind.notFound,
    AddTeamMemberAlreadyMember() => FailureKind.alreadyExists,
    AddTeamMemberRejected() => FailureKind.rejected,
    AddTeamMemberMalformed() => FailureKind.malformed,
    AddTeamMemberForbidden() => FailureKind.forbidden,
    AddTeamMemberRateLimited() => FailureKind.rateLimited,
    AddTeamMemberServerError() => FailureKind.serverError,
    AddTeamMemberUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class AddTeamMemberNoConnection extends AddTeamMemberException
    implements NoConnectionFailure {
  /// Creates an [AddTeamMemberNoConnection].
  const AddTeamMemberNoConnection();

  @override
  String toString() => 'AddTeamMemberNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class AddTeamMemberTimedOut extends AddTeamMemberException
    implements TimedOutFailure {
  /// Creates an [AddTeamMemberTimedOut].
  const AddTeamMemberTimedOut();

  @override
  String toString() => 'AddTeamMemberTimedOut()';
}

/// There is no team with this id, or no user with the id given.
final class AddTeamMemberNotFound extends AddTeamMemberException
    implements NotFoundFailure {
  /// Creates an [AddTeamMemberNotFound].
  const AddTeamMemberNotFound();

  @override
  String toString() => 'AddTeamMemberNotFound()';
}

/// The user is a member of the team already.
final class AddTeamMemberAlreadyMember extends AddTeamMemberException
    implements AlreadyExistsFailure {
  /// Creates an [AddTeamMemberAlreadyMember].
  const AddTeamMemberAlreadyMember();

  @override
  String toString() => 'AddTeamMemberAlreadyMember()';
}

/// The server refused the request as invalid, such as an empty name or
/// an unknown query.
final class AddTeamMemberRejected extends AddTeamMemberException {
  /// Creates an [AddTeamMemberRejected].
  const AddTeamMemberRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'AddTeamMemberRejected($message)';
}

/// The server answered with something that could not be read.
final class AddTeamMemberMalformed extends AddTeamMemberException
    implements MalformedFailure {
  /// Creates an [AddTeamMemberMalformed].
  const AddTeamMemberMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'AddTeamMemberMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class AddTeamMemberForbidden extends AddTeamMemberException
    implements ForbiddenFailure {
  /// Creates an [AddTeamMemberForbidden].
  const AddTeamMemberForbidden();

  @override
  String toString() => 'AddTeamMemberForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class AddTeamMemberRateLimited extends AddTeamMemberException
    implements RateLimitedFailure {
  /// Creates an [AddTeamMemberRateLimited].
  const AddTeamMemberRateLimited();

  @override
  String toString() => 'AddTeamMemberRateLimited()';
}

/// The server failed with a status of 500 or more.
final class AddTeamMemberServerError extends AddTeamMemberException
    implements ServerErrorFailure {
  /// Creates an [AddTeamMemberServerError].
  const AddTeamMemberServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'AddTeamMemberServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class AddTeamMemberUnexpected extends AddTeamMemberException
    implements UnexpectedFailure {
  /// Creates an [AddTeamMemberUnexpected].
  const AddTeamMemberUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'AddTeamMemberUnexpected($error)';
}

/// What an error thrown by adding a member to a team means.
AddTeamMemberException addTeamMemberExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const AddTeamMemberNoConnection(),
  AppwriteException(type: 'team_not_found' || 'user_not_found') =>
    const AddTeamMemberNotFound(),
  AppwriteException(
    type: 'membership_already_confirmed' || 'team_invite_already_exists',
  ) =>
    const AddTeamMemberAlreadyMember(),
  AppwriteException(code: 401 || 403) => const AddTeamMemberForbidden(),
  AppwriteException(code: 429) => const AddTeamMemberRateLimited(),
  AppwriteException(code: 400, :final message) => AddTeamMemberRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => AddTeamMemberServerError(
    code,
  ),
  _ => AddTeamMemberUnexpected(error, stackTrace),
};

/// The ways accepting an invitation to a team for its user can fail.
sealed class ConfirmTeamMembershipException implements ClientFailure {
  const ConfirmTeamMembershipException();

  @override
  FailureKind get kind => switch (this) {
    ConfirmTeamMembershipNoConnection() => FailureKind.noConnection,
    ConfirmTeamMembershipTimedOut() => FailureKind.timedOut,
    ConfirmTeamMembershipNotFound() => FailureKind.notFound,
    ConfirmTeamMembershipInvalidSecret() => FailureKind.rejected,
    ConfirmTeamMembershipAlreadyConfirmed() => FailureKind.conflict,
    ConfirmTeamMembershipWrongUser() => FailureKind.rejected,
    ConfirmTeamMembershipRejected() => FailureKind.rejected,
    ConfirmTeamMembershipMalformed() => FailureKind.malformed,
    ConfirmTeamMembershipForbidden() => FailureKind.forbidden,
    ConfirmTeamMembershipRateLimited() => FailureKind.rateLimited,
    ConfirmTeamMembershipServerError() => FailureKind.serverError,
    ConfirmTeamMembershipUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ConfirmTeamMembershipNoConnection
    extends ConfirmTeamMembershipException
    implements NoConnectionFailure {
  /// Creates a [ConfirmTeamMembershipNoConnection].
  const ConfirmTeamMembershipNoConnection();

  @override
  String toString() => 'ConfirmTeamMembershipNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class ConfirmTeamMembershipTimedOut extends ConfirmTeamMembershipException
    implements TimedOutFailure {
  /// Creates a [ConfirmTeamMembershipTimedOut].
  const ConfirmTeamMembershipTimedOut();

  @override
  String toString() => 'ConfirmTeamMembershipTimedOut()';
}

/// There is no such team, membership or user.
final class ConfirmTeamMembershipNotFound extends ConfirmTeamMembershipException
    implements NotFoundFailure {
  /// Creates a [ConfirmTeamMembershipNotFound].
  const ConfirmTeamMembershipNotFound();

  @override
  String toString() => 'ConfirmTeamMembershipNotFound()';
}

/// The secret is not the one of the invitation, or it expired.
final class ConfirmTeamMembershipInvalidSecret
    extends ConfirmTeamMembershipException {
  /// Creates a [ConfirmTeamMembershipInvalidSecret].
  const ConfirmTeamMembershipInvalidSecret();

  @override
  String toString() => 'ConfirmTeamMembershipInvalidSecret()';
}

/// The invitation was accepted already.
final class ConfirmTeamMembershipAlreadyConfirmed
    extends ConfirmTeamMembershipException {
  /// Creates a [ConfirmTeamMembershipAlreadyConfirmed].
  const ConfirmTeamMembershipAlreadyConfirmed();

  @override
  String toString() => 'ConfirmTeamMembershipAlreadyConfirmed()';
}

/// The invitation is for another user.
final class ConfirmTeamMembershipWrongUser
    extends ConfirmTeamMembershipException {
  /// Creates a [ConfirmTeamMembershipWrongUser].
  const ConfirmTeamMembershipWrongUser();

  @override
  String toString() => 'ConfirmTeamMembershipWrongUser()';
}

/// The server refused the request as invalid, such as an empty name or
/// an unknown query.
final class ConfirmTeamMembershipRejected
    extends ConfirmTeamMembershipException {
  /// Creates a [ConfirmTeamMembershipRejected].
  const ConfirmTeamMembershipRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'ConfirmTeamMembershipRejected($message)';
}

/// The server answered with something that could not be read.
final class ConfirmTeamMembershipMalformed
    extends ConfirmTeamMembershipException
    implements MalformedFailure {
  /// Creates a [ConfirmTeamMembershipMalformed].
  const ConfirmTeamMembershipMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() =>
      'ConfirmTeamMembershipMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class ConfirmTeamMembershipForbidden
    extends ConfirmTeamMembershipException
    implements ForbiddenFailure {
  /// Creates a [ConfirmTeamMembershipForbidden].
  const ConfirmTeamMembershipForbidden();

  @override
  String toString() => 'ConfirmTeamMembershipForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class ConfirmTeamMembershipRateLimited
    extends ConfirmTeamMembershipException
    implements RateLimitedFailure {
  /// Creates a [ConfirmTeamMembershipRateLimited].
  const ConfirmTeamMembershipRateLimited();

  @override
  String toString() => 'ConfirmTeamMembershipRateLimited()';
}

/// The server failed with a status of 500 or more.
final class ConfirmTeamMembershipServerError
    extends ConfirmTeamMembershipException
    implements ServerErrorFailure {
  /// Creates a [ConfirmTeamMembershipServerError].
  const ConfirmTeamMembershipServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'ConfirmTeamMembershipServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class ConfirmTeamMembershipUnexpected
    extends ConfirmTeamMembershipException
    implements UnexpectedFailure {
  /// Creates a [ConfirmTeamMembershipUnexpected].
  const ConfirmTeamMembershipUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ConfirmTeamMembershipUnexpected($error)';
}

/// What an error thrown by accepting an invitation to a team for its user means.
ConfirmTeamMembershipException confirmTeamMembershipExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ConfirmTeamMembershipNoConnection(),
  AppwriteException(
    type: 'team_not_found' ||
        'membership_not_found' ||
        'team_invite_not_found' ||
        'user_not_found',
  ) =>
    const ConfirmTeamMembershipNotFound(),
  AppwriteException(type: 'team_invalid_secret') =>
    const ConfirmTeamMembershipInvalidSecret(),
  AppwriteException(type: 'membership_already_confirmed') =>
    const ConfirmTeamMembershipAlreadyConfirmed(),
  AppwriteException(type: 'team_invite_mismatch') =>
    const ConfirmTeamMembershipWrongUser(),
  AppwriteException(code: 401 || 403) => const ConfirmTeamMembershipForbidden(),
  AppwriteException(code: 429) => const ConfirmTeamMembershipRateLimited(),
  AppwriteException(code: 400, :final message) => ConfirmTeamMembershipRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    ConfirmTeamMembershipServerError(code),
  _ => ConfirmTeamMembershipUnexpected(error, stackTrace),
};
