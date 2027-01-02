import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';

/// The ways reading a file token can fail.
sealed class GetFileTokenException implements ClientFailure {
  const GetFileTokenException();

  @override
  FailureKind get kind => switch (this) {
    GetFileTokenNoConnection() => FailureKind.noConnection,
    GetFileTokenTimedOut() => FailureKind.timedOut,
    GetFileTokenNotFound() => FailureKind.notFound,
    GetFileTokenMalformed() => FailureKind.malformed,
    GetFileTokenForbidden() => FailureKind.forbidden,
    GetFileTokenRateLimited() => FailureKind.rateLimited,
    GetFileTokenServerError() => FailureKind.serverError,
    GetFileTokenUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetFileTokenNoConnection extends GetFileTokenException
    implements NoConnectionFailure {
  /// Creates a [GetFileTokenNoConnection].
  const GetFileTokenNoConnection();

  @override
  String toString() => 'GetFileTokenNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class GetFileTokenTimedOut extends GetFileTokenException
    implements TimedOutFailure {
  /// Creates a [GetFileTokenTimedOut].
  const GetFileTokenTimedOut();

  @override
  String toString() => 'GetFileTokenTimedOut()';
}

/// There is no token with this id.
final class GetFileTokenNotFound extends GetFileTokenException
    implements NotFoundFailure {
  /// Creates a [GetFileTokenNotFound].
  const GetFileTokenNotFound();

  @override
  String toString() => 'GetFileTokenNotFound()';
}

/// The server answered with a token that could not be read.
final class GetFileTokenMalformed extends GetFileTokenException
    implements MalformedFailure {
  /// Creates a [GetFileTokenMalformed].
  const GetFileTokenMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetFileTokenMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class GetFileTokenForbidden extends GetFileTokenException
    implements ForbiddenFailure {
  /// Creates a [GetFileTokenForbidden].
  const GetFileTokenForbidden();

  @override
  String toString() => 'GetFileTokenForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class GetFileTokenRateLimited extends GetFileTokenException
    implements RateLimitedFailure {
  /// Creates a [GetFileTokenRateLimited].
  const GetFileTokenRateLimited();

  @override
  String toString() => 'GetFileTokenRateLimited()';
}

/// The server failed with a status of 500 or more.
final class GetFileTokenServerError extends GetFileTokenException
    implements ServerErrorFailure {
  /// Creates a [GetFileTokenServerError].
  const GetFileTokenServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetFileTokenServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class GetFileTokenUnexpected extends GetFileTokenException
    implements UnexpectedFailure {
  /// Creates a [GetFileTokenUnexpected].
  const GetFileTokenUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetFileTokenUnexpected($error)';
}

/// What an error thrown by reading a file token means.
GetFileTokenException getFileTokenExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetFileTokenNoConnection(),
  AppwriteException(type: 'token_not_found') => const GetFileTokenNotFound(),
  AppwriteException(code: 401 || 403) => const GetFileTokenForbidden(),
  AppwriteException(code: 429) => const GetFileTokenRateLimited(),
  AppwriteException(serverErrorCode: final code?) => GetFileTokenServerError(
    code,
  ),
  _ => GetFileTokenUnexpected(error, stackTrace),
};

/// The ways reading the tokens of a file can fail.
sealed class ListFileTokensException implements ClientFailure {
  const ListFileTokensException();

  @override
  FailureKind get kind => switch (this) {
    ListFileTokensNoConnection() => FailureKind.noConnection,
    ListFileTokensTimedOut() => FailureKind.timedOut,
    ListFileTokensNotFound() => FailureKind.notFound,
    ListFileTokensRejected() => FailureKind.rejected,
    ListFileTokensForbidden() => FailureKind.forbidden,
    ListFileTokensRateLimited() => FailureKind.rateLimited,
    ListFileTokensServerError() => FailureKind.serverError,
    ListFileTokensUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListFileTokensNoConnection extends ListFileTokensException
    implements NoConnectionFailure {
  /// Creates a [ListFileTokensNoConnection].
  const ListFileTokensNoConnection();

  @override
  String toString() => 'ListFileTokensNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class ListFileTokensTimedOut extends ListFileTokensException
    implements TimedOutFailure {
  /// Creates a [ListFileTokensTimedOut].
  const ListFileTokensTimedOut();

  @override
  String toString() => 'ListFileTokensTimedOut()';
}

/// There is no such file, or no such bucket.
final class ListFileTokensNotFound extends ListFileTokensException
    implements NotFoundFailure {
  /// Creates a [ListFileTokensNotFound].
  const ListFileTokensNotFound();

  @override
  String toString() => 'ListFileTokensNotFound()';
}

/// The server refused the request as invalid, such as an expiry in the past
/// or an unknown query.
final class ListFileTokensRejected extends ListFileTokensException {
  /// Creates a [ListFileTokensRejected].
  const ListFileTokensRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'ListFileTokensRejected($message)';
}

/// The API key has no scope for this.
final class ListFileTokensForbidden extends ListFileTokensException
    implements ForbiddenFailure {
  /// Creates a [ListFileTokensForbidden].
  const ListFileTokensForbidden();

  @override
  String toString() => 'ListFileTokensForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class ListFileTokensRateLimited extends ListFileTokensException
    implements RateLimitedFailure {
  /// Creates a [ListFileTokensRateLimited].
  const ListFileTokensRateLimited();

  @override
  String toString() => 'ListFileTokensRateLimited()';
}

/// The server failed with a status of 500 or more.
final class ListFileTokensServerError extends ListFileTokensException
    implements ServerErrorFailure {
  /// Creates a [ListFileTokensServerError].
  const ListFileTokensServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ListFileTokensServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class ListFileTokensUnexpected extends ListFileTokensException
    implements UnexpectedFailure {
  /// Creates a [ListFileTokensUnexpected].
  const ListFileTokensUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListFileTokensUnexpected($error)';
}

/// What an error thrown by reading the tokens of a file means.
ListFileTokensException listFileTokensExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListFileTokensNoConnection(),
  AppwriteException(
    type: 'storage_file_not_found' || 'storage_bucket_not_found',
  ) =>
    const ListFileTokensNotFound(),
  AppwriteException(code: 401 || 403) => const ListFileTokensForbidden(),
  AppwriteException(code: 429) => const ListFileTokensRateLimited(),
  AppwriteException(code: 400, :final message) => ListFileTokensRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => ListFileTokensServerError(
    code,
  ),
  _ => ListFileTokensUnexpected(error, stackTrace),
};

/// The ways making a file token can fail.
sealed class CreateFileTokenException implements ClientFailure {
  const CreateFileTokenException();

  @override
  FailureKind get kind => switch (this) {
    CreateFileTokenNoConnection() => FailureKind.noConnection,
    CreateFileTokenTimedOut() => FailureKind.timedOut,
    CreateFileTokenNotFound() => FailureKind.notFound,
    CreateFileTokenRejected() => FailureKind.rejected,
    CreateFileTokenMalformed() => FailureKind.malformed,
    CreateFileTokenForbidden() => FailureKind.forbidden,
    CreateFileTokenRateLimited() => FailureKind.rateLimited,
    CreateFileTokenServerError() => FailureKind.serverError,
    CreateFileTokenUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateFileTokenNoConnection extends CreateFileTokenException
    implements NoConnectionFailure {
  /// Creates a [CreateFileTokenNoConnection].
  const CreateFileTokenNoConnection();

  @override
  String toString() => 'CreateFileTokenNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class CreateFileTokenTimedOut extends CreateFileTokenException
    implements TimedOutFailure {
  /// Creates a [CreateFileTokenTimedOut].
  const CreateFileTokenTimedOut();

  @override
  String toString() => 'CreateFileTokenTimedOut()';
}

/// There is no such file, or no such bucket.
final class CreateFileTokenNotFound extends CreateFileTokenException
    implements NotFoundFailure {
  /// Creates a [CreateFileTokenNotFound].
  const CreateFileTokenNotFound();

  @override
  String toString() => 'CreateFileTokenNotFound()';
}

/// The server refused the request as invalid, such as an expiry in the past
/// or an unknown query.
final class CreateFileTokenRejected extends CreateFileTokenException {
  /// Creates a [CreateFileTokenRejected].
  const CreateFileTokenRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'CreateFileTokenRejected($message)';
}

/// The server answered with a token that could not be read.
final class CreateFileTokenMalformed extends CreateFileTokenException
    implements MalformedFailure {
  /// Creates a [CreateFileTokenMalformed].
  const CreateFileTokenMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'CreateFileTokenMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class CreateFileTokenForbidden extends CreateFileTokenException
    implements ForbiddenFailure {
  /// Creates a [CreateFileTokenForbidden].
  const CreateFileTokenForbidden();

  @override
  String toString() => 'CreateFileTokenForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class CreateFileTokenRateLimited extends CreateFileTokenException
    implements RateLimitedFailure {
  /// Creates a [CreateFileTokenRateLimited].
  const CreateFileTokenRateLimited();

  @override
  String toString() => 'CreateFileTokenRateLimited()';
}

/// The server failed with a status of 500 or more.
final class CreateFileTokenServerError extends CreateFileTokenException
    implements ServerErrorFailure {
  /// Creates a [CreateFileTokenServerError].
  const CreateFileTokenServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'CreateFileTokenServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class CreateFileTokenUnexpected extends CreateFileTokenException
    implements UnexpectedFailure {
  /// Creates a [CreateFileTokenUnexpected].
  const CreateFileTokenUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateFileTokenUnexpected($error)';
}

/// What an error thrown by making a file token means.
CreateFileTokenException createFileTokenExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const CreateFileTokenNoConnection(),
  AppwriteException(
    type: 'storage_file_not_found' || 'storage_bucket_not_found',
  ) =>
    const CreateFileTokenNotFound(),
  AppwriteException(code: 401 || 403) => const CreateFileTokenForbidden(),
  AppwriteException(code: 429) => const CreateFileTokenRateLimited(),
  AppwriteException(code: 400, :final message) => CreateFileTokenRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => CreateFileTokenServerError(
    code,
  ),
  _ => CreateFileTokenUnexpected(error, stackTrace),
};

/// The ways changing a file token can fail.
sealed class UpdateFileTokenException implements ClientFailure {
  const UpdateFileTokenException();

  @override
  FailureKind get kind => switch (this) {
    UpdateFileTokenNoConnection() => FailureKind.noConnection,
    UpdateFileTokenTimedOut() => FailureKind.timedOut,
    UpdateFileTokenNotFound() => FailureKind.notFound,
    UpdateFileTokenRejected() => FailureKind.rejected,
    UpdateFileTokenMalformed() => FailureKind.malformed,
    UpdateFileTokenForbidden() => FailureKind.forbidden,
    UpdateFileTokenRateLimited() => FailureKind.rateLimited,
    UpdateFileTokenServerError() => FailureKind.serverError,
    UpdateFileTokenUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateFileTokenNoConnection extends UpdateFileTokenException
    implements NoConnectionFailure {
  /// Creates an [UpdateFileTokenNoConnection].
  const UpdateFileTokenNoConnection();

  @override
  String toString() => 'UpdateFileTokenNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class UpdateFileTokenTimedOut extends UpdateFileTokenException
    implements TimedOutFailure {
  /// Creates an [UpdateFileTokenTimedOut].
  const UpdateFileTokenTimedOut();

  @override
  String toString() => 'UpdateFileTokenTimedOut()';
}

/// There is no token with this id.
final class UpdateFileTokenNotFound extends UpdateFileTokenException
    implements NotFoundFailure {
  /// Creates an [UpdateFileTokenNotFound].
  const UpdateFileTokenNotFound();

  @override
  String toString() => 'UpdateFileTokenNotFound()';
}

/// The server refused the request as invalid, such as an expiry in the past
/// or an unknown query.
final class UpdateFileTokenRejected extends UpdateFileTokenException {
  /// Creates an [UpdateFileTokenRejected].
  const UpdateFileTokenRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'UpdateFileTokenRejected($message)';
}

/// The server answered with a token that could not be read.
final class UpdateFileTokenMalformed extends UpdateFileTokenException
    implements MalformedFailure {
  /// Creates an [UpdateFileTokenMalformed].
  const UpdateFileTokenMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateFileTokenMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class UpdateFileTokenForbidden extends UpdateFileTokenException
    implements ForbiddenFailure {
  /// Creates an [UpdateFileTokenForbidden].
  const UpdateFileTokenForbidden();

  @override
  String toString() => 'UpdateFileTokenForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class UpdateFileTokenRateLimited extends UpdateFileTokenException
    implements RateLimitedFailure {
  /// Creates an [UpdateFileTokenRateLimited].
  const UpdateFileTokenRateLimited();

  @override
  String toString() => 'UpdateFileTokenRateLimited()';
}

/// The server failed with a status of 500 or more.
final class UpdateFileTokenServerError extends UpdateFileTokenException
    implements ServerErrorFailure {
  /// Creates an [UpdateFileTokenServerError].
  const UpdateFileTokenServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateFileTokenServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class UpdateFileTokenUnexpected extends UpdateFileTokenException
    implements UnexpectedFailure {
  /// Creates an [UpdateFileTokenUnexpected].
  const UpdateFileTokenUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateFileTokenUnexpected($error)';
}

/// What an error thrown by changing a file token means.
UpdateFileTokenException updateFileTokenExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateFileTokenNoConnection(),
  AppwriteException(type: 'token_not_found') => const UpdateFileTokenNotFound(),
  AppwriteException(code: 401 || 403) => const UpdateFileTokenForbidden(),
  AppwriteException(code: 429) => const UpdateFileTokenRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateFileTokenRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => UpdateFileTokenServerError(
    code,
  ),
  _ => UpdateFileTokenUnexpected(error, stackTrace),
};

/// The ways deleting a file token can fail.
sealed class DeleteFileTokenException implements ClientFailure {
  const DeleteFileTokenException();

  @override
  FailureKind get kind => switch (this) {
    DeleteFileTokenNoConnection() => FailureKind.noConnection,
    DeleteFileTokenTimedOut() => FailureKind.timedOut,
    DeleteFileTokenNotFound() => FailureKind.notFound,
    DeleteFileTokenForbidden() => FailureKind.forbidden,
    DeleteFileTokenRateLimited() => FailureKind.rateLimited,
    DeleteFileTokenServerError() => FailureKind.serverError,
    DeleteFileTokenUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteFileTokenNoConnection extends DeleteFileTokenException
    implements NoConnectionFailure {
  /// Creates a [DeleteFileTokenNoConnection].
  const DeleteFileTokenNoConnection();

  @override
  String toString() => 'DeleteFileTokenNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class DeleteFileTokenTimedOut extends DeleteFileTokenException
    implements TimedOutFailure {
  /// Creates a [DeleteFileTokenTimedOut].
  const DeleteFileTokenTimedOut();

  @override
  String toString() => 'DeleteFileTokenTimedOut()';
}

/// There is no token with this id.
final class DeleteFileTokenNotFound extends DeleteFileTokenException
    implements NotFoundFailure {
  /// Creates a [DeleteFileTokenNotFound].
  const DeleteFileTokenNotFound();

  @override
  String toString() => 'DeleteFileTokenNotFound()';
}

/// The API key has no scope for this.
final class DeleteFileTokenForbidden extends DeleteFileTokenException
    implements ForbiddenFailure {
  /// Creates a [DeleteFileTokenForbidden].
  const DeleteFileTokenForbidden();

  @override
  String toString() => 'DeleteFileTokenForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class DeleteFileTokenRateLimited extends DeleteFileTokenException
    implements RateLimitedFailure {
  /// Creates a [DeleteFileTokenRateLimited].
  const DeleteFileTokenRateLimited();

  @override
  String toString() => 'DeleteFileTokenRateLimited()';
}

/// The server failed with a status of 500 or more.
final class DeleteFileTokenServerError extends DeleteFileTokenException
    implements ServerErrorFailure {
  /// Creates a [DeleteFileTokenServerError].
  const DeleteFileTokenServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteFileTokenServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class DeleteFileTokenUnexpected extends DeleteFileTokenException
    implements UnexpectedFailure {
  /// Creates a [DeleteFileTokenUnexpected].
  const DeleteFileTokenUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteFileTokenUnexpected($error)';
}

/// What an error thrown by deleting a file token means.
DeleteFileTokenException deleteFileTokenExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteFileTokenNoConnection(),
  AppwriteException(type: 'token_not_found') => const DeleteFileTokenNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteFileTokenForbidden(),
  AppwriteException(code: 429) => const DeleteFileTokenRateLimited(),
  AppwriteException(serverErrorCode: final code?) => DeleteFileTokenServerError(
    code,
  ),
  _ => DeleteFileTokenUnexpected(error, stackTrace),
};
