// Checks the named streams of the spec against a real Appwrite server:
// `watchPopularPosts` (a required and an optional parameter) and
// `watchPinnedOrRatedPosts` (an `or` group) and `watchLowRatedPosts` (`<` on
// a column that may have no value).
//
// Realtime does not accept an API key: the streams are listened to as a
// guest, which works because the `posts` table lets anyone read. The rows are
// written with the key.
//
// Skipped unless APPWRITE_API_KEY is set. Creates posts of its own and
// deletes them afterwards.

import 'dart:async';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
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

typedef _Event = RowEventResult<PostId, PostEventDocument>;

/// Listens to a stream of events and keeps the ids of the rows created.
class _Listener {
  _Listener(Stream<_Event> stream, this._ours) {
    _subscription = stream.listen((result) {
      if (_right(result) case RowCreated(:final row) when _ours(row.id)) {
        created.add(row.id);
      }
    });
  }

  final bool Function(PostId id) _ours;
  final created = <PostId>{};
  late final StreamSubscription<_Event> _subscription;

  Future<void> cancel() => _subscription.cancel();
}

Future<void> _settle() => Future<void>.delayed(const Duration(seconds: 2));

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
  final tablesDB = TablesDB(client().addHeader('X-Appwrite-Key', apiKey));
  final realtime = Realtime(client());
  final posts = PostsClient(
    tablesDB: tablesDB,
    databaseId: 'production',
    realtime: realtime,
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  final prefix = 'st-$run-';
  bool ours(PostId id) => id.value.startsWith(prefix);
  var counter = 0;
  final created = <PostId>[];

  Future<PostId> create({
    int views = 1,
    PostType type = PostType.text,
    bool? isPinned,
    double? rating,
  }) async {
    final id = PostId('$prefix${counter++}');
    created.add(id);
    _right(
      await posts
          .createPost(
            payload: PostCreatePayload(
              title: 'Stream',
              views: views,
              likes: 0,
              type: type,
              isPinned: Option.fromNullable(isPinned),
              rating: Option.fromNullable(rating),
            ),
            postId: Option.of(id),
          )
          .run(),
    );
    return id;
  }

  tearDownAll(() async {
    for (final id in created) {
      await posts.deletePost(postId: id).run();
    }
    await realtime.disconnect();
  });

  test('a stream sends the rows that pass its filters, and leaves out an '
      'optional filter not given', () async {
    // Arrange
    const least = 1000000;
    final every = _Listener(posts.watchPopularPosts(minViews: least), ours);
    final videos = _Listener(
      posts.watchPopularPosts(
        minViews: least,
        type: const Option.of(PostType.video),
      ),
      ours,
    );
    await _settle();

    // Act
    final text = await create(views: least);
    final video = await create(views: least + 1, type: PostType.video);
    await create(views: least - 1, type: PostType.video);
    await _settle();

    // Assert
    expect(every.created, {text, video});
    expect(videos.created, {video});
    await every.cancel();
    await videos.cancel();
  });

  test('a group sends the rows that pass any of its filters', () async {
    // Arrange
    final listener = _Listener(
      posts.watchPinnedOrRatedPosts(minRating: 4.5),
      ours,
    );
    await _settle();

    // Act
    final pinned = await create(isPinned: true);
    final rated = await create(isPinned: false, rating: 4.8);
    await create(isPinned: false, rating: 3);
    await create();
    await _settle();

    // Assert
    expect(listener.created, {pinned, rated});
    await listener.cancel();
  });

  test('a row without a value does not pass `<`, as in a read', () async {
    // Arrange
    final listener = _Listener(
      posts.watchLowRatedPosts(maxRating: 2),
      ours,
    );
    await _settle();

    // Act
    final low = await create(rating: 1);
    await create();
    await create(rating: 3);
    await _settle();

    // Assert
    expect(listener.created, {low});
    await listener.cancel();
  });
}
