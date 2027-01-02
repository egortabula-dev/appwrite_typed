import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/src/file_exceptions.dart';
import 'package:appwrite_typed/src/file_urls.dart';
import 'package:appwrite_typed/src/row_events.dart';
import 'package:appwrite_typed/src/whole_upload.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:fpdart/fpdart.dart';

/// What happened to a file of a bucket, as reported by Appwrite Realtime.
///
/// [I] is the type of the file id.
sealed class FileEvent<I> {
  const FileEvent();
}

/// A file was uploaded.
final class FileCreated<I> extends FileEvent<I> {
  /// Creates a [FileCreated].
  const FileCreated(this.file);

  /// The new file.
  final StoredFile<I> file;

  @override
  String toString() => 'FileCreated($file)';
}

/// A file was renamed or its permissions were replaced.
final class FileUpdated<I> extends FileEvent<I> {
  /// Creates a [FileUpdated].
  const FileUpdated(this.file);

  /// The file after the change.
  final StoredFile<I> file;

  @override
  String toString() => 'FileUpdated($file)';
}

/// A file was deleted.
final class FileDeleted<I> extends FileEvent<I> {
  /// Creates a [FileDeleted].
  const FileDeleted(this.id);

  /// The id of the deleted file.
  final I id;

  @override
  String toString() => 'FileDeleted($id)';
}

/// The connection was lost for a while and is back. What happened to the
/// files meanwhile was not sent and will not be: read them again.
///
/// Comes after `WatchNoConnection`, once the subscription is in place again.
final class FileEventsMissed<I> extends FileEvent<I> {
  /// Creates a [FileEventsMissed].
  const FileEventsMissed();

  @override
  String toString() => 'FileEventsMissed()';
}

/// One value of a stream of file events: an event or the reason there is
/// none.
typedef FileEventResult<I> = Either<WatchException, FileEvent<I>>;

/// Everything a client of one bucket does with its files.
///
/// The generated clients are thin wrappers around this class: they give the
/// methods the names of the model and fix the limits of the bucket.
final class BucketFiles<I extends Object> {
  /// Creates a [BucketFiles].
  const BucketFiles({
    required this._storage,
    required this._bucketId,
    required this._toId,
    this._maximumFileSize = const Option.none(),
    this._allowedExtensions = const [],
  });

  final Storage _storage;
  final String _bucketId;
  final I Function(String id) _toId;

  /// The largest file the bucket accepts, in bytes, when it has a limit.
  final Option<int> _maximumFileSize;

  /// The extensions the bucket accepts, lower case; empty when any will do.
  final List<String> _allowedExtensions;

  /// Uploads [file].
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
  }) => TaskEither<UploadFileException, InputFile>.fromEither(_accept(file))
      .flatMap((accepted) {
        final id = fileId.map((id) => id as String).getOrElse(ID.unique);
        return TaskEither.tryCatch(
          () => uploadWhole(
            _storage,
            bucketId: _bucketId,
            fileId: id,
            file: accepted,
            permissions: permissions.toNullable(),
            folder: folder.toNullable(),
            onProgress: onProgress.toNullable(),
            // An id made up here is of no upload begun before.
            asksFirst: kIsWeb && fileId.isSome(),
          ),
          (error, stackTrace) =>
              uploadFileExceptionOf(error, stackTrace, fileId: Option.of(id)),
        ).timedOut(timeout, () => UploadFileTimedOut(fileId: Option.of(id)));
      })
      .chainEither(
        (file) => _toStored(file).mapLeft(UploadFileMalformedFile.new),
      );

  /// Reads the description of the file with [fileId].
  TaskEither<GetFileException, StoredFile<I>> get({required I fileId}) =>
      TaskEither.tryCatch(
        () => _storage.getFile(bucketId: _bucketId, fileId: fileId as String),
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
              Query.cursorAfter(value as String),
            if (cursorBefore case Some(:final value))
              Query.cursorBefore(value as String),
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
                fileId: fileId as String,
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
        await _storage.deleteFile(
          bucketId: _bucketId,
          fileId: fileId as String,
        );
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
      fileId: fileId as String,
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
      fileId: fileId as String,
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
      fileId: fileId as String,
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

  /// Watches the files of the bucket, or only the file with [fileId]: emits
  /// an event every time one is uploaded, changed or deleted.
  ///
  /// [where] narrows the events on the server. The subscription opens when
  /// the stream is listened to and closes when the listener cancels.
  /// Failures arrive as values: the stream itself never emits an error.
  /// When the connection is lost the stream gives `WatchNoConnection`, and
  /// when it is back [FileEventsMissed]; it goes on in between.
  Stream<FileEventResult<I>> watch({
    required Realtime realtime,
    List<EventFilter<StoredFile<I>>> where = const [],
    Option<I> fileId = const Option.none(),
  }) => watchEvents(
    realtime: realtime,
    channels: [
      Channel.bucket(_bucketId).file(
        fileId.map((id) => id as String).toNullable(),
      ),
    ],
    queries: filterQueries(where),
    missed: FileEventsMissed.new,
    toEvent: (kind, payload) => switch (kind) {
      EventKind.delete => FileDeleted(_toId(payload[r'$id'] as String)),
      EventKind.create => FileCreated(_decoded(payload)),
      EventKind.update || EventKind.upsert => FileUpdated(_decoded(payload)),
    },
  );

  /// Throws when a date of [payload] cannot be read.
  StoredFile<I> _decoded(Map<String, dynamic> payload) =>
      StoredFile.fromMap(
        models.File.fromMap(payload).toMap(),
        _toId,
      ).getOrElse(
        (failure) =>
            Error.throwWithStackTrace(failure.error, failure.stackTrace),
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
    fileId: fileId as String,
    link: link,
    preview: preview,
    token: token,
  );

  Either<UploadFileException, InputFile> _accept(InputFile file) =>
      refusedUpload(
        fileName: Option.fromNullable(file.filename),
        size: Option.fromNullable(file.bytes?.length),
        allowedExtensions: _allowedExtensions,
        maximumFileSize: _maximumFileSize,
      ).match(() => Either.right(file), Either.left);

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
