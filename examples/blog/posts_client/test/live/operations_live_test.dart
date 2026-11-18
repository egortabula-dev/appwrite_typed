// Checks the optional operations and settings against a real Appwrite
// server: upsert, atomic counters, permissions on update, and the total and
// cache settings of list requests.
//
// Skipped unless APPWRITE_API_KEY is set. Creates posts of its own and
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

L _left<L, T>(Either<L, T> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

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
  final transactions = TransactionsClient(tablesDB: tablesDB);

  final run = DateTime.now().millisecondsSinceEpoch;
  final postId = PostId('ops-$run-main');
  final upsertId = PostId('ops-$run-upsert');
  final stagedId = PostId('ops-$run-staged');
  final mine = PostFields.id.isIn([postId, upsertId, stagedId]);

  Future<List<String>> permissionsOf(PostId id) async => (await tablesDB.getRow(
    databaseId: 'production',
    tableId: 'posts',
    rowId: id.value,
  )).$permissions;

  setUpAll(() async {
    _right(
      await posts
          .createPost(
            payload: const PostCreatePayload(
              title: 'Counters',
              views: 10,
              likes: 2,
              type: PostType.text,
              body: Option.of('Body'),
            ),
            postId: Option.of(postId),
            permissions: Option.of([Permission.read(Role.users())]),
          )
          .run(),
    );
  });

  tearDownAll(() async {
    for (final id in [postId, upsertId, stagedId]) {
      await posts.deletePost(postId: id).run();
    }
  });

  group('list settings', () {
    test('the total is counted by default', () async {
      final page = _right(await posts.getPosts(where: [mine]).run());

      expect(page.total, const Option.of(1));
    });

    test('countTotal: false returns the rows without a total', () async {
      final page = _right(
        await posts.getPosts(where: [mine], countTotal: false).run(),
      );

      expect(page.items.map((p) => p.id), [postId]);
      expect(page.total, const Option<int>.none());
    });

    test('cacheFor is accepted, also by a named query', () async {
      final list = await posts
          .getPosts(
            where: [mine],
            cacheFor: const Option.of(Duration(seconds: 30)),
          )
          .run();
      final named = await posts
          .getPostPreviews(
            limit: 1,
            countTotal: false,
            cacheFor: const Option.of(Duration(seconds: 30)),
          )
          .run();

      expect(_right(list).items.map((p) => p.id), [postId]);
      expect(_right(named).total, const Option<int>.none());
    });
  });

  group('permissions', () {
    test('createPost sets the permissions of the row', () async {
      expect(await permissionsOf(postId), [Permission.read(Role.users())]);
    });

    test('updatePost replaces them without touching the columns', () async {
      final updated = _right(
        await posts
            .updatePost(
              postId: postId,
              permissions: Option.of([
                Permission.read(Role.any()),
                Permission.update(Role.users()),
              ]),
            )
            .run(),
      );

      expect(updated.title, 'Counters');
      expect(await permissionsOf(postId), [
        Permission.read(Role.any()),
        Permission.update(Role.users()),
      ]);
    });

    test('updatePost changes columns and permissions together', () async {
      final updated = _right(
        await posts
            .updatePost(
              postId: postId,
              payload: const PostUpdatePayload(title: Option.of('Renamed')),
              permissions: Option.of([Permission.read(Role.any())]),
            )
            .run(),
      );

      expect(updated.title, 'Renamed');
      expect(await permissionsOf(postId), [Permission.read(Role.any())]);
    });

    test('a ready-made set is stored by the server as it is', () async {
      final owner = 'owner$run';

      _right(
        await posts
            .updatePost(
              postId: postId,
              permissions: Option.of(RowPermissions.publicRead(ownerId: owner)),
            )
            .run(),
      );

      expect(await permissionsOf(postId), [
        Permission.read(Role.any()),
        Permission.update(Role.user(owner)),
        Permission.delete(Role.user(owner)),
      ]);
    });

    test('a row cannot carry a create permission', () async {
      final failure = _left(
        await posts
            .updatePost(
              postId: postId,
              permissions: Option.of([Permission.create(Role.users())]),
            )
            .run(),
      );

      expect(failure, isA<UpdatePostRejected>());
    });

    test('updatePost with neither is refused before any request', () async {
      final failure = _left(await posts.updatePost(postId: postId).run());

      expect(failure, isA<UpdatePostNothingToUpdate>());
    });
  });

  group('upsertPost', () {
    const payload = PostCreatePayload(
      title: 'Upserted',
      views: 1,
      likes: 0,
      type: PostType.image,
      body: Option.of('First body'),
    );

    test('creates the row when it does not exist', () async {
      final created = _right(
        await posts.upsertPost(postId: upsertId, payload: payload).run(),
      );

      expect(created.id, upsertId);
      expect(created.title, 'Upserted');
      expect(created.body, const Option.of('First body'));
    });

    test('replaces the columns when it exists', () async {
      final replaced = _right(
        await posts
            .upsertPost(
              postId: upsertId,
              payload: const PostCreatePayload(
                title: 'Upserted again',
                views: 7,
                likes: 0,
                type: PostType.image,
              ),
            )
            .run(),
      );

      expect(replaced.title, 'Upserted again');
      expect(replaced.views, 7);
      expect(replaced.id, upsertId);
      // An optional column the payload leaves out keeps its old value.
      expect(replaced.body, const Option.of('First body'));
    });

    test('refuses a value out of range', () async {
      final failure = _left(
        await posts
            .upsertPost(
              postId: upsertId,
              payload: payload.copyWith(views: -1),
            )
            .run(),
      );

      expect(failure, isA<UpsertPostRejected>());
    });
  });

  group('counters', () {
    test('incrementPost adds to a column and returns the row', () async {
      final once = _right(
        await posts
            .incrementPost(postId: postId, column: PostFields.views)
            .run(),
      );
      final more = _right(
        await posts
            .incrementPost(postId: postId, column: PostFields.views, by: 5)
            .run(),
      );

      expect(once.views, 11);
      expect(more.views, 16);
      expect(more.likes, 2);
    });

    test('incrementPost stops at the bound passed to the call', () async {
      final failure = _left(
        await posts
            .incrementPost(
              postId: postId,
              column: PostFields.views,
              by: 5,
              max: const Option.of(18),
            )
            .run(),
      );

      expect(failure, isA<IncrementPostLimitReached>());
      expect(_right(await posts.getPost(postId: postId).run()).views, 16);
    });

    test('decrementPost subtracts from a column', () async {
      final row = _right(
        await posts
            .decrementPost(postId: postId, column: PostFields.likes, by: 2)
            .run(),
      );

      expect(row.likes, 0);
    });

    test('decrementPost stops at the bound of the column', () async {
      // `likes` cannot go below 0 in the schema.
      final failure = _left(
        await posts
            .decrementPost(postId: postId, column: PostFields.likes)
            .run(),
      );

      expect(failure, isA<DecrementPostLimitReached>());
    });

    test('a counter of an unknown row fails with NotFound', () async {
      final failure = _left(
        await posts
            .incrementPost(
              postId: const PostId('no-such-row'),
              column: PostFields.views,
            )
            .run(),
      );

      expect(failure, isA<IncrementPostNotFound>());
    });

    test('a counter can be staged in a transaction with a new row', () async {
      final before = _right(await posts.getPost(postId: postId).run()).views;

      final result = await transactions
          .run<Object, PostId>(
            onException: (exception) => exception,
            body: (tx) => posts
                .staged(tx)
                .createPost(
                  payload: const PostCreatePayload(
                    title: 'Staged with a counter',
                    views: 0,
                    likes: 0,
                    type: PostType.text,
                  ),
                  postId: Option.of(stagedId),
                )
                .mapLeft<Object>((e) => e)
                .flatMap(
                  (created) => posts
                      .staged(tx)
                      .incrementPost(
                        postId: postId,
                        column: PostFields.views,
                        by: 3,
                      )
                      .mapLeft<Object>((e) => e)
                      .map((_) => created),
                ),
          )
          .run();

      expect(_right(result), stagedId);
      expect(
        _right(await posts.getPost(postId: postId).run()).views,
        before + 3,
      );
      expect((await posts.getPost(postId: stagedId).run()).isRight(), isTrue);
    });
  });
}
