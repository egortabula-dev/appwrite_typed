import 'dart:math';
import 'dart:typed_data';

import 'package:appwrite_typed_core/src/file_part_stub.dart'
    if (dart.library.io) 'package:appwrite_typed_core/src/file_part_io.dart';

/// The size of the chunks a large file is sent in, by the SDK and by the
/// rule of the server: every chunk but the last is exactly this long.
const uploadChunkSize = 5 * 1024 * 1024;

/// Sends again the chunks of a file the server may not have, until it has
/// the whole file, and returns the description that says so.
///
/// The SDK sends the chunks of a file several at a time, so an interrupted
/// upload can leave gaps: chunks 1, 3 and 4 of 4. The server tells only how
/// many chunks it has, three, and the SDK goes on after the third. It sends
/// the fourth again and returns the file, still without the second, as if
/// it were whole.
///
/// The gaps can only be among the chunks the SDK took for sent, the first
/// [before] of them. They are sent from the last one back, because the
/// chunks on their way when the connection broke are the likely ones. A
/// chunk the server has already changes nothing there.
///
/// [file] is what the SDK returned. The content is [bytes] or the file at
/// [path], [size] bytes long. [send] sends one chunk with the value of its
/// `content-range` header.
Future<F> sendMissingChunks<F>({
  required F file,
  required int before,
  required int size,
  required bool Function(F file) isComplete,
  required Future<F> Function(Uint8List chunk, String contentRange) send,
  List<int>? bytes,
  String? path,
}) async {
  var current = file;
  for (var index = before - 1; index >= 0 && !isComplete(current); index--) {
    final start = index * uploadChunkSize;
    final end = min(start + uploadChunkSize, size);
    final chunk = bytes == null
        ? await readFilePart(path!, start, end)
        : Uint8List.fromList(bytes.sublist(start, end));
    current = await send(chunk, 'bytes $start-${end - 1}/$size');
  }
  if (!isComplete(current)) {
    throw StateError('The server does not have every chunk of the file.');
  }
  return current;
}
