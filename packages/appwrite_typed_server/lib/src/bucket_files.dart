import 'dart:typed_data';

import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/file_exceptions.dart';
import 'package:appwrite_typed_server/src/file_urls.dart';
import 'package:appwrite_typed_server/src/whole_upload.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// Everything a server does with the files of one bucket, with an API key:
/// the permissions of the files do not limit it.
///
/// The generated clients of a server package are thin wrappers around this
/// class: they give the methods the names of the model and fix the limits of
/// the bucket. It also serves a bucket the spec does not know, such as one
/// made for each customer: give it the id.
final class BucketFiles<I extends Object> {
  /// Creates a [BucketFiles] for the bucket with [bucketId].
  // Private named parameters are Dart 3.12, newer than a server package.
  const BucketFiles({
    required Storage storage,
    required String bucketId,
    required I Function(String id) toId,
    Option<int> maximumFileSize = const Option.none(),
    List<String> allowedExtensions = const [],
  }) : _storage = storage,
       _bucketId = bucketId,
       _toId = toId,
       _maximumFileSize = maximumFileSize,
       _allowedExtensions = allowedExtensions;

  final Storage _storage;
  final String _bucketId;
  final I Function(String id) _toId;

  /// The largest file the bucket accepts, in bytes, when it has a limit.
  final Option<int> _maximumFileSize;

  /// The extensions the bucket accepts, lower case; empty when any will do.
  final List<String> _allowedExtensions;

  /// Uploads [file], into the virtual [folder] when it is given.
  ///
  /// The extension is checked against the bucket before anything is sent,
  /// and so is the size when the file is given as bytes.
  ///
  /// An upload of a large file that was interrupted goes on when it is
  /// repeated with the same [fileId]: only what the server does not have is
  /// sent. Without a [fileId] one is made up; a failure the upload can go on
  /// after carries it in [UploadFileException.fileId]. Within [timeout] the
  /// whole file has to be sent.
  TaskEither<UploadFileException, StoredFile<I>> upload({
    required InputFile file,
    Option<I> fileId = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
    Option<String> folder = const Option.none(),
    Option<void Function(UploadProgress progress)> onProgress =
        const Option.none(),
    Option<Duration> timeout = const Option.none(),
  }) =>
      TaskEither<UploadFileException, InputFile>.fromEither(
            refusedUpload(
              fileName: Option.fromNullable(file.filename),
              size: Option.fromNullable(file.bytes?.length),
              allowedExtensions: _allowedExtensions,
              maximumFileSize: _maximumFileSize,
            ).match(() => Either.right(file), Either.left),
          )
          .flatMap((accepted) {
            final id = fileId.map(_idOf).getOrElse(ID.unique);
            return TaskEither.tryCatch(
              () => uploadWhole(
                _storage,
                bucketId: _bucketId,
                fileId: id,
                file: accepted,
                permissions: permissions.toNullable(),
                folder: folder.toNullable(),
                onProgress: onProgress.toNullable(),
              ),
              (error, stackTrace) => uploadFileExceptionOf(
                error,
                stackTrace,
                fileId: Option.of(id),
              ),
            ).timedOut(
              timeout,
              () => UploadFileTimedOut(fileId: Option.of(id)),
            );
          })
          .chainEither(
            (file) => _toStored(file).mapLeft(UploadFileMalformedFile.new),
          );

  /// Reads the description of the file with [fileId].
  TaskEither<GetFileException, StoredFile<I>> get({required I fileId}) =>
      TaskEither.tryCatch(
        () => _storage.getFile(bucketId: _bucketId, fileId: _idOf(fileId)),
        getFileExceptionOf,
      ).chainEither(
        (file) => _toStored(file).mapLeft(GetFileMalformedFile.new),
      );

  /// Reads a page of the files matching every filter in [where].
  ///
  /// [search] looks for the text in the file names.
  TaskEither<GetFilesException, PartialList<StoredFile<I>>> list({
    List<Filter<StoredFile<I>>> where = const [],
    List<Sort<StoredFile<I>>> orderBy = const [],
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<I> cursorAfter = const Option.none(),
    Option<I> cursorBefore = const Option.none(),
    bool countTotal = true,
  }) =>
      TaskEither.tryCatch(
        () => _storage.listFiles(
          bucketId: _bucketId,
          queries: [
            ...filterQueries(where),
            for (final sort in orderBy) sort.toQuery(),
            Query.limit(limit),
            if (offset case Some(:final value)) Query.offset(value),
            if (cursorAfter case Some(:final value))
              Query.cursorAfter(_idOf(value)),
            if (cursorBefore case Some(:final value))
              Query.cursorBefore(_idOf(value)),
          ],
          search: search.toNullable(),
          total: countTotal,
        ),
        getFilesExceptionOf,
      ).map(
        (list) => list.files
            .map(_toStored)
            .toPartialList(
              total: countTotal ? Option.of(list.total) : const Option.none(),
              ids: [for (final file in list.files) file.$id],
              limit: limit,
            ),
      );

