// Checks the generated bucket client against a real Appwrite server: the
// `images` bucket.
//
// The settings of the bucket change between runs, so the test reads them
// first. What depends on a setting that is off is skipped with the reason.
//
// Skipped unless APPWRITE_API_KEY is set. Uploads files of its own and
// deletes them afterwards.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

T _right<L, T>(Either<L, T> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

L _left<L, T>(Either<L, T> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

/// A red picture of 8 by 8 pixels.
final List<int> _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEklEQVR4nGP4z8CAFWEXHbQSACj/P8Fu7N9hAAAAAElFTkSuQmCC',
);

/// Opens [url] the way a browser or `Image.network` would: with no session.
/// With [apiKey] the request is made on behalf of the key instead.
Future<({int status, String type, List<int> body})> _open(
  Uri url, {
  String? apiKey,
}) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(url);
    if (apiKey != null) {
      request.headers
        ..set('X-Appwrite-Project', 'testproject')
        ..set('X-Appwrite-Key', apiKey);
    }
    final response = await request.close();
    final body = await response.fold<List<int>>(
      [],
      (all, part) => all..addAll(part),
    );
    return (
      status: response.statusCode,
      type: response.headers.contentType?.mimeType ?? '',
      body: body,
    );
  } finally {
    client.close();
  }
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  Client client() => Client()
      .setEndpoint('https://appwrite.egortabula.dev/v1')
      .setProject('testproject');
  // Realtime does not accept an API key: both clients listen as a guest.
  final realtime = Realtime(client());
  final images = PostImagesClient(
    storage: Storage(client().addHeader('X-Appwrite-Key', apiKey)),
    realtime: realtime,
  );
  final asGuest = PostImagesClient(
    storage: Storage(client()),
    realtime: realtime,
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  final publicId = PostImageId('st-$run-public');
  final privateId = PostImageId('st-$run-private');
  final name = 'sunflower-$run.png';

  InputFile picture(String filename) =>
      InputFile.fromBytes(bytes: _png, filename: filename);

  // The settings of the bucket as the server has them now.
  var fileSecurity = false;
  var readableByAnyone = false;

  setUpAll(() async {
    final settings = await _open(
      Uri.parse(
        'https://appwrite.egortabula.dev/v1/storage/buckets/'
        '${PostImagesClient.bucketId}',
      ),
      apiKey: apiKey,
    );
    final bucket =
        jsonDecode(utf8.decode(settings.body)) as Map<String, dynamic>;
    fileSecurity = bucket['fileSecurity'] as bool;
    readableByAnyone = (bucket[r'$permissions'] as List<dynamic>).contains(
      Permission.read(Role.any()),
    );
    _right(
      await images
          .uploadPostImage(
            file: picture(name),
            postImageId: Option.of(publicId),
            permissions: Option.of([Permission.read(Role.any())]),
          )
          .run(),
    );
    _right(
      await images
          .uploadPostImage(
            file: picture('private-$run.png'),
            postImageId: Option.of(privateId),
          )
          .run(),
    );
  });

  tearDownAll(() async {
    await realtime.disconnect();
    await images.deletePostImage(postImageId: publicId).run();
    await images.deletePostImage(postImageId: privateId).run();
  });

  test('an uploaded file is described with typed fields', () async {
    final file = _right(await images.getPostImage(postImageId: publicId).run());

    expect(file.id, publicId);
    expect(file.name, name);
    expect(file.mimeType, 'image/png');
    expect(file.size, _png.length);
    expect(file.permissions, [Permission.read(Role.any())]);
    expect(
      DateTime.now().toUtc().difference(file.createdAt).inMinutes.abs(),
      lessThan(10),
    );
  });

  test(
    'a file over 5 MB is uploaded in parts and reports progress',
    () async {
      final id = PostImageId('st-$run-large');
      final seen = <double>[];
      const size = 6 * 1024 * 1024;

      final uploaded = await images
          .uploadPostImage(
            file: InputFile.fromBytes(
              bytes: List.filled(size, 7),
              filename: 'large-$run.png',
            ),
            postImageId: Option.of(id),
            onProgress: Option.of((progress) => seen.add(progress.progress)),
          )
          .run();
      await images.deletePostImage(postImageId: id).run();

      expect(_right(uploaded).size, size);
      expect(seen, hasLength(2));
      expect(seen.last, 100);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'an upload broken in the middle goes on with the same id, and the '
    'chunk left out is sent too',
    () async {
      final id = PostImageId('st-$run-resumed');
      const chunk = 5 * 1024 * 1024;
      final content = Uint8List.fromList(
        List.generate(2 * chunk + 1000, (i) => (i * 31 + i ~/ 977) & 255),
      );
      final storage = Storage(client().addHeader('X-Appwrite-Key', apiKey));
      // What a broken upload leaves: the chunks go several at a time, and
      // the second of three did not make it.
      for (final start in [0, 2 * chunk]) {
        final end = start == 0 ? chunk : content.length;
        await storage.client.chunkedUpload(
          path: '/storage/buckets/${PostImagesClient.bucketId}/files',
          params: {
            'fileId': id.value,
            'file': InputFile.fromBytes(
              bytes: content.sublist(start, end),
              filename: 'resumed-$run.png',
            ),
          },
          paramName: 'file',
          idParamName: '',
          headers: {
            'X-Appwrite-Project': 'testproject',
            'content-type': 'multipart/form-data',
            'x-appwrite-id': id.value,
            'content-range': 'bytes $start-${end - 1}/${content.length}',
          },
        );
      }
      final seen = <double>[];
      Future<Either<UploadFileException, PostImageFile>> upload() => images
          .uploadPostImage(
            file: InputFile.fromBytes(
              bytes: content,
              filename: 'resumed-$run.png',
            ),
            postImageId: Option.of(id),
            onProgress: Option.of((progress) => seen.add(progress.progress)),
          )
          .run();

      final resumed = await upload();
      final stored = await images.downloadPostImage(postImageId: id).run();
      final again = await upload();
      await images.deletePostImage(postImageId: id).run();

      expect(_right(resumed).size, content.length);
      expect(listEquals(_right(stored), content), isTrue);
      expect(_right(again).id, id);
      expect(seen, [100, 100]);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test('an id that is taken is reported as AlreadyExists', () async {
    final failure = _left(
      await images
          .uploadPostImage(
            file: picture(name),
            postImageId: Option.of(publicId),
          )
          .run(),
    );

    expect(failure, isA<UploadFileAlreadyExists>());
  });

  test('the list filters by typed fields, sorts and searches', () async {
    final mine = PostImageFields.id.isIn([publicId, privateId]);

    final byName = _right(
      await images
          .getPostImages(
            where: [mine, PostImageFields.name.startsWith('sunflower-')],
          )
          .run(),
    );
    final bySize = _right(
      await images
          .getPostImages(
            where: [
              mine,
              PostImageFields.size.equal(_png.length),
              PostImageFields.mimeType.equal('image/png'),
            ],
            orderBy: [PostImageFields.name.asc],
          )
          .run(),
    );
    // The search splits names into words at hyphens and dots.
    final found = _right(
      await images.getPostImages(search: const Option.of('sunflower')).run(),
    );
    final onePerPage = _right(
      await images
          .getPostImages(where: [mine], limit: 1, countTotal: false)
          .run(),
    );

    expect(byName.items.map((file) => file.id), [publicId]);
    expect(bySize.items.map((file) => file.id), [privateId, publicId]);
    expect(bySize.total, const Option.of(2));
    expect(found.items.map((file) => file.id), [publicId]);
    expect(onePerPage.items, hasLength(1));
    expect(onePerPage.total, const Option<int>.none());
  });

  test('a file is renamed and its permissions are replaced', () async {
    final id = PostImageId('st-$run-update');
    _right(
      await images
          .uploadPostImage(
            file: picture('before.png'),
            postImageId: Option.of(id),
          )
          .run(),
    );

    final renamed = _right(
      await images
          .updatePostImage(
            postImageId: id,
            name: const Option.of('after.png'),
            permissions: Option.of([Permission.read(Role.users())]),
          )
          .run(),
    );
    final nothing = _left(await images.updatePostImage(postImageId: id).run());
    await images.deletePostImage(postImageId: id).run();

    expect(renamed.name, 'after.png');
    expect(renamed.permissions, [Permission.read(Role.users())]);
    expect(nothing, isA<UpdateFileNothingToUpdate>());
  });

  test('download and view return the bytes that were uploaded', () async {
    final downloaded = _right(
      await images.downloadPostImage(postImageId: publicId).run(),
    );
    final viewed = _right(
      await images.viewPostImage(postImageId: publicId).run(),
    );

    expect(downloaded, _png);
    expect(viewed, _png);
  });

  test('a preview is rendered with the typed settings', () async {
    final preview = _right(
      await images
          .previewPostImage(
            postImageId: publicId,
            preview: const ImagePreview(
              width: Option.of(4),
              height: Option.of(4),
              output: Option.of(ImageFormat.webp),
            ),
          )
          .run(),
    );
    final refused = _left(
      await images
          .previewPostImage(
            postImageId: publicId,
            preview: const ImagePreview(width: Option.of(99999)),
          )
          .run(),
    );

    // A WebP file starts with RIFF....WEBP.
    expect(ascii.decode(preview.sublist(0, 4)), 'RIFF');
    expect(ascii.decode(preview.sublist(8, 12)), 'WEBP');
    expect(refused, isA<ReadFileRejected>());
  });

  test('the direct links lead to the file', () async {
    final view = await _open(
      images.viewUrl(postImageId: publicId),
      apiKey: apiKey,
    );
    final download = await _open(
      images.downloadUrl(postImageId: publicId),
      apiKey: apiKey,
    );
    final preview = await _open(
      images.previewUrl(
        postImageId: publicId,
        preview: const ImagePreview(
          width: Option.of(4),
          output: Option.of(ImageFormat.webp),
        ),
      ),
      apiKey: apiKey,
    );

    expect(view.status, 200);
    expect(view.type, 'image/png');
    expect(view.body, _png);
    expect(download.status, 200);
    expect(download.body, _png);
    expect(preview.status, 200);
    expect(preview.type, 'image/webp');
  });

  test('with file security on, a file anyone may read opens by link '
      'without a session, and a private one looks missing', () async {
    if (!fileSecurity) {
      markTestSkipped('file security is off on the bucket');
      return;
    }
    final view = await _open(images.viewUrl(postImageId: publicId));
    final preview = await _open(
      images.previewUrl(
        postImageId: publicId,
        preview: const ImagePreview(
          width: Option.of(4),
          output: Option.of(ImageFormat.webp),
        ),
      ),
    );
    final read = await asGuest.getPostImage(postImageId: publicId).run();
    final hidden = await _open(images.viewUrl(postImageId: privateId));
    final hiddenRead = _left(
      await asGuest.getPostImage(postImageId: privateId).run(),
    );
    final hiddenBytes = _left(
      await asGuest.downloadPostImage(postImageId: privateId).run(),
    );

    expect(view.status, 200);
    expect(view.type, 'image/png');
    expect(view.body, _png);
    expect(preview.status, 200);
    expect(preview.type, 'image/webp');
    expect(_right(read).id, publicId);
    if (readableByAnyone) return;
    expect(hidden.status, 404);
    expect(hiddenRead, isA<GetFileNotFound>());
    expect(hiddenBytes, isA<ReadFileNotFound>());
  });

  test('with file security off, a guest who may not read the bucket is '
      'refused, by link and by client', () async {
    if (fileSecurity || readableByAnyone) {
      markTestSkipped(
        'file security is on, or the bucket lets anyone read',
      );
      return;
    }
    // `read("any")` on the file opens nothing in this mode.
    final link = await _open(images.viewUrl(postImageId: publicId));
    final read = _left(await asGuest.getPostImage(postImageId: publicId).run());
    final bytes = _left(
      await asGuest.downloadPostImage(postImageId: publicId).run(),
    );
    final listed = _left(await asGuest.getPostImages().run());

    expect(link.status, 401);
    expect(read, isA<GetFileForbidden>());
    expect(bytes, isA<ReadFileForbidden>());
    expect(listed, isA<GetFilesForbidden>());
  });

  // A client that knows nothing of the limits of the bucket, so that its
  // requests reach the server.
  final unchecked = BucketFiles<PostImageId>(
    storage: Storage(client().addHeader('X-Appwrite-Key', apiKey)),
    bucketId: PostImagesClient.bucketId,
    toId: PostImageId.new,
  );

  /// Deletes [uploaded] if the server accepted what it should have refused.
  Future<void> cleanUp(Either<Object, PostImageFile> uploaded) =>
      uploaded.match(
        (_) async {},
        (file) => images.deletePostImage(postImageId: file.id).run(),
      );

  test('an extension the bucket does not accept is refused before the '
      'request, and by the server itself', () async {
    if (PostImagesClient.allowedExtensions.isEmpty) {
      markTestSkipped('the bucket accepts any extension');
      return;
    }
    final early = _left(
      await images.uploadPostImage(file: picture('notes-$run.pdf')).run(),
    );
    final late = await unchecked.upload(file: picture('notes-$run.pdf')).run();
    await cleanUp(late);

    expect(
      early,
      isA<UploadFileExtensionNotAllowed>().having(
        (e) => e.extension,
        'extension',
        'pdf',
      ),
    );
    expect(_left(late), isA<UploadFileExtensionNotAllowed>());
  });

  test('bytes larger than the bucket allows are refused before the '
      'request', () async {
    final tooLarge = _left(
      await images
          .uploadPostImage(
            file: InputFile.fromBytes(
              bytes: List.filled(PostImagesClient.maximumFileSize + 1, 7),
              filename: 'huge-$run.png',
            ),
          )
          .run(),
    );

    expect(
      tooLarge,
      isA<UploadFileTooLarge>().having(
        (e) => e.limit,
        'limit',
        const Option.of(PostImagesClient.maximumFileSize),
      ),
    );
  });

  test(
    'a file too large is refused by the server itself',
    () async {
      if (PostImagesClient.maximumFileSize > 12 * 1024 * 1024) {
        markTestSkipped(
          'the limit of the bucket is too high to upload past it in a test',
        );
        return;
      }
      final large = File(
        '${Directory.systemTemp.createTempSync('appwrite').path}/huge-$run.png',
      )..writeAsBytesSync(List.filled(PostImagesClient.maximumFileSize + 1, 7));

      // A file given by path: the generated client leaves its size to the
      // server.
      final tooLarge = await images
          .uploadPostImage(file: InputFile.fromPath(path: large.path))
          .run();
      large.deleteSync();
      await cleanUp(tooLarge);

      expect(_left(tooLarge), isA<UploadFileTooLarge>());
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test('a file that does not exist is reported as NotFound', () async {
    final missing = PostImageId('st-$run-missing');

    expect(
      _left(await images.getPostImage(postImageId: missing).run()),
      isA<GetFileNotFound>(),
    );
    expect(
      _left(await images.deletePostImage(postImageId: missing).run()),
      isA<DeleteFileNotFound>(),
    );
    expect(
      _left(
        await images
            .updatePostImage(
              postImageId: missing,
              name: const Option.of('x.png'),
            )
            .run(),
      ),
      isA<UpdateFileNotFound>(),
    );
  });

  test(
    'a post keeps the id of its image with the type of the bucket',
    () async {
      final tablesDB = TablesDB(client().addHeader('X-Appwrite-Key', apiKey));
      final posts = PostsClient(
        tablesDB: tablesDB,
        realtime: Realtime(tablesDB.client),
      );
      final postId = PostId('st-$run-post');

      final created = _right(
        await posts
            .createPost(
              payload: PostCreatePayload(
                title: 'With image $run',
                views: 1,
                likes: 0,
                type: PostType.image,
                imageId: Option.of(publicId),
              ),
              postId: Option.of(postId),
            )
            .run(),
      );
      final found = _right(
        await posts.getPosts(where: [PostFields.imageId.equal(publicId)]).run(),
      );
      final cleared = _right(
        await posts
            .updatePost(
              postId: postId,
              payload: const PostUpdatePayload(
                imageId: Option.of(Option.none()),
              ),
            )
            .run(),
      );
      await posts.deletePost(postId: postId).run();

      final stored = created.imageId.getOrElse(
        () => fail('the post has no image'),
      );
      final picture = await _open(
        images.viewUrl(postImageId: stored),
        apiKey: apiKey,
      );
      expect(stored, publicId);
      expect(picture.body, _png);
      expect(found.items.map((post) => post.id), [postId]);
      expect(cleared.imageId, const Option<PostImageId>.none());
    },
  );

  test('with file security on, the events of a file anyone may read arrive '
      'typed, and a private file sends none', () async {
    if (!fileSecurity) {
      markTestSkipped('file security is off on the bucket');
      return;
    }
    final watchedId = PostImageId('st-$run-watched');
    final hiddenId = PostImageId('st-$run-hidden');
    final all = <FileEventResult<PostImageId>>[];
    final large = <FileEventResult<PostImageId>>[];
    final one = <FileEventResult<PostImageId>>[];
    final subscriptions = [
      images
          .watchPostImages(
            where: [PostImageFields.name.equal('watched-$run.png')],
          )
          .listen(all.add),
      images
          .watchPostImages(where: [PostImageFields.size.greaterThan(1000)])
          .listen(large.add),
      images.watchPostImage(postImageId: watchedId).listen(one.add),
    ];
    await Future<void>.delayed(const Duration(seconds: 2));

    _right(
      await images
          .uploadPostImage(
            file: picture('watched-$run.png'),
            postImageId: Option.of(watchedId),
            permissions: Option.of([Permission.read(Role.any())]),
          )
          .run(),
    );
    _right(
      await images
          .uploadPostImage(
            file: picture('watched-$run.png'),
            postImageId: Option.of(hiddenId),
          )
          .run(),
    );
    _right(
      await images
          .updatePostImage(
            postImageId: watchedId,
            name: Option.of('renamed-$run.png'),
          )
          .run(),
    );
    _right(await images.deletePostImage(postImageId: watchedId).run());
    _right(await images.deletePostImage(postImageId: hiddenId).run());
    await Future<void>.delayed(const Duration(seconds: 2));
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }

    // The filter is by name, so the rename and what follows do not match.
    expect(
      _right(all.single),
      isA<FileCreated<PostImageId>>()
          .having((e) => e.file.id, 'id', watchedId)
          .having((e) => e.file.mimeType, 'mimeType', 'image/png')
          .having((e) => e.file.size, 'size', _png.length),
    );
    expect(large, isEmpty);
    expect(one.map(_right), [
      isA<FileCreated<PostImageId>>(),
      isA<FileUpdated<PostImageId>>().having(
        (e) => e.file.name,
        'name',
        'renamed-$run.png',
      ),
      isA<FileDeleted<PostImageId>>().having((e) => e.id, 'id', watchedId),
    ]);
  });

  test('files are listed and watched by folder', () async {
    // `_` stands for any character in a pattern of the database: the folder
    // must still be matched letter by letter.
    final top = PostImageFolder.covers.inside('st_$run');
    final folders = {
      PostImageId('st-$run-in-top'): top,
      PostImageId('st-$run-in-sub'): top.inside('sub'),
      PostImageId('st-$run-in-near'): PostImageFolder.covers.inside('st-$run'),
      PostImageId('st-$run-in-next'): PostImageFolder.covers.inside(
        'st_${run}0',
      ),
      PostImageId('st-$run-in-root'): PostImageFolder.root,
    };
    final [inTop, inSub, _, _, inRoot] = folders.keys.toList();
    addTearDown(() async {
      for (final id in folders.keys) {
        await images.deletePostImage(postImageId: id).run();
      }
    });
    Future<List<PostImageId>> idsWhere(
      ColumnFilter<PostImageFile> filter,
    ) async => [
      for (final file in _right(
        await images
            .getPostImages(
              where: [filter, PostImageFields.id.isIn(folders.keys.toList())],
              orderBy: [PostImageFields.folder.asc],
            )
            .run(),
      ).items)
        file.id,
    ];
    final events = <FileEventResult<PostImageId>>[];
    final subscription = images
        .watchPostImages(where: [PostImageFields.folder.equal(top)])
        .listen(events.add);
    await Future<void>.delayed(const Duration(seconds: 2));

    for (final MapEntry(key: id, value: folder) in folders.entries) {
      final file = _right(
        await images
            .uploadPostImage(
              file: picture('folder-$run.png'),
              postImageId: Option.of(id),
              folder: Option.of(folder),
              permissions: Option.of([Permission.read(Role.any())]),
            )
            .run(),
      );
      expect(file.folder, folder);
    }
    await Future<void>.delayed(const Duration(seconds: 2));
    await subscription.cancel();

    expect(await idsWhere(PostImageFields.folder.equal(top)), [inTop]);
    expect(await idsWhere(PostImageFields.folder.within(top)), [inTop, inSub]);
    expect(
      await idsWhere(PostImageFields.folder.equal(PostImageFolder.root)),
      [inRoot],
    );
    expect(
      await idsWhere(PostImageFields.folder.within(PostImageFolder.covers)),
      hasLength(4),
    );
    expect(
      await idsWhere(PostImageFields.folder.within(PostImageFolder.root)),
      hasLength(5),
    );
    if (fileSecurity || readableByAnyone) {
      expect(
        [
          for (final event in events)
            switch (_right(event)) {
              FileCreated(:final file) => file.id,
              final other => fail('unexpected $other'),
            },
        ],
        [inTop],
      );
    }
  });

  test('a guest uploads into a bucket that lets anyone create', () async {
    final id = PostImageId('st-$run-guest');

    final uploaded = await asGuest
        .uploadPostImage(file: picture('guest.png'), postImageId: Option.of(id))
        .run();
    await images.deletePostImage(postImageId: id).run();

    expect(_right(uploaded).id, id);
  });
}
