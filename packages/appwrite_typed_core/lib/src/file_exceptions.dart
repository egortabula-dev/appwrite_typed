import 'package:appwrite_typed_core/src/failures.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// The ways uploading a file can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class UploadFileException implements ClientFailure {
  const UploadFileException({this.fileId = const Option.none()});

  /// The id the file was being uploaded under, when uploading it again can
  /// help: the connection broke, the time ran out, the server failed or
  /// asked to wait.
  ///
  /// Upload the same file with this id, and what the server already has of
  /// it is not sent again, nor is the file stored twice.
  final Option<String> fileId;

  @override
  FailureKind get kind => switch (this) {
    UploadFileNoConnection() => FailureKind.noConnection,
    UploadFileTimedOut() => FailureKind.timedOut,
    UploadFileAlreadyExists() => FailureKind.alreadyExists,
    UploadFileTooLarge() => FailureKind.rejected,
    UploadFileExtensionNotAllowed() => FailureKind.rejected,
    UploadFileMalformedFile() => FailureKind.malformed,
    UploadFileForbidden() => FailureKind.forbidden,
    UploadFileRateLimited() => FailureKind.rateLimited,
    UploadFileRejected() => FailureKind.rejected,
    UploadFileServerError() => FailureKind.serverError,
    UploadFileUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UploadFileNoConnection extends UploadFileException
    implements NoConnectionFailure {
  /// Creates a [UploadFileNoConnection].
  const UploadFileNoConnection({super.fileId});

  @override
  String toString() => 'UploadFileNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UploadFileTimedOut extends UploadFileException
    implements TimedOutFailure {
  /// Creates a [UploadFileTimedOut].
  const UploadFileTimedOut({super.fileId});

  @override
  String toString() => 'UploadFileTimedOut()';
}

/// A file with this id already exists in the bucket.
final class UploadFileAlreadyExists extends UploadFileException
    implements AlreadyExistsFailure {
  /// Creates an [UploadFileAlreadyExists].
  const UploadFileAlreadyExists();

  @override
  String toString() => 'UploadFileAlreadyExists()';
}

/// The file is larger than the bucket allows.
final class UploadFileTooLarge extends UploadFileException {
  /// Creates an [UploadFileTooLarge].
  const UploadFileTooLarge(this.limit);

  /// The largest size the bucket accepts, in bytes, when it is known.
  final Option<int> limit;

  @override
  String toString() => 'UploadFileTooLarge($limit)';
}

/// The bucket does not accept files with this extension.
final class UploadFileExtensionNotAllowed extends UploadFileException {
  /// Creates an [UploadFileExtensionNotAllowed].
  const UploadFileExtensionNotAllowed(this.extension);

  /// The extension of the file, lower case and without the dot; empty when
  /// the file name has none.
  final String extension;

  @override
  String toString() => 'UploadFileExtensionNotAllowed($extension)';
}

/// The server answered, but the description of the file could not be read.
final class UploadFileMalformedFile extends UploadFileException
    implements MalformedFailure {
  /// Creates an [UploadFileMalformedFile].
  const UploadFileMalformedFile(this.failure);

  /// The file that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'UploadFileMalformedFile($failure)';
}

/// The current user is not allowed to do this.
final class UploadFileForbidden extends UploadFileException
    implements ForbiddenFailure {
  /// Creates an [UploadFileForbidden].
  const UploadFileForbidden();

  @override
  String toString() => 'UploadFileForbidden()';
}

/// Too many requests: try again later.
final class UploadFileRateLimited extends UploadFileException
    implements RateLimitedFailure {
  /// Creates an [UploadFileRateLimited].
  const UploadFileRateLimited({super.fileId});

  @override
  String toString() => 'UploadFileRateLimited()';
}

/// The server refused the request as invalid, or the file itself: it did not
/// arrive whole, or the antivirus of the server found something in it.
final class UploadFileRejected extends UploadFileException {
  /// Creates an [UploadFileRejected].
  const UploadFileRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'UploadFileRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UploadFileServerError extends UploadFileException
    implements ServerErrorFailure {
  /// Creates a [UploadFileServerError].
  const UploadFileServerError(this.statusCode, {super.fileId});

  @override
  final int statusCode;

  @override
  String toString() => 'UploadFileServerError(statusCode: $statusCode)';
}

/// Anything else.
final class UploadFileUnexpected extends UploadFileException
    implements UnexpectedFailure {
  /// Creates an [UploadFileUnexpected].
  const UploadFileUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UploadFileUnexpected($error)';
}

/// The ways reading the description of a file can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetFileException implements ClientFailure {
  const GetFileException();

  @override
  FailureKind get kind => switch (this) {
    GetFileNoConnection() => FailureKind.noConnection,
    GetFileTimedOut() => FailureKind.timedOut,
    GetFileNotFound() => FailureKind.notFound,
    GetFileMalformedFile() => FailureKind.malformed,
    GetFileForbidden() => FailureKind.forbidden,
    GetFileRateLimited() => FailureKind.rateLimited,
    GetFileServerError() => FailureKind.serverError,
    GetFileUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetFileNoConnection extends GetFileException
    implements NoConnectionFailure {
  /// Creates a [GetFileNoConnection].
  const GetFileNoConnection();

  @override
  String toString() => 'GetFileNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetFileTimedOut extends GetFileException
    implements TimedOutFailure {
  /// Creates a [GetFileTimedOut].
  const GetFileTimedOut();

  @override
  String toString() => 'GetFileTimedOut()';
}

/// There is no such file, or the current user is not allowed to see it: the
/// server answers the same in both cases.
final class GetFileNotFound extends GetFileException
    implements NotFoundFailure {
  /// Creates a [GetFileNotFound].
  const GetFileNotFound();

  @override
  String toString() => 'GetFileNotFound()';
}

/// The server answered, but the description of the file could not be read.
final class GetFileMalformedFile extends GetFileException
    implements MalformedFailure {
  /// Creates a [GetFileMalformedFile].
  const GetFileMalformedFile(this.failure);

  /// The file that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetFileMalformedFile($failure)';
}

/// The current user is not allowed to do this.
final class GetFileForbidden extends GetFileException
    implements ForbiddenFailure {
  /// Creates a [GetFileForbidden].
  const GetFileForbidden();

  @override
  String toString() => 'GetFileForbidden()';
}

/// Too many requests: try again later.
final class GetFileRateLimited extends GetFileException
    implements RateLimitedFailure {
  /// Creates a [GetFileRateLimited].
  const GetFileRateLimited();

  @override
  String toString() => 'GetFileRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetFileServerError extends GetFileException
    implements ServerErrorFailure {
  /// Creates a [GetFileServerError].
  const GetFileServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetFileServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetFileUnexpected extends GetFileException
    implements UnexpectedFailure {
  /// Creates a [GetFileUnexpected].
  const GetFileUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetFileUnexpected($error)';
}

/// The ways listing the files of a bucket can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class GetFilesException implements ClientFailure {
  const GetFilesException();

  @override
  FailureKind get kind => switch (this) {
    GetFilesNoConnection() => FailureKind.noConnection,
    GetFilesTimedOut() => FailureKind.timedOut,
    GetFilesForbidden() => FailureKind.forbidden,
    GetFilesRateLimited() => FailureKind.rateLimited,
    GetFilesRejected() => FailureKind.rejected,
    GetFilesServerError() => FailureKind.serverError,
    GetFilesUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetFilesNoConnection extends GetFilesException
    implements NoConnectionFailure {
  /// Creates a [GetFilesNoConnection].
  const GetFilesNoConnection();

  @override
  String toString() => 'GetFilesNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetFilesTimedOut extends GetFilesException
    implements TimedOutFailure {
  /// Creates a [GetFilesTimedOut].
  const GetFilesTimedOut();

  @override
  String toString() => 'GetFilesTimedOut()';
}

/// The current user is not allowed to do this.
final class GetFilesForbidden extends GetFilesException
    implements ForbiddenFailure {
  /// Creates a [GetFilesForbidden].
  const GetFilesForbidden();

  @override
  String toString() => 'GetFilesForbidden()';
}

/// Too many requests: try again later.
final class GetFilesRateLimited extends GetFilesException
    implements RateLimitedFailure {
  /// Creates a [GetFilesRateLimited].
  const GetFilesRateLimited();

  @override
  String toString() => 'GetFilesRateLimited()';
}

/// The server refused the request as invalid.
final class GetFilesRejected extends GetFilesException {
  /// Creates a [GetFilesRejected].
  const GetFilesRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetFilesRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetFilesServerError extends GetFilesException
    implements ServerErrorFailure {
  /// Creates a [GetFilesServerError].
  const GetFilesServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetFilesServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetFilesUnexpected extends GetFilesException
    implements UnexpectedFailure {
  /// Creates a [GetFilesUnexpected].
  const GetFilesUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetFilesUnexpected($error)';
}

/// The ways renaming a file or changing its permissions can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class UpdateFileException implements ClientFailure {
  const UpdateFileException();

  @override
  FailureKind get kind => switch (this) {
    UpdateFileNoConnection() => FailureKind.noConnection,
    UpdateFileTimedOut() => FailureKind.timedOut,
    UpdateFileNotFound() => FailureKind.notFound,
    UpdateFileNothingToUpdate() => FailureKind.rejected,
    UpdateFileMalformedFile() => FailureKind.malformed,
    UpdateFileForbidden() => FailureKind.forbidden,
    UpdateFileRateLimited() => FailureKind.rateLimited,
    UpdateFileRejected() => FailureKind.rejected,
    UpdateFileServerError() => FailureKind.serverError,
    UpdateFileUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UpdateFileNoConnection extends UpdateFileException
    implements NoConnectionFailure {
  /// Creates a [UpdateFileNoConnection].
  const UpdateFileNoConnection();

  @override
  String toString() => 'UpdateFileNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UpdateFileTimedOut extends UpdateFileException
    implements TimedOutFailure {
  /// Creates a [UpdateFileTimedOut].
  const UpdateFileTimedOut();

  @override
  String toString() => 'UpdateFileTimedOut()';
}

/// There is no such file, or the current user is not allowed to see it: the
/// server answers the same in both cases.
final class UpdateFileNotFound extends UpdateFileException
    implements NotFoundFailure {
  /// Creates an [UpdateFileNotFound].
  const UpdateFileNotFound();

  @override
  String toString() => 'UpdateFileNotFound()';
}

/// Neither a new name nor new permissions were given: there is nothing to
/// send.
final class UpdateFileNothingToUpdate extends UpdateFileException {
  /// Creates an [UpdateFileNothingToUpdate].
  const UpdateFileNothingToUpdate();

  @override
  String toString() => 'UpdateFileNothingToUpdate()';
}

/// The server answered, but the description of the file could not be read.
final class UpdateFileMalformedFile extends UpdateFileException
    implements MalformedFailure {
  /// Creates an [UpdateFileMalformedFile].
  const UpdateFileMalformedFile(this.failure);

  /// The file that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'UpdateFileMalformedFile($failure)';
}

/// The current user is not allowed to do this.
final class UpdateFileForbidden extends UpdateFileException
    implements ForbiddenFailure {
  /// Creates an [UpdateFileForbidden].
  const UpdateFileForbidden();

  @override
  String toString() => 'UpdateFileForbidden()';
}

/// Too many requests: try again later.
final class UpdateFileRateLimited extends UpdateFileException
    implements RateLimitedFailure {
  /// Creates an [UpdateFileRateLimited].
  const UpdateFileRateLimited();

  @override
  String toString() => 'UpdateFileRateLimited()';
}

/// The server refused the request as invalid.
final class UpdateFileRejected extends UpdateFileException {
  /// Creates an [UpdateFileRejected].
  const UpdateFileRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'UpdateFileRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UpdateFileServerError extends UpdateFileException
    implements ServerErrorFailure {
  /// Creates a [UpdateFileServerError].
  const UpdateFileServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'UpdateFileServerError(statusCode: $statusCode)';
}

/// Anything else.
final class UpdateFileUnexpected extends UpdateFileException
    implements UnexpectedFailure {
  /// Creates an [UpdateFileUnexpected].
  const UpdateFileUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'UpdateFileUnexpected($error)';
}

/// The ways deleting a file can fail.
///
/// `appwrite_typed` and `appwrite_typed_server` classify the errors of their
/// SDK into these.
sealed class DeleteFileException implements ClientFailure {
  const DeleteFileException();

  @override
  FailureKind get kind => switch (this) {
    DeleteFileNoConnection() => FailureKind.noConnection,
    DeleteFileTimedOut() => FailureKind.timedOut,
    DeleteFileNotFound() => FailureKind.notFound,
    DeleteFileForbidden() => FailureKind.forbidden,
    DeleteFileRateLimited() => FailureKind.rateLimited,
    DeleteFileServerError() => FailureKind.serverError,
    DeleteFileUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeleteFileNoConnection extends DeleteFileException
    implements NoConnectionFailure {
  /// Creates a [DeleteFileNoConnection].
  const DeleteFileNoConnection();

  @override
  String toString() => 'DeleteFileNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class DeleteFileTimedOut extends DeleteFileException
    implements TimedOutFailure {
  /// Creates a [DeleteFileTimedOut].
  const DeleteFileTimedOut();

  @override
  String toString() => 'DeleteFileTimedOut()';
}

/// There is no such file, or the current user is not allowed to see it: the
/// server answers the same in both cases.
final class DeleteFileNotFound extends DeleteFileException
    implements NotFoundFailure {
  /// Creates a [DeleteFileNotFound].
  const DeleteFileNotFound();

  @override
  String toString() => 'DeleteFileNotFound()';
}

/// The current user is not allowed to do this.
final class DeleteFileForbidden extends DeleteFileException
    implements ForbiddenFailure {
  /// Creates a [DeleteFileForbidden].
  const DeleteFileForbidden();

  @override
  String toString() => 'DeleteFileForbidden()';
}

/// Too many requests: try again later.
final class DeleteFileRateLimited extends DeleteFileException
    implements RateLimitedFailure {
  /// Creates a [DeleteFileRateLimited].
  const DeleteFileRateLimited();

  @override
  String toString() => 'DeleteFileRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class DeleteFileServerError extends DeleteFileException
    implements ServerErrorFailure {
  /// Creates a [DeleteFileServerError].
  const DeleteFileServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeleteFileServerError(statusCode: $statusCode)';
}

/// Anything else.
final class DeleteFileUnexpected extends DeleteFileException
    implements UnexpectedFailure {
  /// Creates a [DeleteFileUnexpected].
  const DeleteFileUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeleteFileUnexpected($error)';
}

/// The ways reading the content of a file can fail: downloading it, viewing
/// it or rendering its preview.
sealed class ReadFileException implements ClientFailure {
  const ReadFileException();

  @override
  FailureKind get kind => switch (this) {
    ReadFileNoConnection() => FailureKind.noConnection,
    ReadFileTimedOut() => FailureKind.timedOut,
    ReadFileNotFound() => FailureKind.notFound,
    ReadFileForbidden() => FailureKind.forbidden,
    ReadFileRateLimited() => FailureKind.rateLimited,
    ReadFileRejected() => FailureKind.rejected,
    ReadFileServerError() => FailureKind.serverError,
    ReadFileUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class ReadFileNoConnection extends ReadFileException
    implements NoConnectionFailure {
  /// Creates a [ReadFileNoConnection].
  const ReadFileNoConnection();

  @override
  String toString() => 'ReadFileNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class ReadFileTimedOut extends ReadFileException
    implements TimedOutFailure {
  /// Creates a [ReadFileTimedOut].
  const ReadFileTimedOut();

  @override
  String toString() => 'ReadFileTimedOut()';
}

/// There is no such file, or the current user is not allowed to see it: the
/// server answers the same in both cases.
final class ReadFileNotFound extends ReadFileException
    implements NotFoundFailure {
  /// Creates a [ReadFileNotFound].
  const ReadFileNotFound();

  @override
  String toString() => 'ReadFileNotFound()';
}

/// The current user is not allowed to do this.
final class ReadFileForbidden extends ReadFileException
    implements ForbiddenFailure {
  /// Creates a [ReadFileForbidden].
  const ReadFileForbidden();

  @override
  String toString() => 'ReadFileForbidden()';
}

/// Too many requests: try again later.
final class ReadFileRateLimited extends ReadFileException
    implements RateLimitedFailure {
  /// Creates a [ReadFileRateLimited].
  const ReadFileRateLimited();

  @override
  String toString() => 'ReadFileRateLimited()';
}

/// The server refused the request as invalid, or does not make previews of the
/// files of the bucket: transformations are turned off in its settings.
final class ReadFileRejected extends ReadFileException {
  /// Creates a [ReadFileRejected].
  const ReadFileRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'ReadFileRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class ReadFileServerError extends ReadFileException
    implements ServerErrorFailure {
  /// Creates a [ReadFileServerError].
  const ReadFileServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'ReadFileServerError(statusCode: $statusCode)';
}

/// Anything else.
final class ReadFileUnexpected extends ReadFileException
    implements UnexpectedFailure {
  /// Creates a [ReadFileUnexpected].
  const ReadFileUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ReadFileUnexpected($error)';
}
