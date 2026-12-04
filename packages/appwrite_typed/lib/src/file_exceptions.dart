import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed/src/failures.dart';
import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// The ways uploading a file can fail.
sealed class UploadFileException implements Exception {
  const UploadFileException();

  /// Classifies an error thrown by the SDK call.
  static UploadFileException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const UploadFileNoConnection(),
        AppwriteException(type: 'storage_file_already_exists') =>
          const UploadFileAlreadyExists(),
        AppwriteException(type: 'storage_invalid_file_size') =>
          const UploadFileTooLarge(Option.none()),
        AppwriteException(type: 'storage_file_type_unsupported') =>
          const UploadFileExtensionNotAllowed(''),
        // A 403 that is about the file, not about the user.
        AppwriteException(type: 'storage_invalid_file', :final message) =>
          UploadFileRejected(Option.fromNullable(message)),
        AppwriteException(code: 401 || 403) => const UploadFileForbidden(),
        AppwriteException(code: 429) => const UploadFileRateLimited(),
        AppwriteException(code: 400, :final message) => UploadFileRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) =>
          UploadFileServerError(code),
        _ => UploadFileUnexpected(error, stackTrace),
      };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UploadFileNoConnection extends UploadFileException
    implements NoConnectionFailure {
  /// Creates a [UploadFileNoConnection].
  const UploadFileNoConnection();

  @override
  String toString() => 'UploadFileNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class UploadFileTimedOut extends UploadFileException
    implements TimedOutFailure {
  /// Creates a [UploadFileTimedOut].
  const UploadFileTimedOut();

  @override
  String toString() => 'UploadFileTimedOut()';
}

/// A file with this id already exists in the bucket.
final class UploadFileAlreadyExists extends UploadFileException {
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
  const UploadFileRateLimited();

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
  const UploadFileServerError(this.statusCode);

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
sealed class GetFileException implements Exception {
  const GetFileException();

  /// Classifies an error thrown by the SDK call.
  static GetFileException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const GetFileNoConnection(),
        AppwriteException(type: 'storage_file_not_found') =>
          const GetFileNotFound(),
        AppwriteException(code: 401 || 403) => const GetFileForbidden(),
        AppwriteException(code: 429) => const GetFileRateLimited(),
        AppwriteException(serverErrorCode: final code?) => GetFileServerError(
          code,
        ),
        _ => GetFileUnexpected(error, stackTrace),
      };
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
final class GetFileNotFound extends GetFileException {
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
sealed class GetFilesException implements Exception {
  const GetFilesException();

  /// Classifies an error thrown by the SDK call.
  static GetFilesException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const GetFilesNoConnection(),
        AppwriteException(code: 401 || 403) => const GetFilesForbidden(),
        AppwriteException(code: 429) => const GetFilesRateLimited(),
        AppwriteException(code: 400, :final message) => GetFilesRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) => GetFilesServerError(
          code,
        ),
        _ => GetFilesUnexpected(error, stackTrace),
      };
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
sealed class UpdateFileException implements Exception {
  const UpdateFileException();

  /// Classifies an error thrown by the SDK call.
  static UpdateFileException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const UpdateFileNoConnection(),
        AppwriteException(type: 'storage_file_not_found') =>
          const UpdateFileNotFound(),
        AppwriteException(code: 401 || 403) => const UpdateFileForbidden(),
        AppwriteException(code: 429) => const UpdateFileRateLimited(),
        AppwriteException(code: 400, :final message) => UpdateFileRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) =>
          UpdateFileServerError(code),
        _ => UpdateFileUnexpected(error, stackTrace),
      };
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
final class UpdateFileNotFound extends UpdateFileException {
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
sealed class DeleteFileException implements Exception {
  const DeleteFileException();

  /// Classifies an error thrown by the SDK call.
  static DeleteFileException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const DeleteFileNoConnection(),
        AppwriteException(type: 'storage_file_not_found') =>
          const DeleteFileNotFound(),
        AppwriteException(code: 401 || 403) => const DeleteFileForbidden(),
        AppwriteException(code: 429) => const DeleteFileRateLimited(),
        AppwriteException(serverErrorCode: final code?) =>
          DeleteFileServerError(code),
        _ => DeleteFileUnexpected(error, stackTrace),
      };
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
final class DeleteFileNotFound extends DeleteFileException {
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
sealed class ReadFileException implements Exception {
  const ReadFileException();

  /// Classifies an error thrown by the SDK call.
  static ReadFileException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const ReadFileNoConnection(),
        AppwriteException(type: 'storage_file_not_found') =>
          const ReadFileNotFound(),
        // A 403 that is about the settings of the bucket, not about the user.
        AppwriteException(
          type: 'storage_bucket_transformations_disabled',
          :final message,
        ) =>
          ReadFileRejected(Option.fromNullable(message)),
        AppwriteException(code: 401 || 403) => const ReadFileForbidden(),
        AppwriteException(code: 429) => const ReadFileRateLimited(),
        AppwriteException(code: 400, :final message) => ReadFileRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) => ReadFileServerError(
          code,
        ),
        _ => ReadFileUnexpected(error, stackTrace),
      };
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
final class ReadFileNotFound extends ReadFileException {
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
