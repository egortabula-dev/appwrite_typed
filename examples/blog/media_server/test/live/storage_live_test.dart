// The generated client of the `images` bucket and ProjectBuckets against
// the test server, through dart_appwrite, as a function would use them.
//
// Skipped unless APPWRITE_API_KEY is set. The test uploads files of its own,
// `frl389_<random>_…`, into `images`, a token for it, and a bucket
// `frl389_<random>`; it deletes them all at the end.
@Timeout(Duration(minutes: 2))
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart';
import 'package:fpdart/fpdart.dart';
import 'package:media_server/media_server.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

final String _suffix = Random().nextInt(1 << 32).toRadixString(36);
final String _bucket = 'frl389_$_suffix';
final PostImageId _imageId = PostImageId('frl389_${_suffix}_a');

/// A red picture of 8 by 8 pixels.
final List<int> _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEklEQVR4nGP4z8CAFWEXHbQSACj/P8Fu7N9hAAAAAElFTkSuQmCC',
);

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).fold((failure) => failure, (value) => fail('$value'));

/// The status a guest gets for [url]: no session, no key.
Future<int> _status(Uri url) async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(url)).close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close();
  }
}

void main() {
  late Storage storage;
  late PostImagesClient images;
  late ProjectBuckets buckets;
  late Tokens tokens;
  final madeTokens = <FileTokenId>[];
  var uploaded = false;
  var made = false;

  setUpAll(() {
    if (_key == null) return;
    final server = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
    );
    storage = Storage(server.client);
    tokens = Tokens(server.client);
    images = PostImagesClient(storage: storage, tokens: tokens);
    buckets = ProjectBuckets(storage: storage);
  });

  tearDownAll(() async {
    // Deleting a file leaves its tokens.
    for (final id in madeTokens) {
      try {
        await tokens.delete(tokenId: id.value);
      } on AppwriteException catch (error) {
        if (error.code != 404) rethrow;
      }
    }
    if (uploaded) {
      try {
        await storage.deleteFile(bucketId: 'images', fileId: _imageId.value);
      } on AppwriteException catch (error) {
        if (error.code != 404) rethrow;
      }
    }
    if (made) {
      try {
        await storage.deleteBucket(bucketId: _bucket);
      } on AppwriteException catch (error) {
        if (error.code != 404) rethrow;
      }
    }
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    group('the files of `images`', () {
      test('uploads into a folder and reads the file back', () async {
        // Act
        final file = await _value(
          images.uploadPostImage(
            file: InputFile.fromBytes(bytes: _png, filename: 'red.png'),
            postImageId: Some(_imageId),
            folder: const Some('frl389/'),
          ),
        );
        uploaded = true;
        final read = await _value(images.getPostImage(postImageId: _imageId));

        // Assert
        expect(file.id, _imageId);
        expect(read.name, 'red.png');
        expect(read.mimeType, 'image/png');
        expect(read.size, _png.length);
        expect(read.folder, 'frl389/');
      });

      test('finds it by name, renames it, reads its content', () async {
        // Act
        final page = await _value(
          images.getPostImages(
            where: [
              PostImageFields.id.equal(_imageId),
              PostImageFields.folder.equal('frl389'),
            ],
            search: const Some('red'),
          ),
        );
        final renamed = await _value(
          images.updatePostImage(
            postImageId: _imageId,
            name: const Some('renamed.png'),
          ),
        );
        final downloaded = await _value(
          images.downloadPostImage(postImageId: _imageId),
        );
        final viewed = await _value(
          images.viewPostImage(postImageId: _imageId),
        );
        final preview = await _value(
          images.previewPostImage(
            postImageId: _imageId,
            preview: const ImagePreview(
              width: Some(4),
              output: Some(ImageFormat.png),
            ),
          ),
        );

        // Assert
        expect(page.items.map((file) => file.id), [_imageId]);
        expect(renamed.name, 'renamed.png');
        expect(downloaded, _png);
        expect(viewed, _png);
        expect(preview.take(4), [0x89, 0x50, 0x4e, 0x47]);
      });

      test('gives a link with the endpoint and the project', () {
        // Act
        final url = images.viewUrl(postImageId: _imageId);

        // Assert
        expect(
          '$url',
          '$_endpoint/storage/buckets/images/files/${_imageId.value}/view'
              '?project=$_project',
        );
      });

      test('a token opens the file to a guest, until it is deleted', () async {
        // Act
        final token = await _value(
          images.createPostImageToken(postImageId: _imageId),
        );
        madeTokens.add(token.id);
        final withToken = await _status(
          images.viewUrl(postImageId: _imageId, token: Some(token.secret)),
        );
        final without = await _status(images.viewUrl(postImageId: _imageId));
        final listed = await _value(
          images.getPostImageTokens(postImageId: _imageId),
        );
        final later = DateTime.now().toUtc().add(const Duration(days: 1));
        final dated = await _value(
          images.updatePostImageToken(
            tokenId: token.id,
            expiresAt: Some(later),
          ),
        );
        final past = await _failure(
          images.updatePostImageToken(
            tokenId: token.id,
            expiresAt: Some(DateTime.utc(2020)),
          ),
        );
        await _value(images.deletePostImageToken(tokenId: token.id));
        final gone = await _failure(
          images.getPostImageToken(tokenId: token.id),
        );
        final deleted = await _status(
          images.viewUrl(postImageId: _imageId, token: Some(token.secret)),
        );

        // Assert
        expect(token.bucketId, 'images');
        expect(token.fileId, _imageId);
        expect(token.expiresAt, const None());
        expect(withToken, 200);
        expect(without, 404);
        expect(listed.items.map((each) => each.id), [token.id]);
        expect(
          dated.expiresAt.map((at) => at.difference(later).inSeconds.abs()),
          const Some(0),
        );
        expect(past, isA<UpdateFileTokenRejected>());
        expect(gone, isA<GetFileTokenNotFound>());
        expect(deleted, isNot(200));
      });

      test('a token for a file that is not there is not found', () async {
        // Act
        final failure = await _failure(
          images.createPostImageToken(
            postImageId: PostImageId('frl389_${_suffix}_missing'),
          ),
        );

        // Assert
        expect(failure, isA<CreateFileTokenNotFound>());
      });

      test('deletes the file, after which it is not found', () async {
        // Act
        await _value(images.deletePostImage(postImageId: _imageId));
        final failure = await _failure(
          images.getPostImage(postImageId: _imageId),
        );

        // Assert
        expect(failure, isA<GetFileNotFound>());
      });
    });

    group('ProjectBuckets', () {
      test('makes a bucket with its settings, once', () async {
        // Act
        final bucket = await _value(
          buckets.create(
            id: Some(_bucket),
            name: 'FRL-389',
            description: const Some('Made by a live test'),
            fileSecurity: const Some(true),
            maximumFileSize: const Some(1000),
            allowedExtensions: const Some(['png']),
            compression: const Some(Compression.gzip),
            encryption: const Some(false),
            antivirus: const Some(false),
          ),
        );
        made = true;
        final again = await _failure(
          buckets.create(id: Some(_bucket), name: 'FRL-389'),
        );

        // Assert
        expect(bucket.id, _bucket);
        expect(bucket.maximumFileSize, 1000);
        expect(bucket.allowedExtensions, ['png']);
        expect(bucket.compression, Compression.gzip);
        expect(bucket.encryption, isFalse);
        expect(bucket.antivirus, isFalse);
        expect(bucket.fileSecurity, isTrue);
        expect(again, isA<CreateBucketAlreadyExists>());
      });

      test('finds it, and reads it', () async {
        // Act
        final page = await _value(buckets.list(search: Some(_bucket)));
        final read = await _value(buckets.get(_bucket));

        // Assert
        expect(page.items.map((bucket) => bucket.id), [_bucket]);
        expect(read.description, 'Made by a live test');
      });

      test('an update keeps the settings it is not given', () async {
        // Act
        final bucket = await _value(
          buckets.update(_bucket, name: const Some('FRL-389 renamed')),
        );

        // Assert
        expect(bucket.name, 'FRL-389 renamed');
        expect(bucket.maximumFileSize, 1000);
        expect(bucket.allowedExtensions, ['png']);
        expect(bucket.compression, Compression.gzip);
        expect(bucket.encryption, isFalse);
        expect(bucket.antivirus, isFalse);
        expect(bucket.fileSecurity, isTrue);
      });

      test(
        'serves its files by id, and the server checks the extension',
        () async {
          // Arrange
          final files = BucketFiles<String>(
            storage: storage,
            bucketId: _bucket,
            toId: (id) => id,
          );

          // Act
          final png = await _value(
            files.upload(
              file: InputFile.fromBytes(bytes: _png, filename: 'red.png'),
            ),
          );
          final text = await _failure(
            files.upload(
              file: InputFile.fromBytes(bytes: [65], filename: 'note.txt'),
            ),
          );

          // Assert
          expect(png.name, 'red.png');
          expect(text, isA<UploadFileExtensionNotAllowed>());
        },
      );

      test('a disabled bucket still serves the API key', () async {
        // Arrange
        final files = BucketFiles<String>(
          storage: storage,
          bucketId: _bucket,
          toId: (id) => id,
        );

        // Act
        final bucket = await _value(
          buckets.update(_bucket, enabled: const Some(false)),
        );
        final page = await files.list().run();

        // Assert
        expect(bucket.enabled, isFalse);
        expect(
          page.map((list) => list.items.length),
          const Right<Object, int>(1),
        );
      });

      test('deletes the bucket; its files are gone with it', () async {
        // Arrange
        final files = BucketFiles<String>(
          storage: storage,
          bucketId: _bucket,
          toId: (id) => id,
        );

        // Act
        await _value(buckets.delete(_bucket));
        final get = await _failure(buckets.get(_bucket));
        final file = await _failure(files.get(fileId: 'anything'));
        final upload = await _failure(
          files.upload(
            file: InputFile.fromBytes(bytes: _png, filename: 'red.png'),
          ),
        );
        final again = await _failure(buckets.delete(_bucket));

        // Assert
        expect(get, isA<GetBucketNotFound>());
        expect(file, isA<GetFileNotFound>());
        expect(upload, isA<UploadFileRejected>());
        expect(again, isA<DeleteBucketNotFound>());
      });
    });
  });
}