  /// Renames the file with [fileId], replaces its permissions, or both.
  TaskEither<UpdateFileException, StoredFile<I>> update({
    required I fileId,
    Option<String> name = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) =>
      TaskEither<UpdateFileException, Unit>.fromPredicate(
            unit,
            (_) => name.isSome() || permissions.isSome(),
            (_) => const UpdateFileNothingToUpdate(),
          )
          .flatMap(
            (_) => TaskEither.tryCatch(
              () => _storage.updateFile(
                bucketId: _bucketId,
                fileId: _idOf(fileId),
                name: name.toNullable(),
                permissions: permissions.toNullable(),
              ),
              updateFileExceptionOf,
            ),
          )
          .chainEither(
            (file) => _toStored(file).mapLeft(UpdateFileMalformedFile.new),
          );

  /// Deletes the file with [fileId].
  TaskEither<DeleteFileException, Unit> delete({required I fileId}) =>
      TaskEither.tryCatch(() async {
        await _storage.deleteFile(bucketId: _bucketId, fileId: _idOf(fileId));
        return unit;
      }, deleteFileExceptionOf);

  /// Reads the content of the file with [fileId], as a browser would save
  /// it.
  TaskEither<ReadFileException, Uint8List> download({
    required I fileId,
    Option<String> token = const Option.none(),
  }) => TaskEither.tryCatch(
    () => _storage.getFileDownload(
      bucketId: _bucketId,
      fileId: _idOf(fileId),
      token: token.toNullable(),
    ),
    readFileExceptionOf,
  );

  /// Reads the content of the file with [fileId], as a browser would show
  /// it.
  TaskEither<ReadFileException, Uint8List> view({
    required I fileId,
    Option<String> token = const Option.none(),
  }) => TaskEither.tryCatch(
    () => _storage.getFileView(
      bucketId: _bucketId,
      fileId: _idOf(fileId),
      token: token.toNullable(),
    ),
    readFileExceptionOf,
  );

  /// Reads a rendered preview of the image file with [fileId].
  TaskEither<ReadFileException, Uint8List> preview({
    required I fileId,
    ImagePreview preview = const ImagePreview(),
    Option<String> token = const Option.none(),
  }) => TaskEither.tryCatch(
    () => _storage.getFilePreview(
      bucketId: _bucketId,
      fileId: _idOf(fileId),
      width: preview.width.toNullable(),
      height: preview.height.toNullable(),
      gravity: preview.gravity.toNullable(),
      quality: preview.quality.toNullable(),
      borderWidth: preview.borderWidth.toNullable(),
      borderColor: preview.borderColor.toNullable(),
      borderRadius: preview.borderRadius.toNullable(),
      opacity: preview.opacity.toNullable(),
      rotation: preview.rotation.toNullable(),
      background: preview.background.toNullable(),
      output: preview.output.toNullable(),
      token: token.toNullable(),
    ),
    readFileExceptionOf,
  );

  /// The direct link to the file with [fileId]. See [fileUrl].
  Uri url({
    required I fileId,
    required FileLink link,
    ImagePreview preview = const ImagePreview(),
    Option<String> token = const Option.none(),
  }) => fileUrl(
    client: _storage.client,
    bucketId: _bucketId,
    fileId: _idOf(fileId),
    link: link,
    preview: preview,
    token: token,
  );

  /// The id as the server takes it: generated ids are extension types over
  /// a string.
  String _idOf(I id) => id as String;

  Either<MappingFailure, StoredFile<I>> _toStored(models.File file) =>
      StoredFile.fromMap(file.toMap(), _toId);
}

/// The cursors of a page of files, with the id type of the bucket.
extension FilePageCursors<I extends Object> on PartialList<StoredFile<I>> {
  /// What to pass as `cursorAfter` for the page after this one, or `None`
  /// when this page came shorter than the limit.
  Option<I> get nextCursor => nextRowId.map((id) => id as I);

  /// What to pass as `cursorBefore` for the page before this one, while
  /// paging backwards.
  Option<I> get previousCursor => previousRowId.map((id) => id as I);
}
