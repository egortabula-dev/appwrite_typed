import 'dart:async';
import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:appwrite_typed/src/whole_upload.dart';
import 'package:appwrite_typed_core/internal.dart' show uploadChunkSize;
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockStorage extends Mock implements Storage {}

class _MockRealtime extends Mock implements Realtime {}

class _MockClient extends Mock implements Client {}

class _FakeInputFile extends Fake implements InputFile {}

extension type const _ImageId(String value) implements Object {}

models.File _file({
  String id = 'f1',
  int size = 75,
  int chunksTotal = 1,
  int chunksUploaded = 1,
  String createdAt = '2026-01-02T03:04:05.000+00:00',
}) => models.File(
  $id: id,
  bucketId: 'images',
  $createdAt: createdAt,
  $updatedAt: '2026-01-03T00:00:00.000+00:00',
  $permissions: const ['read("any")'],
  name: 'cat.png',
  folder: '',
  key: 'cat.png',
  signature: 'abc',
  mimeType: 'image/png',
  sizeOriginal: size,
  sizeActual: 100,
  chunksTotal: chunksTotal,
  chunksUploaded: chunksUploaded,
  encryption: true,
  compression: 'none',
);

InputFile _input(String filename, {int size = 3}) =>
    InputFile.fromBytes(bytes: List.filled(size, 0), filename: filename);

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

