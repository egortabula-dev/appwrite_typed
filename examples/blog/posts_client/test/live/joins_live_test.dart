// Checks joins against a real Appwrite 2.8 server: `getPostsByAuthorAge`
// joins `users` as `author` and filters and sorts by its columns,
// `getPostsWithoutAuthor` keeps the posts without a match through a left
// join, and `countPostsByAuthorGender` groups by a column of the joined row.
//
// Skipped unless APPWRITE_API_KEY is set. Creates two users and four posts of
// its own and deletes them afterwards.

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
  // The oldest ages the column takes, so few other users pass the filter.
  final younger = (id: AuthorId('join-$run-a'), age: 139);
  final older = (id: AuthorId('join-$run-b'), age: 140);
  final byYounger = [PostId('join-$run-p1'), PostId('join-$run-p3')];
  final byOlder = PostId('join-$run-p2');
  final orphan = PostId('join-$run-p4');
  late int otherBefore;

  /// The posts of `getPostsByAuthorAge`, over all the pages.
  Future<List<PostId>> byAge(int minAge) async {
    final ids = <PostId>[];
    var cursor = const Option<PostId>.none();
    while (true) {
      final page = _right(
        await posts
            .getPostsByAuthorAge(
              minAge: minAge,
              limit: 100,
              cursorAfter: cursor,
              countTotal: false,
            )
            .run(),
      );
      expect(page.failures, isEmpty);
      ids.addAll(page.items.map((post) => post.id));
      if (page.items.length < 100) return ids;
      cursor = Option.of(page.items.last.id);
    }
  }

  /// How many posts by authors of the gender `other` the aggregate counts.
  Future<int> countOfOther() async {
    final groups = _right(
      await posts.countPostsByAuthorGender(limit: 10).run(),
    );
    return groups
            .where(
              (group) =>
                  group.authorGender.known == const Some(AuthorGender.other),
            )
            .firstOrNull
            ?.count ??
        0;
  }

  setUpAll(() async {
    otherBefore = await countOfOther();
    for (final user in [younger, older]) {
      await tablesDB.createRow(
        databaseId: 'production',
        tableId: 'users',
        rowId: user.id.value,
        data: {
          'gender': 'other',
          'name': 'Join Test $run',
          'age': user.age,
          'has_kids': false,
          'height': 170,
          'inn_number': 12,
        },
      );
    }
    for (final (id, author) in [
      (byYounger.first, Option.of(younger.id)),
      (byOlder, Option.of(older.id)),
      (byYounger.last, Option.of(younger.id)),
      (orphan, const Option<AuthorId>.none()),
    ]) {
      _right(
        await posts
            .createPost(
              payload: PostCreatePayload(
                title: 'Join $run',
                views: 0,
                likes: 0,
                type: PostType.text,
                user: author,
              ),
              postId: Option.of(id),
            )
            .run(),
      );
    }
  });

  tearDownAll(() async {
    for (final id in [...byYounger, byOlder, orphan]) {
      await posts.deletePost(postId: id).run();
    }
    for (final user in [younger, older]) {
      await tablesDB.deleteRow(
        databaseId: 'production',
        tableId: 'users',
        rowId: user.id.value,
      );
    }
  });

  test('a filter by a column of the joined row picks the posts', () async {
    final ids = await byAge(139);
    expect(ids, containsAll([...byYounger, byOlder]));
    expect(ids, isNot(contains(orphan)));

    final older140 = await byAge(140);
    expect(older140, contains(byOlder));
    expect(older140, isNot(contains(byYounger.first)));
  });

  test('a sort by a column of the joined row orders the posts', () async {
    final ids = await byAge(139);
    final position = ids.indexOf(byOlder);
    for (final id in byYounger) {
      expect(ids.indexOf(id), greaterThan(position));
    }
  });

  test('a left join keeps the posts without a matching row', () async {
    final ids = <PostId>[];
    var cursor = const Option<PostId>.none();
    while (true) {
      final page = _right(
        await posts
            .getPostsWithoutAuthor(
              limit: 100,
              cursorAfter: cursor,
              countTotal: false,
            )
            .run(),
      );
      ids.addAll(page.items.map((post) => post.id));
      if (page.items.length < 100) break;
      cursor = Option.of(page.items.last.id);
    }
    expect(ids, contains(orphan));
    expect(ids, isNot(contains(byOlder)));
  });

  test('an aggregate groups by a column of the joined row', () async {
    expect(await countOfOther(), otherBefore + 3);
  });
}
