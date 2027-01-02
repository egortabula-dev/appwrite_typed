// Checks relationships against a real Appwrite server: `posts.user` is a
// one-way many-to-one relationship to `users` that is set to null when the
// user is deleted. With a post the spec loads only the name and the gender
// of its author.
//
// This package has no client for users, so the test creates and deletes its
// user through the SDK directly.
//
// Skipped unless APPWRITE_API_KEY is set. Creates a user and two posts of
// its own and deletes them afterwards.

import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';
import 'package:posts_client/project.dart';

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
        .setEndpoint(AppwriteProject.endpoint)
        .setProject(AppwriteProject.projectId)
        .addHeader('X-Appwrite-Key', apiKey),
  );
  final posts = PostsClient(
    tablesDB: tablesDB,
    realtime: Realtime(tablesDB.client),
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthorId('rel-$run-u');
  final firstId = PostId('rel-$run-p1');
  final secondId = PostId('rel-$run-p2');
  final userName = 'Relation Test $run';

  final ofUser = PostFields.user.where(AuthorFields.id.equal(userId));

  PostCreatePayload post(String title, PostType type, int views) =>
      PostCreatePayload(
        title: title,
        views: views,
        likes: 0,
        type: type,
        user: Option.of(userId),
      );

  Future<void> deleteUser() => tablesDB.deleteRow(
    databaseId: 'production',
    tableId: 'users',
    rowId: userId.value,
  );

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
  });

  tearDownAll(() async {
    await posts.deletePost(postId: firstId).run();
    await posts.deletePost(postId: secondId).run();
    try {
      await deleteUser();
    } on AppwriteException {
      // Already deleted by the last test.
    }
  });

  test('a post is created linked to its author by id', () async {
    final created = _right(
      await posts
          .createPost(
            payload: post('First $run', PostType.text, 10),
            postId: Option.of(firstId),
          )
          .run(),
    );
    _right(
      await posts
          .createPost(
            payload: post('Second $run', PostType.video, 20),
            postId: Option.of(secondId),
          )
          .run(),
    );

    // A write call cannot ask for the related row, but the server returns
    // it.
    expect(created.user.map((user) => user.id), Option.of(userId));
  });

  test('getPost loads only the chosen columns of the author', () async {
    final read = _right(await posts.getPost(postId: firstId).run());

    expect(
      read.user,
      Option.of(
        PostUserDocument(
          id: userId,
          name: userName,
          gender: const KnownValue(AuthorGender.other),
        ),
      ),
    );
  });

  test('the named query from the spec returns the posts of the user', () async {
    final page = _right(await posts.getPostsByUser(userId: userId).run());

    expect(page.items.map((p) => p.id), [secondId, firstId]);
  });

  test('a preview query reads only the columns of its own model', () async {
    final page = _right(
      await posts.getPostPreviewsByType(type: PostType.video, limit: 100).run(),
    );

    expect(page.isComplete, isTrue);
    final preview = page.items.firstWhere((p) => p.id == secondId);
    expect(preview.title, 'Second $run');
    expect(preview.views, 20);
    expect(preview.likes, 0);
    expect(
      preview.user,
      Option.of(PostPreviewUserDocument(id: userId, name: userName)),
    );
    expect(page.items.map((p) => p.id), isNot(contains(firstId)));
  });

  test('two queries that declare one model return the same type', () async {
    final byViews = _right(await posts.getPostPreviews(limit: 100).run());
    final byType = _right(
      await posts.getPostPreviewsByType(type: PostType.text, limit: 100).run(),
    );

    final views = byViews.items.map((p) => p.views).toList();
    expect(views, [...views]..sort((a, b) => b.compareTo(a)));
    expect(
      byViews.items.firstWhere((p) => p.id == firstId),
      byType.items.firstWhere((p) => p.id == firstId),
    );
  });

  test('the server sends a preview query only the chosen columns', () async {
    final raw = await tablesDB.listRows(
      databaseId: 'production',
      tableId: 'posts',
      queries: [
        Query.select(['title', 'views', 'likes', 'user.name']),
        Query.equal(r'$id', firstId.value),
      ],
    );

    final row = raw.rows.single.data;
    // The array columns come too: Appwrite 2.7 sends them whenever the
    // select names a relationship, chosen or not. The model of the preview
    // has no field for them and leaves them unread.
    expect(row.keys.where((key) => !key.startsWith(r'$')).toSet(), {
      'title',
      'views',
      'likes',
      'user',
      'tags',
      'scores',
    });
    expect(
      (row['user'] as Map<String, dynamic>).keys
          .where((key) => !key.startsWith(r'$'))
          .toSet(),
      {'name'},
    );
  });

  test('a card query reads one row by id in its own model', () async {
    final card = _right(await posts.getPostCard(postId: firstId).run());

    expect(card.id, firstId);
    expect(card.title, 'First $run');
    expect(card.type, const KnownValue(PostType.text));
    expect(card.views, 10);
    expect(card.body, const Option<String>.none());
    final author = card.user.toNullable()!;
    expect(author.createdAt.isUtc, isTrue);
    expect(DateTime.now().difference(author.createdAt).inHours, 0);
    expect(
      card.user,
      Option.of(
        PostCardUserDocument(
          id: userId,
          createdAt: author.createdAt,
          name: userName,
          gender: const KnownValue(AuthorGender.other),
        ),
      ),
    );
  });

  test('a list of values longer than one filter takes is read whole', () async {
    // 700 ids of 36 characters: over both limits of the server.
    final ids = [
      firstId,
      for (var i = 0; i < 698; i++) PostId('no-such-row-$i'.padRight(36, '0')),
      secondId,
    ];

    final read = _right(
      await posts.getPostsByValues(ids, filter: PostFields.id.isIn).run(),
    );

    expect(read.items.map((post) => post.id), [firstId, secondId]);
    expect(read.failures, isEmpty);
  });

  test('a column found by its key filters as the column itself', () async {
    final title = PostFields.byKey<StringColumn<PostDocument>>(
      'title',
    ).toNullable()!;

    final page = _right(
      await posts.getPosts(where: [title.equal('First $run')]).run(),
    );

    expect(page.items.single.id, firstId);
    expect(
      PostFields.byKey<StringColumn<PostDocument>>('views').isNone(),
      isTrue,
    );
    expect(
      PostFields.byKey<NumColumn<PostDocument, int>>('titel').isNone(),
      isTrue,
    );
  });

  test('a card query for an unknown id fails with NotFound', () async {
    final failure =
        (await posts.getPostCard(postId: const PostId('no-such-row')).run())
            .swap()
            .getOrElse((card) => fail('expected a failure, got $card'));

    expect(failure, isA<GetPostNotFound>());
  });

  test('the posts of a user are found by the id of the author', () async {
    final page = _right(
      await posts
          .getPosts(where: [ofUser], orderBy: [PostFields.views.asc])
          .run(),
    );

    expect(page.isComplete, isTrue);
    expect(page.items.map((p) => p.id), [firstId, secondId]);
    expect(
      page.items.map((p) => p.user.map((user) => user.id)),
      everyElement(Option.of(userId)),
    );
  });

  test('the posts of a user are found by a column of the author', () async {
    final page = _right(
      await posts
          .getPosts(
            where: [
              PostFields.user.where(AuthorFields.name.equal(userName)),
              PostFields.type.equal(PostType.video),
            ],
          )
          .run(),
    );

    expect(page.items.map((p) => p.id), [secondId]);
  });

  test(
    'the number of posts of a user comes from a request for one row',
    () async {
      final page = _right(
        await posts.getPosts(where: [ofUser], limit: 1).run(),
      );

      expect(page.items, hasLength(1));
      expect(page.total, const Option.of(2));
    },
  );

  test('an update of other columns keeps the author', () async {
    final updated = _right(
      await posts
          .updatePost(
            postId: firstId,
            payload: const PostUpdatePayload(likes: Option.of(5)),
          )
          .run(),
    );

    expect(updated.likes, 5);
    expect(updated.user.map((user) => user.id), Option.of(userId));
  });

  test('Some(None) unlinks the post from its author', () async {
    final updated = _right(
      await posts
          .updatePost(
            postId: secondId,
            payload: const PostUpdatePayload(user: Option.of(Option.none())),
          )
          .run(),
    );
    final read = _right(await posts.getPost(postId: secondId).run());
    final remaining = _right(await posts.getPosts(where: [ofUser]).run());

    expect(updated.user, const Option<PostUserDocument>.none());
    expect(read.user, const Option<PostUserDocument>.none());
    expect(remaining.items.map((p) => p.id), [firstId]);
  });

  test('posts without an author are found with isNull', () async {
    final page = _right(
      await posts
          .getPosts(
            where: [PostFields.id.equal(secondId), PostFields.user.isNull()],
          )
          .run(),
    );

    expect(page.items.map((p) => p.id), [secondId]);
  });

  test('deleting the user keeps the post and clears its author', () async {
    await deleteUser();
    final read = _right(await posts.getPost(postId: firstId).run());

    expect(read.user, const Option<PostUserDocument>.none());
  });
}
