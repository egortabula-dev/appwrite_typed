import 'dart:math';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed_core/internal.dart';

/// Uploads [file] to [storage] and returns its description once the server
/// has all of it. Called again with the [fileId] of an upload that was
/// interrupted, it sends what the server does not have yet.
///
/// [Storage.createFile] starts from where the server is, but can leave
/// gaps and report the file as uploaded: see [sendMissingChunks].
///
/// With [asksFirst] the server is asked for the file before anything is sent.
/// The SDK does that by itself, but not in a browser: there its question is
/// a GET with a body, which `fetch` refuses, and it sends the whole file
/// again.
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
  bool asksFirst = false,
}) async {
  final bytes = file.bytes;
  // The SDK sends such a file as one request and reports nothing.
  final inOneRequest = bytes != null && bytes.length <= uploadChunkSize;
  final begun = asksFirst && bytes != null && !inOneRequest
      ? await _begunUpload(storage, bucketId, fileId, size: bytes.length)
      : null;
  // How many chunks the SDK took for sent before it began.
  int? before;
  final created =
      begun ??
      await storage.createFile(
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
          send: (chunk, contentRange) async {
            final sent = await _sendChunk(
              storage,
              bucketId: bucketId,
              fileId: fileId,
              chunk: InputFile.fromBytes(
                bytes: chunk,
                filename: file.filename ?? created.name,
              ),
              contentRange: contentRange,
            );
            if (begun != null && !_isWhole(sent)) {
              onProgress?.call(_progressOf(sent));
            }
            return sent;
          },
        );
  onProgress?.call(_progressOf(whole));
  return whole;
}

/// The file as the server has it, when the upload of a file of [size] bytes
/// with [fileId] was begun before; null when there is nothing to go on with,
/// or the server does not say.
Future<models.File?> _begunUpload(
  Storage storage,
  String bucketId,
  String fileId, {
  required int size,
}) async {
  try {
    final file = await storage.getFile(bucketId: bucketId, fileId: fileId);
    return _isWhole(file) || file.sizeOriginal == size ? file : null;
  } on AppwriteException {
    return null;
  }
}

UploadProgress _progressOf(models.File file) {
  final sent = min(file.chunksUploaded * uploadChunkSize, file.sizeOriginal);
  return UploadProgress(
    $id: file.$id,
    progress: _isWhole(file) ? 100 : sent / file.sizeOriginal * 100,
    sizeUploaded: _isWhole(file) ? file.sizeOriginal : sent,
    chunksTotal: file.chunksTotal,
    chunksUploaded: file.chunksUploaded,
  );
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
