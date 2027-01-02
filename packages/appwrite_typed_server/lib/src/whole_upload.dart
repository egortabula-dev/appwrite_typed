import 'package:appwrite_typed_core/internal.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;

/// Uploads [file] to [storage] and returns its description once the server
/// has all of it. Called again with the [fileId] of an upload that was
/// interrupted, it sends what the server does not have yet.
///
/// [Storage.createFile] starts from where the server is, but can leave
/// gaps and report the file as uploaded: see [sendMissingChunks].
///
/// [onProgress] hears about 100% once, when the upload is done, whatever
/// the size of the file.
Future<models.File> uploadWhole(
  Storage storage, {
  required String bucketId,
  required String fileId,
  required InputFile file,
  List<String>? permissions,
  String? folder,
  void Function(UploadProgress progress)? onProgress,
}) async {
  final bytes = file.bytes;
  // The SDK sends such a file as one request and reports nothing.
  final inOneRequest = bytes != null && bytes.length <= uploadChunkSize;
  // How many chunks the SDK took for sent before it began.
  int? before;
  final created = await storage.createFile(
    bucketId: bucketId,
    fileId: fileId,
    file: file,
    permissions: permissions,
    folder: folder,
    onProgress: inOneRequest
        ? null
        : (progress) {
            before ??= progress.chunksUploaded - 1;
            // It counts the gaps as sent, so the end is reported below.
            if (progress.chunksUploaded < progress.chunksTotal) {
              onProgress?.call(progress);
            }
          },
  );
  final whole = _isWhole(created)
      ? created
      : await sendMissingChunks(
          file: created,
          before: before ?? created.chunksTotal,
          size: created.sizeOriginal,
          isComplete: _isWhole,
          bytes: bytes,
          path: file.path,
          send: (chunk, contentRange) => _sendChunk(
            storage,
            bucketId: bucketId,
            fileId: fileId,
            chunk: InputFile.fromBytes(
              bytes: chunk,
              filename: file.filename ?? created.name,
            ),
            contentRange: contentRange,
          ),
        );
  onProgress?.call(
    UploadProgress(
      $id: whole.$id,
      progress: 100,
      sizeUploaded: whole.sizeOriginal,
      chunksTotal: whole.chunksTotal,
      chunksUploaded: whole.chunksUploaded,
    ),
  );
  return whole;
}

bool _isWhole(models.File file) => file.chunksUploaded >= file.chunksTotal;

Future<models.File> _sendChunk(
  Storage storage, {
  required String bucketId,
  required String fileId,
  required InputFile chunk,
  required String contentRange,
}) async {
  // A file this small goes as one request with the headers it is given.
  final response = await storage.client.chunkedUpload(
    path: '/storage/buckets/${Uri.encodeComponent(bucketId)}/files',
    params: {'fileId': fileId, 'file': chunk},
    paramName: 'file',
    idParamName: '',
    headers: {
      'X-Appwrite-Project': storage.client.config['project'] ?? '',
      'content-type': 'multipart/form-data',
      'accept': 'application/json',
      'x-appwrite-id': fileId,
      'content-range': contentRange,
    },
  );
  return models.File.fromMap(response.data as Map<String, dynamic>);
}
