import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';

/// The ways reading a bucket can fail.
sealed class GetBucketException implements ClientFailure {
  const GetBucketException();

  @override
  FailureKind get kind => switch (this) {
    GetBucketNoConnection() => FailureKind.noConnection,
    GetBucketTimedOut() => FailureKind.timedOut,
    GetBucketNotFound() => FailureKind.notFound,
    GetBucketMalformed() => FailureKind.malformed,
    GetBucketForbidden() => FailureKind.forbidden,
    GetBucketRateLimited() => FailureKind.rateLimited,
    GetBucketServerError() => FailureKind.serverError,
    GetBucketUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetBucketNoConnection extends GetBucketException
    implements NoConnectionFailure {
  /// Creates a [GetBucketNoConnection].
  const GetBucketNoConnection();

  @override
  String toString() => 'GetBucketNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class GetBucketTimedOut extends GetBucketException
    implements TimedOutFailure {
  /// Creates a [GetBucketTimedOut].
  const GetBucketTimedOut();

  @override
  String toString() => 'GetBucketTimedOut()';
}

/// There is no bucket with this id.
final class GetBucketNotFound extends GetBucketException
    implements NotFoundFailure {
  /// Creates a [GetBucketNotFound].
  const GetBucketNotFound();

  @override
  String toString() => 'GetBucketNotFound()';
}

/// The server answered with a bucket that could not be read.
final class GetBucketMalformed extends GetBucketException
    implements MalformedFailure {
  /// Creates a [GetBucketMalformed].
  const GetBucketMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetBucketMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class GetBucketForbidden extends GetBucketException
    implements ForbiddenFailure {
  /// Creates a [GetBucketForbidden].
  const GetBucketForbidden();

  @override
  String toString() => 'GetBucketForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class GetBucketRateLimited extends GetBucketException
    implements RateLimitedFailure {
  /// Creates a [GetBucketRateLimited].
  const GetBucketRateLimited();

  @override
  String toString() => 'GetBucketRateLimited()';
}

/// The server failed with a status of 500 or more.
final class GetBucketServerError extends GetBucketException
    implements ServerErrorFailure {
  /// Creates a [GetBucketServerError].
  const GetBucketServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetBucketServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class GetBucketUnexpected extends GetBucketException
    implements UnexpectedFailure {
  /// Creates a [GetBucketUnexpected].
  const GetBucketUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetBucketUnexpected($error)';
}

/// What an error thrown by reading a bucket means.
GetBucketException getBucketExceptionOf(Object error, StackTrace stackTrace) =>
    switch (error) {
      _ when isNoConnection(error) => const GetBucketNoConnection(),
      AppwriteException(type: 'storage_bucket_not_found') =>
        const GetBucketNotFound(),
      AppwriteException(code: 401 || 403) => const GetBucketForbidden(),
      AppwriteException(code: 429) => const GetBucketRateLimited(),
      AppwriteException(serverErrorCode: final code?) => GetBucketServerError(
        code,
      ),
      _ => GetBucketUnexpected(error, stackTrace),
    };

/// The ways reading a page of buckets can fail.
sealed class ListBucketsException implements ClientFailure {
  const ListBucketsException();

  @override
  FailureKind get kind => switch (this) {
    ListBucketsNoConnection() => FailureKind.noConnection,
    ListBucketsTimedOut() => FailureKind.timedOut,
    ListBucketsRejected() => FailureKind.rejected,
    ListBucketsForbidden() => FailureKind.forbidden,
    ListBucketsRateLimited() => FailureKind.rateLimited,
    ListBucketsServerError() => FailureKind.serverError,
    ListBucketsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListBucketsNoConnection extends ListBucketsException
    implements NoConnectionFailure {
  /// Creates a [ListBucketsNoConnection].
  const ListBucketsNoConnection();

  @override
  String toString() => 'ListBucketsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class ListBucketsTimedOut extends ListBucketsException
    implements TimedOutFailure {
  /// Creates a [ListBucketsTimedOut].
  const ListBucketsTimedOut();

  @override
  String toString() => 'ListBucketsTimedOut()';
}

/// The server refused the request as invalid, such as a setting out of its
/// range or an unknown query.
final class ListBucketsRejected extends ListBucketsException {
  /// Creates a [ListBucketsRejected].
  const ListBucketsRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'ListBucketsRejected($message)';
}

/// The API key has no scope for this.
final class ListBucketsForbidden extends ListBucketsException
    implements ForbiddenFailure {
  /// Creates a [ListBucketsForbidden].
  const ListBucketsForbidden();

  @override
  String toString() => 'ListBucketsForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class ListBucketsRateLimited extends ListBucketsException
    implements RateLimitedFailure {
  /// Creates a [ListBucketsRateLimited].
  const ListBucketsRateLimited();

  @override
  String toString() => 'ListBucketsRateLimited()';
}

/// The server failed with a status of 500 or more.
final class ListBucketsServerError extends ListBucketsException
    implements ServerErrorFailure {
  /// Creates a [ListBucketsServerError].
  const ListBucketsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ListBucketsServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class ListBucketsUnexpected extends ListBucketsException
    implements UnexpectedFailure {
  /// Creates a [ListBucketsUnexpected].
  const ListBucketsUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListBucketsUnexpected($error)';
}

/// What an error thrown by reading a page of buckets means.
ListBucketsException listBucketsExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListBucketsNoConnection(),
  AppwriteException(code: 401 || 403) => const ListBucketsForbidden(),
  AppwriteException(code: 429) => const ListBucketsRateLimited(),
  AppwriteException(code: 400, :final message) => ListBucketsRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => ListBucketsServerError(
    code,
  ),
  _ => ListBucketsUnexpected(error, stackTrace),
};

/// The ways creating a bucket can fail.
sealed class CreateBucketException implements ClientFailure {
  const CreateBucketException();

  @override
  FailureKind get kind => switch (this) {
    CreateBucketNoConnection() => FailureKind.noConnection,
    CreateBucketTimedOut() => FailureKind.timedOut,
    CreateBucketAlreadyExists() => FailureKind.alreadyExists,
    CreateBucketRejected() => FailureKind.rejected,
    CreateBucketMalformed() => FailureKind.malformed,
    CreateBucketForbidden() => FailureKind.forbidden,
    CreateBucketRateLimited() => FailureKind.rateLimited,
    CreateBucketServerError() => FailureKind.serverError,
    CreateBucketUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class CreateBucketNoConnection extends CreateBucketException
    implements NoConnectionFailure {
  /// Creates a [CreateBucketNoConnection].
  const CreateBucketNoConnection();

  @override
  String toString() => 'CreateBucketNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class CreateBucketTimedOut extends CreateBucketException
    implements TimedOutFailure {
  /// Creates a [CreateBucketTimedOut].
  const CreateBucketTimedOut();

  @override
  String toString() => 'CreateBucketTimedOut()';
}

/// A bucket with this id already exists.
final class CreateBucketAlreadyExists extends CreateBucketException
    implements AlreadyExistsFailure {
  /// Creates a [CreateBucketAlreadyExists].
  const CreateBucketAlreadyExists();

  @override
  String toString() => 'CreateBucketAlreadyExists()';
}

/// The server refused the request as invalid, such as a setting out of its
/// range or an unknown query.
final class CreateBucketRejected extends CreateBucketException {
  /// Creates a [CreateBucketRejected].
  const CreateBucketRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'CreateBucketRejected($message)';
}

/// The server answered with a bucket that could not be read.
final class CreateBucketMalformed extends CreateBucketException
    implements MalformedFailure {
  /// Creates a [CreateBucketMalformed].
  const CreateBucketMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'CreateBucketMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class CreateBucketForbidden extends CreateBucketException
    implements ForbiddenFailure {
  /// Creates a [CreateBucketForbidden].
  const CreateBucketForbidden();

  @override
  String toString() => 'CreateBucketForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class CreateBucketRateLimited extends CreateBucketException
    implements RateLimitedFailure {
  /// Creates a [CreateBucketRateLimited].
  const CreateBucketRateLimited();

  @override
  String toString() => 'CreateBucketRateLimited()';
}

/// The server failed with a status of 500 or more.
final class CreateBucketServerError extends CreateBucketException
    implements ServerErrorFailure {
  /// Creates a [CreateBucketServerError].
  const CreateBucketServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'CreateBucketServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class CreateBucketUnexpected extends CreateBucketException
    implements UnexpectedFailure {
  /// Creates a [CreateBucketUnexpected].
  const CreateBucketUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'CreateBucketUnexpected($error)';
}

/// What an error thrown by creating a bucket means.
CreateBucketException createBucketExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const CreateBucketNoConnection(),
  AppwriteException(type: 'storage_bucket_already_exists') =>
    const CreateBucketAlreadyExists(),
  AppwriteException(code: 401 || 403) => const CreateBucketForbidden(),
  AppwriteException(code: 429) => const CreateBucketRateLimited(),
  AppwriteException(code: 400, :final message) => CreateBucketRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => CreateBucketServerError(
    code,
  ),
  _ => CreateBucketUnexpected(error, stackTrace),
};

/// The ways changing a bucket can fail.
sealed class UpdateBucketException implements ClientFailure {
  const UpdateBucketException();

  @override
  FailureKind get kind => switch (this) {
    UpdateBucketNoConnection() => FailureKind.noConnection,
    UpdateBucketTimedOut() => FailureKind.timedOut,
    UpdateBucketNotFound() => FailureKind.notFound,
    UpdateBucketRejected() => FailureKind.rejected,
    UpdateBucketMalformed() => FailureKind.malformed,
    UpdateBucketForbidden() => FailureKind.forbidden,
    UpdateBucketRateLimited() => FailureKind.rateLimited,
    UpdateBucketServerError() => FailureKind.serverError,
    UpdateBucketUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateBucketNoConnection extends UpdateBucketException
    implements NoConnectionFailure {
  /// Creates an [UpdateBucketNoConnection].
  const UpdateBucketNoConnection();

  @override
  String toString() => 'UpdateBucketNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class UpdateBucketTimedOut extends UpdateBucketException
    implements TimedOutFailure {
  /// Creates an [UpdateBucketTimedOut].
  const UpdateBucketTimedOut();

  @override
  String toString() => 'UpdateBucketTimedOut()';
}

/// There is no bucket with this id.
final class UpdateBucketNotFound extends UpdateBucketException
    implements NotFoundFailure {
  /// Creates an [UpdateBucketNotFound].
  const UpdateBucketNotFound();

  @override
  String toString() => 'UpdateBucketNotFound()';
}

/// The server refused the request as invalid, such as a setting out of its
/// range or an unknown query.
final class UpdateBucketRejected extends UpdateBucketException {
  /// Creates an [UpdateBucketRejected].
  const UpdateBucketRejected(this.message);

  /// What the server said, when it said something.
  final Option<String> message;

  @override
  String toString() => 'UpdateBucketRejected($message)';
}

/// The server answered with a bucket that could not be read.
final class UpdateBucketMalformed extends UpdateBucketException
    implements MalformedFailure {
  /// Creates an [UpdateBucketMalformed].
  const UpdateBucketMalformed(this.failure);

  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateBucketMalformed(itemId: ${failure.itemId})';
}

/// The API key has no scope for this.
final class UpdateBucketForbidden extends UpdateBucketException
    implements ForbiddenFailure {
  /// Creates an [UpdateBucketForbidden].
  const UpdateBucketForbidden();

  @override
  String toString() => 'UpdateBucketForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class UpdateBucketRateLimited extends UpdateBucketException
    implements RateLimitedFailure {
  /// Creates an [UpdateBucketRateLimited].
  const UpdateBucketRateLimited();

  @override
  String toString() => 'UpdateBucketRateLimited()';
}

/// The server failed with a status of 500 or more.
final class UpdateBucketServerError extends UpdateBucketException
    implements ServerErrorFailure {
  /// Creates an [UpdateBucketServerError].
  const UpdateBucketServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateBucketServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class UpdateBucketUnexpected extends UpdateBucketException
    implements UnexpectedFailure {
  /// Creates an [UpdateBucketUnexpected].
  const UpdateBucketUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateBucketUnexpected($error)';
}

/// What an error thrown by changing a bucket means.
UpdateBucketException updateBucketExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateBucketNoConnection(),
  AppwriteException(type: 'storage_bucket_not_found') =>
    const UpdateBucketNotFound(),
  AppwriteException(code: 401 || 403) => const UpdateBucketForbidden(),
  AppwriteException(code: 429) => const UpdateBucketRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateBucketRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => UpdateBucketServerError(
    code,
  ),
  _ => UpdateBucketUnexpected(error, stackTrace),
};

/// The ways deleting a bucket can fail.
sealed class DeleteBucketException implements ClientFailure {
  const DeleteBucketException();

  @override
  FailureKind get kind => switch (this) {
    DeleteBucketNoConnection() => FailureKind.noConnection,
    DeleteBucketTimedOut() => FailureKind.timedOut,
    DeleteBucketNotFound() => FailureKind.notFound,
    DeleteBucketForbidden() => FailureKind.forbidden,
    DeleteBucketRateLimited() => FailureKind.rateLimited,
    DeleteBucketServerError() => FailureKind.serverError,
    DeleteBucketUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteBucketNoConnection extends DeleteBucketException
    implements NoConnectionFailure {
  /// Creates a [DeleteBucketNoConnection].
  const DeleteBucketNoConnection();

  @override
  String toString() => 'DeleteBucketNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server.
final class DeleteBucketTimedOut extends DeleteBucketException
    implements TimedOutFailure {
  /// Creates a [DeleteBucketTimedOut].
  const DeleteBucketTimedOut();

  @override
  String toString() => 'DeleteBucketTimedOut()';
}

/// There is no bucket with this id.
final class DeleteBucketNotFound extends DeleteBucketException
    implements NotFoundFailure {
  /// Creates a [DeleteBucketNotFound].
  const DeleteBucketNotFound();

  @override
  String toString() => 'DeleteBucketNotFound()';
}

/// The API key has no scope for this.
final class DeleteBucketForbidden extends DeleteBucketException
    implements ForbiddenFailure {
  /// Creates a [DeleteBucketForbidden].
  const DeleteBucketForbidden();

  @override
  String toString() => 'DeleteBucketForbidden()';
}

/// Too many requests: the server asks to wait before the next one.
final class DeleteBucketRateLimited extends DeleteBucketException
    implements RateLimitedFailure {
  /// Creates a [DeleteBucketRateLimited].
  const DeleteBucketRateLimited();

  @override
  String toString() => 'DeleteBucketRateLimited()';
}

/// The server failed with a status of 500 or more.
final class DeleteBucketServerError extends DeleteBucketException
    implements ServerErrorFailure {
  /// Creates a [DeleteBucketServerError].
  const DeleteBucketServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteBucketServerError(statusCode: $statusCode)';
}

/// An error no other variant describes.
final class DeleteBucketUnexpected extends DeleteBucketException
    implements UnexpectedFailure {
  /// Creates a [DeleteBucketUnexpected].
  const DeleteBucketUnexpected(this.error, this.stackTrace);

  @override
  final Object error;

  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteBucketUnexpected($error)';
}

/// What an error thrown by deleting a bucket means.
DeleteBucketException deleteBucketExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteBucketNoConnection(),
  AppwriteException(type: 'storage_bucket_not_found') =>
    const DeleteBucketNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteBucketForbidden(),
  AppwriteException(code: 429) => const DeleteBucketRateLimited(),
  AppwriteException(serverErrorCode: final code?) => DeleteBucketServerError(
    code,
  ),
  _ => DeleteBucketUnexpected(error, stackTrace),
};
