import 'dart:typed_data';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

extension type const _FileId(String value) implements Object {}

Map<String, dynamic> _file({String id = 'f1', String folder = ''}) => {
  r'$id': id,
  'bucketId': 'images',
  r'$createdAt': '2026-12-09T10:00:00.000+00:00',
  r'$updatedAt': '2026-12-09T10:00:00.000+00:00',
  r'$permissions': ['read("any")'],
  'name': 'a.png',
  'folder': folder,
  'key': '',
  'signature': 'abc',
  'mimeType': 'image/png',
  'sizeOriginal': 10,
  'sizeActual': 10,
  'chunksTotal': 1,
  'chunksUploaded': 1,
  'encryption': false,
  'compression': 'none',
};

Map<String, dynamic> _bucket() => {
  r'$id': 'b1',
  r'$createdAt': '2026-12-09T10:00:00.000+00:00',
  r'$updatedAt': '2026-12-09T10:00:00.000+00:00',
  r'$permissions': ['read("any")'],
  'fileSecurity': true,
  'name': 'Bucket',
  'description': 'd',
  'enabled': true,
  'maximumFileSize': 1000,
  'allowedFileExtensions': ['png'],
  'compression': 'gzip',
  'encryption': false,
  'antivirus': false,
  'transformations': true,
  'stripMetadata': false,
  'totalSize': 0,
};

class _FakeStorage implements Storage {
  final calls = <String>[];
  Map<String, dynamic> bucket = _bucket();

  @override
  final Client client = Client()
      .setEndpoint('https://example.com/v1')
      .setProject('p1');

  @override
  Future<models.File> createFile({
    required String bucketId,
    required String fileId,
    required InputFile file,
    List<String>? permissions,
    String? folder,
    void Function(UploadProgress)? onProgress,
  }) async {
    calls.add('upload $bucketId $fileId ${file.filename} $folder');
    return models.File.fromMap(_file(id: fileId, folder: folder ?? ''));
  }

  @override
  Future<models.FileList> listFiles({
    required String bucketId,
    List<String>? queries,
    String? search,
    bool? total,
  }) async {
    calls.add('list $bucketId ${queries?.length} $search');
    return models.FileList.fromMap({
      'total': 1,
      'files': [_file()],
    });
  }

  @override
  Future<Uint8List> getFileDownload({
    required String bucketId,
    required String fileId,
    String? token,
  }) async {
    calls.add('download $bucketId $fileId');
    return Uint8List.fromList([1, 2]);
  }

  @override
  Future<models.Bucket> getBucket({required String bucketId}) async {
    calls.add('getBucket $bucketId');
    return models.Bucket.fromMap(bucket);
  }

