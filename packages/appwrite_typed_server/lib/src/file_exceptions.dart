import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';

/// What an error thrown by uploading a file means. [fileId] is the id it was
/// being uploaded under: the failures after which the upload can go on carry
/// it.
UploadFileException uploadFileExceptionOf(
  Object error,
  StackTrace stackTrace, {
  Option<String> fileId = const Option.none(),
}) => switch (error) {
  _ when isNoConnection(error) => UploadFileNoConnection(fileId: fileId),
  AppwriteException(type: 'storage_file_already_exists') =>
    const UploadFileAlreadyExists(),
  AppwriteException(type: 'storage_invalid_file_size') =>
    const UploadFileTooLarge(Option.none()),
  AppwriteException(type: 'storage_file_type_unsupported') =>
    const UploadFileExtensionNotAllowed(''),
  // A 403 that is about the file, not about the user.
  AppwriteException(type: 'storage_invalid_file', :final message) =>
    UploadFileRejected(Option.fromNullable(message)),
  // The bucket is not there: one the server was given by its id.
  AppwriteException(type: 'storage_bucket_not_found', :final message) =>
    UploadFileRejected(Option.fromNullable(message)),
  AppwriteException(code: 401 || 403) => const UploadFileForbidden(),
  AppwriteException(code: 429) => UploadFileRateLimited(fileId: fileId),
  AppwriteException(code: 400, :final message) => UploadFileRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => UploadFileServerError(
    code,
    fileId: fileId,
  ),
  _ => UploadFileUnexpected(error, stackTrace),
};

/// What an error thrown by reading the description of a file means.
GetFileException getFileExceptionOf(Object error, StackTrace stackTrace) =>
    switch (error) {
      _ when isNoConnection(error) => const GetFileNoConnection(),
      AppwriteException(
        type: 'storage_file_not_found' || 'storage_bucket_not_found',
      ) =>
        const GetFileNotFound(),
      AppwriteException(code: 401 || 403) => const GetFileForbidden(),
      AppwriteException(code: 429) => const GetFileRateLimited(),
      AppwriteException(serverErrorCode: final code?) => GetFileServerError(
        code,
      ),
      _ => GetFileUnexpected(error, stackTrace),
    };

/// What an error thrown by listing the files of a bucket means.
GetFilesException getFilesExceptionOf(Object error, StackTrace stackTrace) =>
    switch (error) {
      _ when isNoConnection(error) => const GetFilesNoConnection(),
      // The bucket is not there: one the server was given by its id.
      AppwriteException(type: 'storage_bucket_not_found', :final message) =>
        GetFilesRejected(Option.fromNullable(message)),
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

/// What an error thrown by changing a file means.
UpdateFileException updateFileExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateFileNoConnection(),
  AppwriteException(
    type: 'storage_file_not_found' || 'storage_bucket_not_found',
  ) =>
    const UpdateFileNotFound(),
  AppwriteException(code: 401 || 403) => const UpdateFileForbidden(),
  AppwriteException(code: 429) => const UpdateFileRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateFileRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => UpdateFileServerError(
    code,
  ),
  _ => UpdateFileUnexpected(error, stackTrace),
};

/// What an error thrown by deleting a file means.
DeleteFileException deleteFileExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteFileNoConnection(),
  AppwriteException(
    type: 'storage_file_not_found' || 'storage_bucket_not_found',
  ) =>
    const DeleteFileNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteFileForbidden(),
  AppwriteException(code: 429) => const DeleteFileRateLimited(),
  AppwriteException(serverErrorCode: final code?) => DeleteFileServerError(
    code,
  ),
  _ => DeleteFileUnexpected(error, stackTrace),
};

/// What an error thrown by reading the content of a file means.
ReadFileException readFileExceptionOf(Object error, StackTrace stackTrace) =>
    switch (error) {
      _ when isNoConnection(error) => const ReadFileNoConnection(),
      AppwriteException(
        type: 'storage_file_not_found' || 'storage_bucket_not_found',
      ) =>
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
