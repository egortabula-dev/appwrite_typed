// Checks two levels of related rows and the related rows a read narrows
// against a real Appwrite server: `comments.post` is a two-way many-to-one
// relationship to `posts`, seen from a post as `comments`, and
// `comments.user` a one-way one to `users`. `getPostFeed` reads with each
// post the name of its author and its three latest comments rated at least
// the given rating, each with the name of its author.
//
// Skipped unless APPWRITE_API_KEY is set. Creates a user, two posts and
// their comments of its own and deletes them afterwards: deleting a post
// deletes its comments.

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
  final realtime = Realtime(tablesDB.client);
  final posts = PostsClient(
    tablesDB: tablesDB,
    databaseId: 'production',
    realtime: realtime,
  );
  final comments = CommentsClient(
    tablesDB: tablesDB,
    databaseId: 'production',
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthorId('cmt-$run-u');
  final firstId = PostId('cmt-$run-p1');
  final secondId = PostId('cmt-$run-p2');
  final userName = 'Comment Test $run';

  /// The comments of the first post by rating, created in this order: the
  /// one rated 1 is the latest.
  final ratings = [5, 4, 3, 2, 1];
  final ofFirst = <int, CommentId>{};
  late CommentId unrated;
  late CommentId ofSecond;

  Future<CommentDocument> comment(
    PostId post,
    String text,
    int? rating,
  ) async => _right(
    await comments
        .createComment(
          payload: CommentCreatePayload(
            text: text,
            rating: Option.fromNullable(rating),
            post: Option.of(post),
            user: Option.of(userId),
          ),
        )
        .run(),
  );

  /// The post with [id] among the pages of `getPostFeed`.
  Future<PostFeedDocument> inFeed(PostId id, int minRating) async {
    var cursor = const Option<PostId>.none();
    while (true) {
      final page = _right(
        await posts
            .getPostFeed(
              minRating: minRating,
              limit: 100,
              cursorAfter: cursor,
              countTotal: false,
            )
            .run(),
      );
      expect(page.failures, isEmpty);
      for (final post in page.items) {
        if (post.id == id) return post;
      }
      if (page.items.length < 100) fail('$id is not in the feed');
      cursor = Option.of(page.items.last.id);
    }
  }

  setUpAll(() async {
    await tablesDB.createRow(
      databaseId: 'production',
      tableId: 'users',
      rowId: userId.value,
      data: {
        'gender': 'other',
        'name': userName,
        'age': 30,
        'has_kids': false,
        'height': 170,
        'inn_number': 12,
      },
    );
    for (final (id, title) in [(firstId, 'First'), (secondId, 'Second')]) {
      _right(
        await posts
            .createPost(
              payload: PostCreatePayload(
                title: '$title $run',
                views: 0,
                likes: 0,
                type: PostType.text,
                user: Option.of(userId),
              ),
              postId: Option.of(id),
            )
            .run(),
      );
    }
    for (final rating in ratings) {
      ofFirst[rating] = (await comment(firstId, 'rated $rating', rating)).id;
    }
    unrated = (await comment(firstId, 'unrated', null)).id;
    ofSecond = (await comment(secondId, 'low', 1)).id;
  });

  tearDownAll(() async {
    await posts.deletePost(postId: firstId).run();
    await posts.deletePost(postId: secondId).run();
    await tablesDB.deleteRow(
      databaseId: 'production',
      tableId: 'users',
      rowId: userId.value,
    );
  });

  test('a comment written comes back with the id of its post', () async {
    final read = _right(
      await comments.getComment(commentId: ofFirst[5]!).run(),
    );

    expect(read.text, 'rated 5');
    expect(read.rating, const Option.of(5));
    expect(read.post, Option.of(firstId));
    expect(read.user.map((user) => user.name), Option.of(userName));
  });

  test('a list reads for each post its latest comments that pass the '
      'filter, three at most, with the names of their authors', () async {
    final first = await inFeed(firstId, 2);

    expect(first.title, 'First $run');
    expect(first.user.map((user) => user.name), Option.of(userName));
    expect(
      [for (final comment in first.comments) comment.id],
      [ofFirst[2], ofFirst[3], ofFirst[4]],
    );
    expect(
      [for (final comment in first.comments) comment.rating],
      [const Option.of(2), const Option.of(3), const Option.of(4)],
    );
    expect(
      {
        for (final comment in first.comments)
          comment.user.map((user) => user.name),
      },
      {Option.of(userName)},
    );
    expect(
      first.comments.map((comment) => comment.id),
      isNot(contains(unrated)),
    );

    final second = await inFeed(secondId, 2);
    expect(second.comments, isEmpty, reason: 'its only comment is rated 1');
    expect(
      [for (final comment in (await inFeed(secondId, 1)).comments) comment.id],
      [ofSecond],
    );
  });

  test('the limit is applied to each post, not to the whole list', () async {
    final first = await inFeed(firstId, 1);
    final second = await inFeed(secondId, 1);

    expect(
      [for (final comment in first.comments) comment.id],
      [ofFirst[1], ofFirst[2], ofFirst[3]],
    );
    expect([for (final comment in second.comments) comment.id], [ofSecond]);
  });

  test('a read by id narrows the comments the same way', () async {
    final first = _right(
      await posts.getPostFeedItem(postId: firstId, minRating: 4).run(),
    );

    expect(first.id, firstId);
    expect(first.user.map((user) => user.name), Option.of(userName));
    expect(
      [for (final comment in first.comments) comment.id],
      [ofFirst[4], ofFirst[5]],
    );
  });

  test('a read by id of a post that does not exist is NotFound', () async {
    final result = await posts
        .getPostFeedItem(postId: PostId('cmt-$run-none'), minRating: 0)
        .run();

    expect(result.getLeft().toNullable(), isA<GetPostNotFound>());
  });

  test('a list read for the cache reads the same comments', () async {
    final page = _right(
      await posts
          .getPostFeed(
            minRating: 2,
            limit: 100,
            countTotal: false,
            cacheFor: const Option.of(Duration(seconds: 30)),
          )
          .run(),
    );

    expect(page.failures, isEmpty);
    expect(page.items, isNotEmpty);
    for (final post in page.items) {
      expect(post.comments.length, lessThanOrEqualTo(3));
      for (final comment in post.comments) {
        expect(comment.rating.getOrElse(() => 0), greaterThanOrEqualTo(2));
      }
    }
  });

  test('deleting a post deletes its comments', () async {
    _right(await posts.deletePost(postId: secondId).run());

    final result = await comments.getComment(commentId: ofSecond).run();
    expect(result.getLeft().toNullable(), isA<GetCommentNotFound>());
  });
}
