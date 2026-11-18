// Checks transactions against a real Appwrite server: staged writes of the
// posts client run by `TransactionsClient`.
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

PostCreatePayload _post(String title, {int views = 1}) => PostCreatePayload(
  title: title,
  views: views,
  likes: 0,
  type: PostType.text,
);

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
  final existingId = PostId('tx-$run-existing');
  final createdIds = <PostId>[existingId];
  PostId newId(String name) {
    final id = PostId('tx-$run-$name');
    createdIds.add(id);
    return id;
  }

  // The failures of the clients and of the transaction are brought to one
  // type the way a repository would do it; here that type is just Object.
  TaskEither<Object, A> inTransaction<A>(
    TaskEither<Object, A> Function(TransactionId transactionId) body,
  ) => transactions.run(body: body, onException: (exception) => exception);

  setUpAll(() async {
    _right(
      await posts
          .createPost(
            payload: _post('Existing'),
            postId: Option.of(existingId),
          )
          .run(),
    );
  });

  tearDownAll(() async {
    for (final id in createdIds) {
      await posts.deletePost(postId: id).run();
    }
  });

  test('a committed transaction applies every staged operation', () async {
    final id = newId('committed');

    final result = await inTransaction(
      (tx) => posts
          .staged(tx)
          .createPost(
            payload: _post('Created in a transaction'),
            postId: Option.of(id),
          )
          .mapLeft<Object>((e) => e)
          .flatMap(
            (created) => posts
                .staged(tx)
                .updatePost(
                  postId: existingId,
                  payload: const PostUpdatePayload(likes: Option.of(5)),
                )
                .mapLeft<Object>((e) => e)
                .map((_) => created),
          ),
    ).run();

    expect(_right(result), id);
    final created = _right(await posts.getPost(postId: id).run());
    final updated = _right(await posts.getPost(postId: existingId).run());
    expect(created.title, 'Created in a transaction');
    expect(
      DateTime.now().difference(created.createdAt).inMinutes.abs(),
      lessThan(5),
    );
    expect(updated.likes, 5);
  });

  test('a staged row is not visible before the commit', () async {
    final id = newId('invisible');

    final seenInside = await inTransaction(
      (tx) => posts
          .staged(tx)
          .createPost(payload: _post('Not yet'), postId: Option.of(id))
          .mapLeft<Object>((e) => e)
          .flatMap(
            (_) => posts
                .getPost(postId: id)
                .match((failure) => failure is GetPostNotFound, (_) => false)
                .toTaskEither<Object>(),
          ),
    ).run();

    expect(_right(seenInside), isTrue, reason: 'not found before the commit');
    expect((await posts.getPost(postId: id).run()).isRight(), isTrue);
  });

  test('a failure in the body rolls everything back', () async {
    final id = newId('rolled-back');

    final result = await inTransaction<Unit>(
      (tx) => posts
          .staged(tx)
          .createPost(payload: _post('Never'), postId: Option.of(id))
          .mapLeft<Object>((e) => e)
          .flatMap((_) => TaskEither.left('the second step failed')),
    ).run();

    expect(_left(result), 'the second step failed');
    expect(
      _left(await posts.getPost(postId: id).run()),
      isA<GetPostNotFound>(),
    );
  });

  test('a wrong value fails the commit, and nothing is applied', () async {
    final good = newId('good');
    final bad = newId('bad');

    final result = await inTransaction(
      (tx) => posts
          .staged(tx)
          .createPost(payload: _post('Good'), postId: Option.of(good))
          .flatMap(
            (_) => posts
                .staged(tx)
                .createPost(
                  payload: _post('Bad', views: -5),
                  postId: Option.of(bad),
                ),
          )
          .mapLeft<Object>((e) => e),
    ).run();

    expect(_left(result), isA<TransactionRejected>());
    expect(
      _left(await posts.getPost(postId: good).run()),
      isA<GetPostNotFound>(),
    );
  });

  test('a row changed outside fails the commit with a conflict', () async {
    final result = await inTransaction(
      (tx) => posts
          .staged(tx)
          .updatePost(
            postId: existingId,
            payload: const PostUpdatePayload(likes: Option.of(100)),
          )
          .mapLeft<Object>((e) => e)
          .flatMap(
            (_) => posts
                .updatePost(
                  postId: existingId,
                  payload: const PostUpdatePayload(views: Option.of(77)),
                )
                .mapLeft<Object>((e) => e),
          ),
    ).run();

    expect(_left(result), isA<TransactionConflict>());
    final row = _right(await posts.getPost(postId: existingId).run());
    expect(row.views, 77);
    expect(row.likes, isNot(100));
  });

  test('a staged delete removes the row on commit', () async {
    final id = newId('to-delete');
    _right(
      await posts
          .createPost(payload: _post('To delete'), postId: Option.of(id))
          .run(),
    );

    final result = await inTransaction(
      (tx) => posts.staged(tx).deletePost(postId: id).mapLeft<Object>((e) => e),
    ).run();

    expect(_right(result), unit);
    expect(
      _left(await posts.getPost(postId: id).run()),
      isA<GetPostNotFound>(),
    );
  });

  test('a staged row with a taken id fails the commit as a conflict', () async {
    final result = await inTransaction(
      (tx) => posts
          .staged(tx)
          .createPost(
            payload: _post('Duplicate'),
            postId: Option.of(existingId),
          )
          .mapLeft<Object>((e) => e),
    ).run();

    // The server does not refuse the staged call and does not name the
    // reason at commit: a taken id is reported as a conflict.
    expect(_left(result), isA<TransactionConflict>());
    expect(
      _right(await posts.getPost(postId: existingId).run()).title,
      'Existing',
    );
  });
}