void main() {
  late _MockStorage storage;
  late BucketFiles<_ImageId> files;

  setUpAll(() => registerFallbackValue(_FakeInputFile()));

  BucketFiles<_ImageId> bucket({
    Option<int> maximumFileSize = const Option.none(),
    List<String> allowedExtensions = const [],
  }) => BucketFiles(
    storage: storage,
    bucketId: 'images',
    toId: _ImageId.new,
    maximumFileSize: maximumFileSize,
    allowedExtensions: allowedExtensions,
  );

  void stubCreate() => when(
    () => storage.createFile(
      bucketId: any(named: 'bucketId'),
      fileId: any(named: 'fileId'),
      file: any(named: 'file'),
      permissions: any(named: 'permissions'),
      onProgress: any(named: 'onProgress'),
    ),
  ).thenAnswer((_) async => _file());

  setUp(() {
    storage = _MockStorage();
    files = bucket();
  });

  group('upload', () {
    test('sends the file with the id and the permissions and returns its '
        'description', () async {
      // Arrange
      stubCreate();
      final input = _input('cat.png');

      // Act
      final file = _right(
        await files
            .upload(
              file: input,
              fileId: const Option.of(_ImageId('f1')),
              permissions: const Option.of(['read("any")']),
            )
            .run(),
      );

      // Assert
      expect(file.id, const _ImageId('f1'));
      expect(file.name, 'cat.png');
      expect(file.mimeType, 'image/png');
      expect(file.size, 75);
      expect(file.createdAt, DateTime.utc(2026, 1, 2, 3, 4, 5));
      expect(file.permissions, ['read("any")']);
      verify(
        () => storage.createFile(
          bucketId: 'images',
          fileId: 'f1',
          file: input,
          permissions: ['read("any")'],
        ),
      ).called(1);
    });

    test('makes up an id when none is given', () async {
      // Arrange
      stubCreate();

      // Act
      await files.upload(file: _input('cat.png')).run();

      // Assert
      final id =
          verify(
                () => storage.createFile(
                  bucketId: 'images',
                  fileId: captureAny(named: 'fileId'),
                  file: any(named: 'file'),
                ),
              ).captured.single
              as String;
      expect(id, isNotEmpty);
    });

    test('sends the chunk the SDK left out, as a request of its own', () async {
      // Arrange
      const size = uploadChunkSize + 1;
      final client = _MockClient();
      when(() => storage.client).thenReturn(client);
      when(() => client.config).thenReturn({'project': 'p1'});
      when(
        () => storage.createFile(
          bucketId: any(named: 'bucketId'),
          fileId: any(named: 'fileId'),
          file: any(named: 'file'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((call) async {
        (call.namedArguments[#onProgress] as void Function(UploadProgress))(
          UploadProgress(
            $id: 'f1',
            progress: 100,
            sizeUploaded: size,
            chunksTotal: 2,
            chunksUploaded: 2,
          ),
        );
        return _file(size: size, chunksTotal: 2);
      });
      when(
        () => client.chunkedUpload(
          path: any(named: 'path'),
          params: any(named: 'params'),
          paramName: any(named: 'paramName'),
          idParamName: any(named: 'idParamName'),
          headers: any(named: 'headers'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: _file(size: size, chunksTotal: 2, chunksUploaded: 2).toMap(),
        ),
      );
      final progress = <double>[];

      // Act
      final file = _right(
        await files
            .upload(
              file: _input('cat.png', size: size),
              fileId: const Option.of(_ImageId('f1')),
              onProgress: Option.of((p) => progress.add(p.progress)),
            )
            .run(),
      );

      // Assert
      expect(file.size, size);
      expect(progress, [100]);
      final [params, headers] = verify(
        () => client.chunkedUpload(
          path: '/storage/buckets/images/files',
          params: captureAny(named: 'params'),
          paramName: 'file',
          idParamName: '',
          headers: captureAny(named: 'headers'),
        ),
      ).captured.cast<Map<String, dynamic>>();
      expect((params['file'] as InputFile).bytes, hasLength(uploadChunkSize));
      expect(headers, containsPair('x-appwrite-id', 'f1'));
      expect(
        headers,
        containsPair('content-range', 'bytes 0-${uploadChunkSize - 1}/$size'),
      );
    });

    group('asking the server first, as in a browser', () {
      const size = 2 * uploadChunkSize + 1;
      late _MockClient client;
      late List<String> ranges;
      late List<double> progress;

      setUp(() {
        client = _MockClient();
        ranges = [];
        progress = [];
        var has = 1;
        when(() => storage.client).thenReturn(client);
        when(() => client.config).thenReturn({'project': 'p'});
        when(
          () => client.chunkedUpload(
            path: any(named: 'path'),
            params: any(named: 'params'),
            paramName: any(named: 'paramName'),
            idParamName: any(named: 'idParamName'),
            headers: any(named: 'headers'),
          ),
        ).thenAnswer((call) async {
          final headers = call.namedArguments[#headers] as Map<String, String>;
          ranges.add(headers['content-range']!);
          return Response(
            data: _file(
              size: size,
              chunksTotal: 3,
              chunksUploaded: ++has,
            ).toMap(),
          );
        });
      });

      Future<models.File> upload() => uploadWhole(
        storage,
        bucketId: 'images',
        fileId: 'f1',
        file: _input('cat.png', size: size),
        onProgress: (it) => progress.add(it.progress),
        asksFirst: true,
      );

      void stubGet(Future<models.File> Function() answer) => when(
        () => storage.getFile(bucketId: 'images', fileId: 'f1'),
      ).thenAnswer((_) => answer());

      test('sends only the chunks the server does not have', () async {
        // Arrange
        stubGet(() async => _file(size: size, chunksTotal: 3));

        // Act
        final file = await upload();

        // Assert
        expect(file.chunksUploaded, 3);
        expect(ranges, [
          'bytes ${2 * uploadChunkSize}-${size - 1}/$size',
          'bytes $uploadChunkSize-${2 * uploadChunkSize - 1}/$size',
        ]);
        expect(progress, [closeTo(100, 0.01), 100]);
      });

      test('sends nothing when the server has the whole file', () async {
        // Arrange
        stubGet(
          () async => _file(size: size, chunksTotal: 3, chunksUploaded: 3),
        );

        // Act
        await upload();

        // Assert
        expect(ranges, isEmpty);
        expect(progress, [100]);
      });

      test('uploads from the start what the server does not know, or knows '
          'of another size', () async {
        // Arrange
        stubCreate();
        for (final answer in <Future<models.File> Function()>[
          () async =>
              throw AppwriteException('', 404, 'storage_file_not_found'),
          () async => _file(size: size + 1, chunksTotal: 3),
        ]) {
          stubGet(answer);

          // Act
          await upload();
        }

        // Assert
        verify(
          () => storage.createFile(
            bucketId: 'images',
            fileId: 'f1',
            file: any(named: 'file'),
            onProgress: any(named: 'onProgress'),
          ),
        ).called(2);
        expect(ranges, isEmpty);
      });
    });

    test('a failure the upload can go on after carries the id it made '
        'up', () async {
      // Arrange
      final ids = <String>[];
      when(
        () => storage.createFile(
          bucketId: any(named: 'bucketId'),
          fileId: any(named: 'fileId'),
          file: any(named: 'file'),
        ),
      ).thenAnswer((call) async {
        ids.add(call.namedArguments[#fileId] as String);
        throw AppwriteException('SocketException: Connection reset by peer');
      });

      // Act
      final failure = _left(await files.upload(file: _input('cat.png')).run());

      // Assert
      expect(failure, isA<UploadFileNoConnection>());
      expect(failure.fileId, Option.of(ids.single));
    });

    test('refuses an extension the bucket does not accept without a '
        'request', () async {
      // Arrange
      files = bucket(allowedExtensions: ['jpg', 'png']);

      // Act
      final failure = _left(await files.upload(file: _input('doc.PDF')).run());

      // Assert
      expect(
        failure,
        isA<UploadFileExtensionNotAllowed>().having(
          (e) => e.extension,
          'extension',
          'pdf',
        ),
      );
      verifyZeroInteractions(storage);
    });

    test('accepts an allowed extension in any case', () async {
      // Arrange
      files = bucket(allowedExtensions: ['jpg', 'png']);
      stubCreate();

      // Act
      final result = await files.upload(file: _input('CAT.PNG')).run();

      // Assert
      expect(result.isRight(), isTrue);
    });

    test('refuses bytes larger than the bucket allows without a '
        'request', () async {
      // Arrange
      files = bucket(maximumFileSize: const Option.of(10));

      // Act
      final failure = _left(
        await files.upload(file: _input('cat.png', size: 11)).run(),
      );

      // Assert
      expect(
        failure,
        isA<UploadFileTooLarge>().having(
          (e) => e.limit,
          'limit',
          const Option.of(10),
        ),
      );
      verifyZeroInteractions(storage);
    });

    test('a preview of a bucket that makes none is not about the rights of '
        'the user', () {
      ReadFileException classify(String type) => readFileExceptionOf(
        AppwriteException('no', 403, type),
        StackTrace.empty,
      );
      expect(
        classify('storage_bucket_transformations_disabled'),
        isA<ReadFileRejected>(),
      );
      expect(classify('general_unknown_origin'), isA<ReadFileForbidden>());
    });

    test('leaves the size of a file given by path to the server', () async {
      // Arrange
      files = bucket(maximumFileSize: const Option.of(10));
      stubCreate();

      // Act
      final result = await files
          .upload(file: InputFile.fromPath(path: '/tmp/cat.png'))
          .run();

      // Assert
      expect(result.isRight(), isTrue);
    });

    for (final (type, code, matcher) in [
      ('storage_file_already_exists', 409, isA<UploadFileAlreadyExists>()),
      ('storage_invalid_file_size', 400, isA<UploadFileTooLarge>()),
      (
        'storage_file_type_unsupported',
        400,
        isA<UploadFileExtensionNotAllowed>(),
      ),
      ('user_unauthorized', 401, isA<UploadFileForbidden>()),
      (
        'storage_invalid_file',
        403,
        isA<UploadFileRejected>().having(
          (e) => e.message,
          'message',
          const Option.of('no'),
        ),
      ),
      ('general_rate_limit_exceeded', 429, isA<UploadFileRateLimited>()),
      ('general_argument_invalid', 400, isA<UploadFileRejected>()),
      ('general_unknown', 500, isA<UploadFileUnexpected>()),
    ]) {
      test('classifies $type', () async {
        // Arrange
        when(
          () => storage.createFile(
            bucketId: any(named: 'bucketId'),
            fileId: any(named: 'fileId'),
            file: any(named: 'file'),
          ),
        ).thenThrow(AppwriteException('no', code, type));

        // Act
        final failure = _left(
          await files.upload(file: _input('cat.png')).run(),
        );

        // Assert
        expect(failure, matcher);
      });
    }

    test('reports a description that cannot be read', () async {
      // Arrange
      when(
        () => storage.createFile(
          bucketId: any(named: 'bucketId'),
          fileId: any(named: 'fileId'),
          file: any(named: 'file'),
        ),
      ).thenAnswer((_) async => _file(createdAt: 'yesterday'));

      // Act
      final failure = _left(await files.upload(file: _input('cat.png')).run());

      // Assert
      expect(
        failure,
        isA<UploadFileMalformedFile>().having(
          (e) => e.failure.itemId,
          'itemId',
          'f1',
        ),
      );
    });
  });

  group('get', () {
    test('returns the description of the file', () async {
      // Arrange
      when(
        () => storage.getFile(bucketId: 'images', fileId: 'f1'),
      ).thenAnswer((_) async => _file());

      // Act
      final file = _right(
        await files.get(fileId: const _ImageId('f1')).run(),
      );

      // Assert
      expect(file.id, const _ImageId('f1'));
    });

    test('reports a file that is not there', () async {
      // Arrange
      when(
        () => storage.getFile(bucketId: 'images', fileId: 'f1'),
      ).thenThrow(AppwriteException('no', 404, 'storage_file_not_found'));

      // Act
      final failure = _left(
        await files.get(fileId: const _ImageId('f1')).run(),
      );

      // Assert
      expect(failure, isA<GetFileNotFound>());
    });
  });

  group('list', () {
    const name = StringColumn<StoredFile<_ImageId>>('name');
    const size = NumColumn<StoredFile<_ImageId>, int>('sizeOriginal');

    test('sends the filters, the order and the page and keeps files that do '
        'not decode apart', () async {
      // Arrange
      when(
        () => storage.listFiles(
          bucketId: any(named: 'bucketId'),
          queries: any(named: 'queries'),
          search: any(named: 'search'),
          total: any(named: 'total'),
        ),
      ).thenAnswer(
        (_) async => models.FileList(
          total: 7,
          files: [
            _file(),
            _file(id: 'f2', createdAt: 'bad'),
          ],
        ),
      );

      // Act
      final page = _right(
        await files
            .list(
              where: [name.startsWith('cat')],
              orderBy: [size.desc],
              search: const Option.of('cat'),
              limit: 10,
              cursorAfter: const Option.of(_ImageId('f0')),
            )
            .run(),
      );

      // Assert
      expect(page.items.map((file) => file.id), [const _ImageId('f1')]);
      expect(page.failures.single.itemId, 'f2');
      expect(page.total, const Option.of(7));
      verify(
        () => storage.listFiles(
          bucketId: 'images',
          queries: [
            Query.startsWith('name', 'cat'),
            Query.orderDesc('sizeOriginal'),
            Query.limit(10),
            Query.cursorAfter('f0'),
          ],
          search: 'cat',
          total: true,
        ),
      ).called(1);
    });

    test('has no total when it is not counted', () async {
      // Arrange
      when(
        () => storage.listFiles(
          bucketId: any(named: 'bucketId'),
          queries: any(named: 'queries'),
          total: any(named: 'total'),
        ),
      ).thenAnswer((_) async => models.FileList(total: 0, files: []));

      // Act
      final page = _right(await files.list(countTotal: false).run());

      // Assert
      expect(page.total, const Option<int>.none());
    });
  });

  group('update', () {
    test('refuses a call that changes nothing without a request', () async {
      // Act
      final failure = _left(
        await files.update(fileId: const _ImageId('f1')).run(),
      );

      // Assert
      expect(failure, isA<UpdateFileNothingToUpdate>());
      verifyZeroInteractions(storage);
    });

    test('sends the new name', () async {
      // Arrange
      when(
        () => storage.updateFile(
          bucketId: 'images',
          fileId: 'f1',
          name: 'dog.png',
        ),
      ).thenAnswer((_) async => _file());

      // Act
      final result = await files
          .update(
            fileId: const _ImageId('f1'),
            name: const Option.of('dog.png'),
          )
          .run();

      // Assert
      expect(result.isRight(), isTrue);
    });
  });

  group('delete', () {
    test('returns unit', () async {
      // Arrange
      when(
        () => storage.deleteFile(bucketId: 'images', fileId: 'f1'),
      ).thenAnswer((_) async => '');

      // Act
      final result = await files.delete(fileId: const _ImageId('f1')).run();

      // Assert
      expect(result, const Right<DeleteFileException, Unit>(unit));
    });

    test('reports a file that is not there', () async {
      // Arrange
      when(
        () => storage.deleteFile(bucketId: 'images', fileId: 'f1'),
      ).thenThrow(AppwriteException('no', 404, 'storage_file_not_found'));

      // Act
      final failure = _left(
        await files.delete(fileId: const _ImageId('f1')).run(),
      );

      // Assert
      expect(failure, isA<DeleteFileNotFound>());
    });
  });

  group('content', () {
    final bytes = Uint8List.fromList([1, 2, 3]);

    test('download, view and preview return the bytes', () async {
      // Arrange
      when(
        () => storage.getFileDownload(bucketId: 'images', fileId: 'f1'),
      ).thenAnswer((_) async => bytes);
      when(
        () => storage.getFileView(bucketId: 'images', fileId: 'f1'),
      ).thenAnswer((_) async => bytes);
      when(
        () => storage.getFilePreview(
          bucketId: 'images',
          fileId: 'f1',
          width: 100,
        ),
      ).thenAnswer((_) async => bytes);
      const id = _ImageId('f1');

      // Act
      final downloaded = await files.download(fileId: id).run();
      final viewed = await files.view(fileId: id).run();
      final previewed = await files
          .preview(
            fileId: id,
            preview: const ImagePreview(width: Option.of(100)),
          )
          .run();

      // Assert
      expect(_right(downloaded), bytes);
      expect(_right(viewed), bytes);
      expect(_right(previewed), bytes);
    });

    test('a preview with settings the server refuses is rejected', () async {
      // Arrange
      when(
        () => storage.getFilePreview(
          bucketId: 'images',
          fileId: 'f1',
          width: 99999,
        ),
      ).thenThrow(AppwriteException('no', 400, 'general_argument_invalid'));

      // Act
      final failure = _left(
        await files
            .preview(
              fileId: const _ImageId('f1'),
              preview: const ImagePreview(width: Option.of(99999)),
            )
            .run(),
      );

      // Assert
      expect(failure, isA<ReadFileRejected>());
    });
  });

  group('watch', () {
    late _MockRealtime realtime;
    late StreamController<RealtimeMessage> source;
    const size = NumColumn<StoredFile<_ImageId>, int>('sizeOriginal');

    RealtimeMessage message(String kind, {String createdAt = '2026-01-02'}) =>
        RealtimeMessage(
          events: ['buckets.images.files.f1.$kind'],
          payload: _file(createdAt: createdAt).toMap(),
          channels: const ['buckets.images.files'],
          timestamp: '',
        );

    setUp(() {
      realtime = _MockRealtime();
      source = StreamController<RealtimeMessage>.broadcast();
      when(
        () => realtime.subscribe(any(), queries: any(named: 'queries')),
      ).thenAnswer(
        (_) => RealtimeSubscription(
          close: () async {},
          unsubscribe: () async {},
          update: ({channels, queries}) async {},
          channels: const [],
          queries: const [],
          controller: source,
        ),
      );
    });

    Future<List<FileEventResult<_ImageId>>> collect(
      Stream<FileEventResult<_ImageId>> stream,
      void Function() emit,
    ) async {
      final got = <FileEventResult<_ImageId>>[];
      final listening = stream.listen(got.add);
      await pumpEventQueue();
      emit();
      await pumpEventQueue();
      await listening.cancel();
      return got;
    }

    test('turns the messages into typed events', () async {
      // Act
      final got = await collect(
        files.watch(realtime: realtime),
        () => source
          ..add(message('create'))
          ..add(message('update'))
          ..add(message('delete')),
      );

      // Assert
      expect(
        _right(got[0]),
        isA<FileCreated<_ImageId>>().having(
          (e) => e.file.name,
          'name',
          'cat.png',
        ),
      );
      expect(_right(got[1]), isA<FileUpdated<_ImageId>>());
      expect(
        _right(got[2]),
        isA<FileDeleted<_ImageId>>().having(
          (e) => e.id,
          'id',
          const _ImageId('f1'),
        ),
      );
    });

    test('reports a file that cannot be read and keeps going', () async {
      // Act
      final got = await collect(
        files.watch(realtime: realtime),
        () => source
          ..add(message('create', createdAt: 'yesterday'))
          ..add(message('create')),
      );

      // Assert
      expect(
        _left(got[0]),
        isA<WatchMalformed>().having((e) => e.failure.itemId, 'itemId', 'f1'),
      );
      expect(got[1].isRight(), isTrue);
    });

    test('subscribes to the bucket with the filters, or to one file', () async {
      // Act
      await collect(
        files.watch(realtime: realtime, where: [size.greaterThan(10)]),
        () {},
      );
      await collect(
        files.watch(
          realtime: realtime,
          fileId: const Option.of(_ImageId('f1')),
        ),
        () {},
      );

      // Assert
      final calls = verify(
        () => realtime.subscribe(
          captureAny(),
          queries: captureAny(named: 'queries'),
        ),
      ).captured;
      expect((calls[0] as List).map((c) => '$c'), ['buckets.images.files']);
      expect(calls[1], [Query.greaterThan('sizeOriginal', 10)]);
      expect((calls[2] as List).map((c) => '$c'), ['buckets.images.files.f1']);
      expect(calls[3], isEmpty);
    });
  });

  group('url', () {
    test('builds the link from the client of the storage', () {
      // Arrange
      final client = _MockClient();
      when(() => client.endPoint).thenReturn('https://example.com/v1');
      when(() => client.config).thenReturn({'project': 'p'});
      when(() => storage.client).thenReturn(client);

      // Act
      final url = files.url(
        fileId: const _ImageId('f1'),
        link: FileLink.view,
      );

      // Assert
      expect(
        '$url',
        'https://example.com/v1/storage/buckets/images/files/f1/view'
            '?project=p',
      );
    });
  });
}
