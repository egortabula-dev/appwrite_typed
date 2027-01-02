import 'dart:io' as io;
import 'dart:typed_data';

import 'package:appwrite_typed_server/src/testing/fake_service.dart';
import 'package:appwrite_typed_server/src/testing/row_operators.dart';
import 'package:appwrite_typed_server/src/testing/row_queries.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart';

/// A file storage in memory: the generated bucket clients of a server
/// package and `BucketFiles` work on it as on the real one.
///
/// ```dart
/// final storage = FakeStorage()
///   ..seed('images', 'i1', utf8.encode('...'), name: 'cat.png');
/// final images = PostImagesClient(storage: storage);
/// ```
///
/// It uploads, lists, renames, deletes and gives back files; a missing one
/// and a taken id fail as on the server. It checks neither the settings of
/// the bucket (sizes, extensions) nor permissions. A preview is an image the
/// server draws: answer `getFilePreview` with [stub].
final class FakeStorage with FakeService implements Storage {
  /// An empty storage. [now] is the clock the dates of files are taken
  /// from; [client] is what links to files are built with, when the code
  /// under test asks for them.
  FakeStorage({DateTime Function()? now, Client? client})
    : _now = now ?? DateTime.now,
      client = client ?? Client();

  @override
  final Client client;

  final DateTime Function() _now;
  final Map<String, Map<String, (Json, Uint8List)>> _buckets = {};

  /// Puts a file into the bucket, as if it was there before the test.
  void seed(
    String bucketId,
    String fileId,
    List<int> bytes, {
    String name = 'file',
    String mimeType = 'application/octet-stream',
    String folder = '',
    List<String> permissions = const [],
  }) => _put(
    bucketId,
    fileId,
    bytes,
    name: name,
    mimeType: mimeType,
    folder: folder,
    permissions: permissions,
  );

  /// The files of the bucket, in the order they were created.
  List<File> files(String bucketId) => [
    for (final (file, _) in _bucket(bucketId).values) File.fromMap(file),
  ];

  /// The content of a file, or null when it is not there.
  Uint8List? bytes(String bucketId, String fileId) =>
      _bucket(bucketId)[fileId]?.$2;

  /// Removes every file and kept call.
  void clear() {
    _buckets.clear();
    calls.clear();
  }

  @override
  Future<File> createFile({
    required String bucketId,
    required String fileId,
    required InputFile file,
    List<String>? permissions,
    String? folder,
    void Function(UploadProgress)? onProgress,
  }) async {
    received('createFile', {
      'bucketId': bucketId,
      'fileId': fileId,
      'file': file,
      'permissions': permissions,
      'folder': folder,
    });
    if (_bucket(bucketId).containsKey(fileId)) {
      throw appwriteError(409, 'storage_file_already_exists');
    }
    final content = file.bytes ?? await io.File(file.path!).readAsBytes();
    return File.fromMap(
      _put(
        bucketId,
        fileId,
        content,
        name: file.filename ?? '',
        mimeType: file.contentType ?? 'application/octet-stream',
        folder: folder ?? '',
        permissions: permissions ?? const [],
      ),
    );
  }

  @override
  Future<FileList> listFiles({
    required String bucketId,
    List<String>? queries,
    String? search,
    bool? total,
  }) async {
    received('listFiles', {
      'bucketId': bucketId,
      'queries': queries,
      'search': search,
      'total': total,
    });
    final asked = RowQueries(queries);
    final found = asked.matching([
      for (final (file, _) in _bucket(bucketId).values)
        if (search == null ||
            '${file['name']}'.toLowerCase().contains(search.toLowerCase()))
          file,
    ]);
    return FileList(
      total: total ?? true ? found.length : 0,
      files: [for (final file in asked.page(found)) File.fromMap(file)],
    );
  }

  @override
  Future<File> getFile({
    required String bucketId,
    required String fileId,
  }) async {
    received('getFile', {'bucketId': bucketId, 'fileId': fileId});
    return File.fromMap(_existing(bucketId, fileId).$1);
  }

  @override
  Future<File> updateFile({
    required String bucketId,
    required String fileId,
    String? name,
    List<String>? permissions,
  }) async {
    received('updateFile', {
      'bucketId': bucketId,
      'fileId': fileId,
      'name': name,
      'permissions': permissions,
    });
    final (file, content) = _existing(bucketId, fileId);
    final changed = {
      ...file,
      'name': ?name,
      r'$permissions': ?permissions,
      r'$updatedAt': serverDate(_now()),
    };
    _bucket(bucketId)[fileId] = (changed, content);
    return File.fromMap(changed);
  }

  @override
  Future<dynamic> deleteFile({
    required String bucketId,
    required String fileId,
  }) async {
    received('deleteFile', {'bucketId': bucketId, 'fileId': fileId});
    _existing(bucketId, fileId);
    _bucket(bucketId).remove(fileId);
    return '';
  }

  @override
  Future<Uint8List> getFileDownload({
    required String bucketId,
    required String fileId,
    String? token,
  }) async {
    received('getFileDownload', {
      'bucketId': bucketId,
      'fileId': fileId,
      'token': token,
    });
    return _existing(bucketId, fileId).$2;
  }

  @override
  Future<Uint8List> getFileView({
    required String bucketId,
    required String fileId,
    String? token,
  }) async {
    received('getFileView', {
      'bucketId': bucketId,
      'fileId': fileId,
      'token': token,
    });
    return _existing(bucketId, fileId).$2;
  }

  Json _put(
    String bucketId,
    String fileId,
    List<int> bytes, {
    required String name,
    required String mimeType,
    required String folder,
    required List<String> permissions,
  }) {
    final date = serverDate(_now());
    final file = <String, dynamic>{
      r'$id': fileId,
      'bucketId': bucketId,
      r'$createdAt': date,
      r'$updatedAt': date,
      r'$permissions': permissions,
      'name': name,
      // As the server keeps it: with a slash at the end.
      'folder': folder.isEmpty || folder.endsWith('/') ? folder : '$folder/',
      'signature': '',
      'mimeType': mimeType,
      'sizeOriginal': bytes.length,
      'sizeActual': bytes.length,
      'chunksTotal': 1,
      'chunksUploaded': 1,
    };
    _bucket(bucketId)[fileId] = (file, Uint8List.fromList(bytes));
    return file;
  }

  Map<String, (Json, Uint8List)> _bucket(String id) =>
      _buckets.putIfAbsent(id, () => {});

  (Json, Uint8List) _existing(String bucketId, String fileId) =>
      _bucket(bucketId)[fileId] ??
      (throw appwriteError(
        404,
        'storage_file_not_found',
        message: 'The requested file could not be found.',
      ));
}