  @override
  Future<models.Bucket> updateBucket({
    required String bucketId,
    required String name,
    List<String>? permissions,
    bool? fileSecurity,
    bool? enabled,
    int? maximumFileSize,
    List<String>? allowedFileExtensions,
    Compression? compression,
    bool? encryption,
    bool? antivirus,
    bool? transformations,
    String? description,
    bool? stripMetadata,
  }) async {
    calls.add(
      'updateBucket $bucketId $name $enabled $maximumFileSize '
      '${allowedFileExtensions?.join(',')} ${compression?.value} $encryption '
      '$antivirus $fileSecurity $description',
    );
    bucket = {
      ...bucket,
      'name': name,
      'enabled': enabled,
      'maximumFileSize': maximumFileSize,
    };
    return models.Bucket.fromMap(bucket);
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

BucketFiles<_FileId> _files(
  _FakeStorage storage, {
  List<String> allowedExtensions = const [],
  Option<int> maximumFileSize = const Option.none(),
}) => BucketFiles(
  storage: storage,
  bucketId: 'images',
  toId: _FileId.new,
  allowedExtensions: allowedExtensions,
  maximumFileSize: maximumFileSize,
);

void main() {
  group('BucketFiles', () {
    test('uploads into a folder and reads the file back', () async {
      // Arrange
      final storage = _FakeStorage();

      // Act
      final file = await _files(storage)
          .upload(
            file: InputFile.fromBytes(bytes: [1, 2, 3], filename: 'a.png'),
            fileId: const Some(_FileId('f9')),
            folder: const Some('covers/'),
          )
          .run();

      // Assert
      final stored = file.getOrElse((failure) => fail('$failure'));
      expect(stored.id, const _FileId('f9'));
      expect(stored.folder, 'covers/');
      expect(storage.calls, ['upload images f9 a.png covers/']);
    });

    test('refuses a file the bucket would refuse, before sending it', () async {
      // Arrange
      final storage = _FakeStorage();
      final files = _files(
        storage,
        allowedExtensions: ['png'],
        maximumFileSize: const Some(2),
      );

      // Act
      final pdf = await files
          .upload(
            file: InputFile.fromBytes(bytes: [1], filename: 'a.pdf'),
          )
          .run();
      final big = await files
          .upload(
            file: InputFile.fromBytes(bytes: [1, 2, 3], filename: 'a.png'),
          )
          .run();

      // Assert
      expect(pdf.getLeft().toNullable(), isA<UploadFileExtensionNotAllowed>());
      expect(big.getLeft().toNullable(), isA<UploadFileTooLarge>());
      expect(storage.calls, isEmpty);
    });

    test('lists a page and downloads the content', () async {
      // Arrange
      final storage = _FakeStorage();
      final files = _files(storage);

      // Act
      final page = await files.list(search: const Some('a')).run();
      final bytes = await files.download(fileId: const _FileId('f1')).run();

      // Assert
      expect(
        page.map((list) => list.items.single.id).toNullable(),
        const _FileId('f1'),
      );
      expect(bytes.toNullable(), [1, 2]);
      expect(storage.calls, ['list images 1 a', 'download images f1']);
    });

    test('builds a link from the endpoint and the project of the client', () {
      // Act
      final url = _files(_FakeStorage()).url(
        fileId: const _FileId('f1'),
        link: FileLink.preview,
        preview: const ImagePreview(width: Some(100)),
      );

      // Assert
      expect(
        '$url',
        'https://example.com/v1/storage/buckets/images/files/f1/preview'
            '?project=p1&width=100',
      );
    });

    test('a missing bucket is told from a missing file', () {
      final bucket = AppwriteException('No', 404, 'storage_bucket_not_found');
      expect(
        getFileExceptionOf(bucket, StackTrace.current),
        isA<GetFileNotFound>(),
      );
      expect(
        uploadFileExceptionOf(bucket, StackTrace.current),
        isA<UploadFileRejected>(),
      );
      expect(
        getFilesExceptionOf(bucket, StackTrace.current),
        isA<GetFilesRejected>(),
      );
    });
  });

  group('ProjectBuckets', () {
    test('reads a bucket with its settings', () async {
      // Act
      final bucket = await ProjectBuckets(
        storage: _FakeStorage(),
      ).get('b1').run();

      // Assert
      final read = bucket.getOrElse((failure) => fail('$failure'));
      expect(read.compression, Compression.gzip);
      expect(read.allowedExtensions, ['png']);
      expect(read.maximumFileSize, 1000);
    });

    test('an update keeps the settings it is not given', () async {
      // Arrange
      final storage = _FakeStorage();

      // Act
      final bucket = await ProjectBuckets(
        storage: storage,
      ).update('b1', enabled: const Some(false)).run();

      // Assert
      expect(bucket.map((read) => read.enabled).toNullable(), isFalse);
      expect(storage.calls, [
        'getBucket b1',
        'updateBucket b1 Bucket false 1000 png gzip false false true d',
      ]);
    });

    test('the errors of buckets are classified', () {
      expect(
        getBucketExceptionOf(
          AppwriteException('No', 404, 'storage_bucket_not_found'),
          StackTrace.current,
        ),
        isA<GetBucketNotFound>(),
      );
      expect(
        createBucketExceptionOf(
          AppwriteException('Taken', 409, 'storage_bucket_already_exists'),
          StackTrace.current,
        ),
        isA<CreateBucketAlreadyExists>(),
      );
      expect(
        updateBucketExceptionOf(
          AppwriteException('Bad', 400, 'general_argument_invalid'),
          StackTrace.current,
        ),
        isA<UpdateBucketRejected>(),
      );
    });
  });
}
