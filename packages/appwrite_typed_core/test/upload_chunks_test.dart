import 'dart:io';
import 'dart:typed_data';

import 'package:appwrite_typed_core/internal.dart';
import 'package:test/test.dart';

/// Three whole chunks and ten bytes more.
const _size = 3 * uploadChunkSize + 10;

void main() {
  final content = Uint8List.fromList([
    for (var i = 0; i < 4; i++)
      ...List.filled(i < 3 ? uploadChunkSize : 10, i + 1),
  ]);

  /// Runs it against a server that has the chunks [has] of four.
  Future<List<(int, int, String)>> sent({
    required Set<int> has,
    required int before,
    List<int>? bytes,
    String? path,
  }) async {
    final calls = <(int, int, String)>[];
    final left = await sendMissingChunks<int>(
      file: has.length,
      before: before,
      size: _size,
      isComplete: (count) => count == 4,
      bytes: bytes,
      path: path,
      send: (chunk, range) async {
        expect(chunk.toSet(), hasLength(1));
        calls.add((chunk.first, chunk.length, range));
        has.add(chunk.first - 1);
        return has.length;
      },
    );
    expect(left, 4);
    return calls;
  }

  test('sends nothing when the file is whole', () async {
    expect(await sent(has: {0, 1, 2, 3}, before: 3, bytes: content), isEmpty);
  });

  test('goes back from the last chunk taken for sent and stops as soon as '
      'the file is whole', () async {
    expect(await sent(has: {0, 2, 3}, before: 3, bytes: content), [
      (3, uploadChunkSize, 'bytes 10485760-15728639/$_size'),
      (2, uploadChunkSize, 'bytes 5242880-10485759/$_size'),
    ]);
  });

  test('reads the chunks of a file given by path, and the short last '
      'one', () async {
    final folder = Directory.systemTemp.createTempSync('chunks');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/a.bin')..writeAsBytesSync(content);

    expect(await sent(has: {0, 1, 2}, before: 4, path: file.path), [
      (4, 10, 'bytes 15728640-15728649/$_size'),
    ]);
  });

  test('fails when the server still lacks a chunk', () {
    expect(
      sendMissingChunks<int>(
        file: 2,
        before: 1,
        size: _size,
        isComplete: (count) => count == 4,
        bytes: content,
        send: (_, _) async => 2,
      ),
      throwsStateError,
    );
  });
}
