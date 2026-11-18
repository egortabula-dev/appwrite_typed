// Checks `or` and `and` in filters against a real Appwrite server: a named
// query whose spec joins filters with `or`, and the same joins written in
// Dart.
//
// Skipped unless APPWRITE_API_KEY is set. Creates a user and posts of its
// own and deletes them afterwards.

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

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final tablesDB = TablesDB(
    Client()
        .setEndpoint('https://appwrite.egortabula.dev/v1')
        .setProject('testproject')
        .addHeader('X-Appwrite-Key', apiKey),
  );
  final posts = PostsClient(
    tablesDB: tablesDB,
    databaseId: 'production',
    realtime: Realtime(tablesDB.client),
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  // The posts already on the server have random counters up to about 1e16.
  // Nothing is viewed or liked this often, so the query finds only the posts
  // of this run.
  final manyViews = 9200000000000000000 + run % 1000000;
  final userId = AuthorId('or-$run-user');
  final liked = PostId('or-$run-liked');
  final popularVideo = PostId('or-$run-popular-video');
  final popularText = PostId('or-$run-popular-text');
  final quietVideo = PostId('or-$run-quiet-video');
  final mine = PostFields.id.isIn([
    liked,
    popularVideo,
    popularText,
    quietVideo,
  ]);

  Future<void> create(
    PostId id,
    PostType type,
    int views, {
    int likes = 0,
    Option<AuthorId> user = const Option.none(),
  }) async => _right(
    await posts
        .createPost(
          payload: PostCreatePayload(
            title: 'Or $run',
            views: views,
            likes: likes,
            type: type,
            user: user,
          ),
          postId: Option.of(id),
        )
        .run(),
  );

  setUpAll(() async {
    await tablesDB.createRow(
      databaseId: 'production',
      tableId: 'users',
      rowId: userId.value,
      data: {
        'gender': 'other',
        'name': 'Or Test $run',
        'age': 30,
        'has_kids': false,
        'height': 170,
        'inn_number': 12,
      },
    );
    await create(
      liked,
      PostType.text,
      1,
      likes: manyViews,
      user: Option.of(userId),
    );
    await create(popularVideo, PostType.video, manyViews);
    await create(popularText, PostType.text, manyViews);
    await create(quietVideo, PostType.video, 2);
  });

  tearDownAll(() async {
    for (final id in [liked, popularVideo, popularText, quietVideo]) {
      await posts.deletePost(postId: id).run();
    }
    await tablesDB.deleteRow(
      databaseId: 'production',
      tableId: 'users',
      rowId: userId.value,
    );
  });

  test('a named query with or and and in the spec finds the rows of either '
      'branch', () async {
    // Act
    final page = _right(
      await posts
          .getLikedOrViewedPosts(
            minLikes: manyViews,
            minViews: manyViews,
            type: PostType.video,
          )
          .run(),
    );

    // Assert
    expect(page.failures, isEmpty);
    expect(page.items.map((post) => post.id), [popularVideo, liked]);
  });

  test('Filter.or written in Dart finds the rows of either branch', () async {
    // Act
    final page = _right(
      await posts
          .getPosts(
            where: [
              mine,
              Filter.or([
                PostFields.views.equal(1),
                PostFields.views.equal(2),
              ]),
            ],
            orderBy: [PostFields.views.asc],
          )
          .run(),
    );

    // Assert
    expect(page.items.map((post) => post.id), [liked, quietVideo]);
  });

  test('a filter by a related row works next to a group', () async {
    // Act
    final page = _right(
      await posts
          .getPosts(
            where: [
              PostFields.user.where(AuthorFields.id.equal(userId)),
              Filter.or([
                PostFields.views.equal(1),
                PostFields.views.equal(2),
              ]),
            ],
          )
          .run(),
    );

    // Assert
    expect(page.items.map((post) => post.id), [liked]);
  });

  test('Filter.and inside Filter.or narrows one branch only', () async {
    // Act
    final page = _right(
      await posts
          .getPosts(
            where: [
              mine,
              Filter.or([
                PostFields.views.equal(2),
                Filter.and([
                  PostFields.views.greaterThanEqual(manyViews),
                  PostFields.type.equal(PostType.text),
                ]),
              ]),
            ],
            orderBy: [PostFields.views.asc],
          )
          .run(),
    );

    // Assert
    expect(page.items.map((post) => post.id), [quietVideo, popularText]);
  });
}
