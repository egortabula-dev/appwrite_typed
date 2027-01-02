import 'package:appwrite_typed_core/src/failures.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// The ways reading a document of a VectorsDB collection can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetVectorException implements ClientFailure {
  const GetVectorException();

  @override
  FailureKind get kind => switch (this) {
    GetVectorNoConnection() => FailureKind.noConnection,
    GetVectorTimedOut() => FailureKind.timedOut,
    GetVectorNotFound() => FailureKind.notFound,
    GetVectorForbidden() => FailureKind.forbidden,
    GetVectorRateLimited() => FailureKind.rateLimited,
    GetVectorServerError() => FailureKind.serverError,
    GetVectorMalformed() => FailureKind.malformed,
    GetVectorUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetVectorNoConnection extends GetVectorException
    implements NoConnectionFailure {
  /// Creates a [GetVectorNoConnection].
  const GetVectorNoConnection();

  @override
  String toString() => 'GetVectorNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetVectorTimedOut extends GetVectorException
    implements TimedOutFailure {
  /// Creates a [GetVectorTimedOut].
  const GetVectorTimedOut();

  @override
  String toString() => 'GetVectorTimedOut()';
}

/// There is no document with this id in the collection.
final class GetVectorNotFound extends GetVectorException
    implements NotFoundFailure {
  /// Creates a [GetVectorNotFound].
  const GetVectorNotFound();

  @override
  String toString() => 'GetVectorNotFound()';
}

/// The current user is not allowed to do this.
final class GetVectorForbidden extends GetVectorException
    implements ForbiddenFailure {
  /// Creates a [GetVectorForbidden].
  const GetVectorForbidden();

  @override
  String toString() => 'GetVectorForbidden()';
}

/// Too many requests: try again later.
final class GetVectorRateLimited extends GetVectorException
    implements RateLimitedFailure {
  /// Creates a [GetVectorRateLimited].
  const GetVectorRateLimited();

  @override
  String toString() => 'GetVectorRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetVectorServerError extends GetVectorException
    implements ServerErrorFailure {
  /// Creates a [GetVectorServerError].
  const GetVectorServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetVectorServerError(statusCode: $statusCode)';
}

/// The server answered, but the document could not be read: its metadata
/// does not decode as the model of the collection.
final class GetVectorMalformed extends GetVectorException
    implements MalformedFailure {
  /// Creates a [GetVectorMalformed].
  const GetVectorMalformed(this.failure);

  /// The document that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetVectorMalformed($failure)';
}

/// Nothing this operation knows about.
final class GetVectorUnexpected extends GetVectorException
    implements UnexpectedFailure {
  /// Creates a [GetVectorUnexpected].
  const GetVectorUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetVectorUnexpected($error)';
}

/// The ways reading a page of documents of a VectorsDB collection, or the ones nearest to a vector can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class ListVectorsException implements ClientFailure {
  const ListVectorsException();

  @override
  FailureKind get kind => switch (this) {
    ListVectorsNoConnection() => FailureKind.noConnection,
    ListVectorsTimedOut() => FailureKind.timedOut,
    ListVectorsInvalidEmbedding() => FailureKind.rejected,
    ListVectorsForbidden() => FailureKind.forbidden,
    ListVectorsRateLimited() => FailureKind.rateLimited,
    ListVectorsRejected() => FailureKind.rejected,
    ListVectorsServerError() => FailureKind.serverError,
    ListVectorsUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ListVectorsNoConnection extends ListVectorsException
    implements NoConnectionFailure {
  /// Creates a [ListVectorsNoConnection].
  const ListVectorsNoConnection();

  @override
  String toString() => 'ListVectorsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ListVectorsTimedOut extends ListVectorsException
    implements TimedOutFailure {
  /// Creates a [ListVectorsTimedOut].
  const ListVectorsTimedOut();

  @override
  String toString() => 'ListVectorsTimedOut()';
}

/// The vector does not fit the collection: it has a different number of
/// values than the dimension of the collection, or a value that is not a
/// finite number. Nothing was sent.
final class ListVectorsInvalidEmbedding extends ListVectorsException {
  /// Creates a [ListVectorsInvalidEmbedding].
  const ListVectorsInvalidEmbedding(this.problem);

  /// What is wrong with it.
  final String problem;

  @override
  String toString() => 'ListVectorsInvalidEmbedding($problem)';
}

/// The current user is not allowed to do this.
final class ListVectorsForbidden extends ListVectorsException
    implements ForbiddenFailure {
  /// Creates a [ListVectorsForbidden].
  const ListVectorsForbidden();

  @override
  String toString() => 'ListVectorsForbidden()';
}

/// Too many requests: try again later.
final class ListVectorsRateLimited extends ListVectorsException
    implements RateLimitedFailure {
  /// Creates a [ListVectorsRateLimited].
  const ListVectorsRateLimited();

  @override
  String toString() => 'ListVectorsRateLimited()';
}

/// The server refused the request as invalid: a filter it does not take,
/// or metadata the collection does not accept.
final class ListVectorsRejected extends ListVectorsException {
  /// Creates a [ListVectorsRejected].
  const ListVectorsRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'ListVectorsRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class ListVectorsServerError extends ListVectorsException
    implements ServerErrorFailure {
  /// Creates a [ListVectorsServerError].
  const ListVectorsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ListVectorsServerError(statusCode: $statusCode)';
}

/// Nothing this operation knows about.
final class ListVectorsUnexpected extends ListVectorsException
    implements UnexpectedFailure {
  /// Creates a [ListVectorsUnexpected].
  const ListVectorsUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ListVectorsUnexpected($error)';
}

/// The ways creating, changing or replacing a document of a VectorsDB collection can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class WriteVectorException implements ClientFailure {
  const WriteVectorException();

  @override
  FailureKind get kind => switch (this) {
    WriteVectorNoConnection() => FailureKind.noConnection,
    WriteVectorTimedOut() => FailureKind.timedOut,
    WriteVectorNotFound() => FailureKind.notFound,
    WriteVectorAlreadyExists() => FailureKind.alreadyExists,
    WriteVectorInvalidEmbedding() => FailureKind.rejected,
    WriteVectorTooMany() => FailureKind.rejected,
    WriteVectorForbidden() => FailureKind.forbidden,
    WriteVectorRateLimited() => FailureKind.rateLimited,
    WriteVectorRejected() => FailureKind.rejected,
    WriteVectorServerError() => FailureKind.serverError,
    WriteVectorMalformed() => FailureKind.malformed,
    WriteVectorUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class WriteVectorNoConnection extends WriteVectorException
    implements NoConnectionFailure {
  /// Creates a [WriteVectorNoConnection].
  const WriteVectorNoConnection();

  @override
  String toString() => 'WriteVectorNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class WriteVectorTimedOut extends WriteVectorException
    implements TimedOutFailure {
  /// Creates a [WriteVectorTimedOut].
  const WriteVectorTimedOut();

  @override
  String toString() => 'WriteVectorTimedOut()';
}

/// There is no document with this id in the collection: an update needs
/// one.
final class WriteVectorNotFound extends WriteVectorException
    implements NotFoundFailure {
  /// Creates a [WriteVectorNotFound].
  const WriteVectorNotFound();

  @override
  String toString() => 'WriteVectorNotFound()';
}

/// A document with this id already exists in the collection: a creation
/// needs a new id.
final class WriteVectorAlreadyExists extends WriteVectorException
    implements AlreadyExistsFailure {
  /// Creates a [WriteVectorAlreadyExists].
  const WriteVectorAlreadyExists();

  @override
  String toString() => 'WriteVectorAlreadyExists()';
}

/// The vector does not fit the collection: it has a different number of
/// values than the dimension of the collection, or a value that is not a
/// finite number. Nothing was sent.
final class WriteVectorInvalidEmbedding extends WriteVectorException {
  /// Creates a [WriteVectorInvalidEmbedding].
  const WriteVectorInvalidEmbedding(this.problem);

  /// What is wrong with it.
  final String problem;

  @override
  String toString() => 'WriteVectorInvalidEmbedding($problem)';
}

/// A call that writes many documents at once was given more than one
/// request takes: `_APP_LIMIT_DATABASE_BATCH` of the server, 100 unless it
/// is changed. Nothing was sent: split the documents into smaller calls.
final class WriteVectorTooMany extends WriteVectorException {
  /// Creates a [WriteVectorTooMany].
  const WriteVectorTooMany(this.count, this.limit);

  /// How many documents the call was given.
  final int count;

  /// How many one call takes.
  final int limit;

  @override
  String toString() => 'WriteVectorTooMany($count, limit: $limit)';
}

/// The current user is not allowed to do this.
final class WriteVectorForbidden extends WriteVectorException
    implements ForbiddenFailure {
  /// Creates a [WriteVectorForbidden].
  const WriteVectorForbidden();

  @override
  String toString() => 'WriteVectorForbidden()';
}

/// Too many requests: try again later.
final class WriteVectorRateLimited extends WriteVectorException
    implements RateLimitedFailure {
  /// Creates a [WriteVectorRateLimited].
  const WriteVectorRateLimited();

  @override
  String toString() => 'WriteVectorRateLimited()';
}

/// The server refused the request as invalid: a filter it does not take,
/// or metadata the collection does not accept.
final class WriteVectorRejected extends WriteVectorException {
  /// Creates a [WriteVectorRejected].
  const WriteVectorRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'WriteVectorRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class WriteVectorServerError extends WriteVectorException
    implements ServerErrorFailure {
  /// Creates a [WriteVectorServerError].
  const WriteVectorServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'WriteVectorServerError(statusCode: $statusCode)';
}

/// The server answered, but the document could not be read: its metadata
/// does not decode as the model of the collection.
final class WriteVectorMalformed extends WriteVectorException
    implements MalformedFailure {
  /// Creates a [WriteVectorMalformed].
  const WriteVectorMalformed(this.failure);

  /// The document that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'WriteVectorMalformed($failure)';
}

/// Nothing this operation knows about.
final class WriteVectorUnexpected extends WriteVectorException
    implements UnexpectedFailure {
  /// Creates a [WriteVectorUnexpected].
  const WriteVectorUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'WriteVectorUnexpected($error)';
}

/// The ways deleting a document of a VectorsDB collection can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class DeleteVectorException implements ClientFailure {
  const DeleteVectorException();

  @override
  FailureKind get kind => switch (this) {
    DeleteVectorNoConnection() => FailureKind.noConnection,
    DeleteVectorTimedOut() => FailureKind.timedOut,
    DeleteVectorNotFound() => FailureKind.notFound,
    DeleteVectorForbidden() => FailureKind.forbidden,
    DeleteVectorRateLimited() => FailureKind.rateLimited,
    DeleteVectorRejected() => FailureKind.rejected,
    DeleteVectorServerError() => FailureKind.serverError,
    DeleteVectorUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteVectorNoConnection extends DeleteVectorException
    implements NoConnectionFailure {
  /// Creates a [DeleteVectorNoConnection].
  const DeleteVectorNoConnection();

  @override
  String toString() => 'DeleteVectorNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class DeleteVectorTimedOut extends DeleteVectorException
    implements TimedOutFailure {
  /// Creates a [DeleteVectorTimedOut].
  const DeleteVectorTimedOut();

  @override
  String toString() => 'DeleteVectorTimedOut()';
}

/// There is no document with this id in the collection.
final class DeleteVectorNotFound extends DeleteVectorException
    implements NotFoundFailure {
  /// Creates a [DeleteVectorNotFound].
  const DeleteVectorNotFound();

  @override
  String toString() => 'DeleteVectorNotFound()';
}

/// The current user is not allowed to do this.
final class DeleteVectorForbidden extends DeleteVectorException
    implements ForbiddenFailure {
  /// Creates a [DeleteVectorForbidden].
  const DeleteVectorForbidden();

  @override
  String toString() => 'DeleteVectorForbidden()';
}

/// Too many requests: try again later.
final class DeleteVectorRateLimited extends DeleteVectorException
    implements RateLimitedFailure {
  /// Creates a [DeleteVectorRateLimited].
  const DeleteVectorRateLimited();

  @override
  String toString() => 'DeleteVectorRateLimited()';
}

/// The server refused the request as invalid: a filter it does not take.
final class DeleteVectorRejected extends DeleteVectorException {
  /// Creates a [DeleteVectorRejected].
  const DeleteVectorRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'DeleteVectorRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class DeleteVectorServerError extends DeleteVectorException
    implements ServerErrorFailure {
  /// Creates a [DeleteVectorServerError].
  const DeleteVectorServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteVectorServerError(statusCode: $statusCode)';
}

/// Nothing this operation knows about.
final class DeleteVectorUnexpected extends DeleteVectorException
    implements UnexpectedFailure {
  /// Creates a [DeleteVectorUnexpected].
  const DeleteVectorUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteVectorUnexpected($error)';
}
