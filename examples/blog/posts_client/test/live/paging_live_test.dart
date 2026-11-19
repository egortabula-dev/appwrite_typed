// Checks paging with the cursors a page gives, against a real Appwrite
// server.
//
// Skipped unless APPWRITE_API_KEY is set. Creates five posts of its own and
// deletes them afterwards.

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
  final ids = [for (var i = 1; i <= 5; i++) PostId('page-$run-$i')];
  final ofRun = PostFields.title.startsWith('Page $run ');

  Future<PartialList<PostDocument>> page({
    Option<PostId> after = const Option.none(),
    Option<PostId> before = const Option.none(),
  }) async => _right(
    await posts
        .getPosts(
          where: [ofRun],
          orderBy: [PostFields.views.asc],
          limit: 2,
          cursorAfter: after,
          cursorBefore: before,
          countTotal: false,
        )
        .run(),
  );

  setUpAll(() async {
    for (final (index, id) in ids.indexed) {
      _right(
        await posts
            .createPost(
              payload: PostCreatePayload(
                title: 'Page $run ${index + 1}',
                views: index + 1,
                likes: 0,
                type: PostType.text,
              ),
              postId: Option.of(id),
            )
            .run(),
      );
    }
  });

  tearDownAll(() async {
    for (final id in ids) {
      await posts.deletePost(postId: id).run();
    }
  });

  test('nextCursor walks every row once and ends with None', () async {
    // Act
    final first = await page();
    final second = await page(after: first.nextCursor);
    final third = await page(after: second.nextCursor);

    // Assert
    expect(
      [
        for (final list in [first, second, third])
          [for (final post in list.items) post.id],
      ],
      [
        [ids[0], ids[1]],
        [ids[2], ids[3]],
        [ids[4]],
      ],
    );
    expect(first.nextCursor, Some(ids[1]));
    expect(second.nextCursor, Some(ids[3]));
    expect(third.nextCursor, const None());
  });

  test('previousCursor walks back to the page before', () async {
    // Arrange
    final second = await page(after: Some(ids[1]));

    // Act
    final first = await page(before: second.previousCursor);

    // Assert
    expect(second.previousCursor, Some(ids[2]));
    expect([for (final post in first.items) post.id], [ids[0], ids[1]]);
  });
}
