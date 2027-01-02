// Uploads through the real SDK to a small server in the test that keeps
// chunks by the rules of Appwrite 2.8 and can break the connection.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

extension type const _FileId(String value) implements Object {}

const _chunk = 5 * 1024 * 1024;

final class _ChunkServer {
  _ChunkServer._(this._server) {
    _server.listen(_answer);
  }

  static Future<_ChunkServer> start() async =>
      _ChunkServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;

  /// The chunks of each file: their index and the byte they are filled with.
  final files = <String, Map<int, int>>{};
  final totals = <String, (int chunks, int size)>{};

  /// Every chunk that arrived, in order.
  final received = <int>[];

  /// The chunks whose connection is broken instead of an answer.
  final broken = <int>{};

  /// The chunks that are never answered.
  final stuck = <int>{};

  String get endpoint => 'http://127.0.0.1:${_server.port}/v1';

  Future<void> stop() => _server.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    final id = request.uri.pathSegments.last;
    if (request.method == 'GET') {
      await request.drain<void>();
      return _describe(request, id);
    }
    final builder = BytesBuilder(copy: false);
    await request.forEach(builder.add);
    final body = builder.takeBytes();
    final range = request.headers.value('content-range');
    if (range == null) {
      final id = RegExp(
        'name="fileId"\r\n\r\n([^\r]+)',
      ).firstMatch(latin1.decode(body))!.group(1)!;
      files[id] = {0: 0};
      totals[id] = (1, 3);
      return _describe(request, id);
    }
    final [start, _, size] = [
      for (final part in RegExp(r'\d+').allMatches(range))
        int.parse(part.group(0)!),
    ];
    final index = start ~/ _chunk;
    received.add(index);
    if (stuck.contains(index)) return;
    if (broken.contains(index)) {
      (await request.response.detachSocket(writeHeaders: false)).destroy();
      return;
    }
    // The first chunk goes without the header of the id when the file is
    // new, as the SDK has it.
    final fileId =
        request.headers.value('x-appwrite-id') ??
        RegExp(
          'name="fileId"\r\n\r\n([^\r]+)',
        ).firstMatch(latin1.decode(body))!.group(1)!;
    // The content of a chunk is one byte repeated: the middle of the body is
    // always inside it.
    (files[fileId] ??= {})[index] = body[body.length ~/ 2];
    totals[fileId] = ((size / _chunk).ceil(), size);
    return _describe(request, fileId);
  }

  Future<void> _describe(HttpRequest request, String id) async {
    final response = request.response..headers.contentType = ContentType.json;
    final chunks = files[id];
    if (chunks == null) {
      response
        ..statusCode = 404
        ..write(
          jsonEncode({
            'message': 'no',
            'code': 404,
            'type': 'storage_file_not_found',
          }),
        );
    } else {
      response.write(
        jsonEncode({
          r'$id': id,
          'bucketId': 'images',
          r'$createdAt': '2026-12-09T10:00:00.000+00:00',
          r'$updatedAt': '2026-12-09T10:00:00.000+00:00',
          r'$permissions': <String>[],
          'name': 'a.bin',
          'folder': '',
          'key': '',
          'signature': '',
          'mimeType': '',
          'sizeOriginal': totals[id]!.$2,
          'sizeActual': 0,
          'chunksTotal': totals[id]!.$1,
          'chunksUploaded': chunks.length,
          'encryption': false,
          'compression': 'none',
        }),
      );
    }
    await response.close();
  }
}

void main() {
  late _ChunkServer server;
  late BucketFiles<_FileId> files;
  late List<double> progress;

  // Chunk i is filled with i + 1; the last one is short.
  final content = Uint8List.fromList([
    for (var i = 0; i < 4; i++) ...List.filled(i < 3 ? _chunk : 2000, i + 1),
  ]);
  const whole = {0: 1, 1: 2, 2: 3, 3: 4};

  setUp(() async {
    server = await _ChunkServer.start();
    addTearDown(server.stop);
    progress = [];
    files = BucketFiles(
      storage: Storage(
        Client().setEndpoint(server.endpoint).setProject('p1').setKey('k'),
      ),
      bucketId: 'images',
      toId: _FileId.new,
    );
  });

  Future<Either<UploadFileException, StoredFile<_FileId>>> upload({
    Option<_FileId> fileId = const None(),
    Option<Duration> timeout = const None(),
  }) => files
      .upload(
        file: InputFile.fromBytes(bytes: content, filename: 'a.bin'),
        fileId: fileId,
        timeout: timeout,
        onProgress: Some((p) => progress.add(p.progress)),
      )
      .run();

  test('a broken upload names its id, and the same call with it sends the '
      'chunk left out in the middle', () async {
    server.broken.add(1);

    final failure = (await upload()).getLeft().toNullable();

    expect(failure, isA<UploadFileNoConnection>());
    final id = failure!.fileId.toNullable()!;
    expect(server.files[id]!.keys, unorderedEquals([0, 2, 3]));
    expect(progress.where((value) => value == 100), isEmpty);

    server.broken.clear();
    server.received.clear();
    progress.clear();
    final file = await upload(fileId: Some(_FileId(id)));

    expect(file.toNullable()?.id, _FileId(id));
    expect(server.files[id], whole);
    // The SDK goes on with the fourth; the rest is going back for the gap.
    expect(server.received, [3, 2, 1]);
    expect(progress, [100]);
  });

  test('an upload that ran out of time names its id', () async {
    server.stuck.add(0);

    final failure = (await upload(
      timeout: const Some(Duration(seconds: 1)),
    )).getLeft().toNullable();

    expect(failure, isA<UploadFileTimedOut>());
    expect(failure!.fileId.toNullable(), isNotEmpty);
  });

  test('a file that is there whole is returned and nothing is sent', () async {
    await upload(fileId: const Some(_FileId('f1')));
    server.received.clear();
    progress.clear();

    final file = await upload(fileId: const Some(_FileId('f1')));

    expect(file.isRight(), isTrue);
    expect(server.received, isEmpty);
    expect(progress, [100]);
  });

  test('a small file reports 100% once', () async {
    final seen = <UploadProgress>[];

    final file = await files
        .upload(
          file: InputFile.fromBytes(bytes: [1, 2, 3], filename: 'a.bin'),
          onProgress: Some(seen.add),
        )
        .run();

    expect(file.isRight(), isTrue);
    expect(seen.single.progress, 100);
    expect(seen.single.sizeUploaded, 3);
  });
}
