// Checks transactions against a real Appwrite server: staged writes of the
// posts client run by `TransactionsClient`, and its operations sent by
// `commit` in one request.
//
// Skipped unless APPWRITE_API_KEY is set. Creates posts of its own and
// deletes them afterwards. The server keeps a transaction after it ends,
// so the test also deletes every transaction that was not there before it.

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

  final before = <TransactionId>{};

  setUpAll(() async {
    before.addAll(
      _right(await transactions.list(limit: 100).run()).items.map(
        (transaction) => transaction.id,
      ),
    );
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
    final after = _right(await transactions.list(limit: 100).run());
    for (final transaction in after.items) {
      if (!before.contains(transaction.id)) {
        await transactions.delete(transaction.id).run();
      }
    }
  });

  group('a post and its comment created together', () {
    final comments = CommentsClient(
      tablesDB: tablesDB,
    );

    Future<Option<PostId>> postOf(CommentId id) async {
      final row = await tablesDB.getRow(
        databaseId: 'production',
        tableId: 'comments',
        rowId: id.value,
      );
      return Option.fromNullable(row.data['post'] as String?).map(PostId.new);
    }

    // Deleting a post deletes its comments on the server.
    test('are linked when the comment names the post: commit', () async {
      final postId = newId('parent-commit');
      final commentId = CommentId('tx-$run-child-commit');

      final result = await transactions.commit([
        posts.operations.createPost(
          postId: postId,
          payload: _post('Parent'),
          permissions: const [],
        ),
        comments.operations.createComment(
          commentId: commentId,
          payload: CommentCreatePayload(text: 'Child', post: Some(postId)),
          permissions: const [],
        ),
      ]).run();

      _right(result);
      expect(await postOf(commentId), Some(postId));
    });

    test('are linked when the comment names the post: staged', () async {
      final postId = newId('parent-staged');
      final commentId = CommentId('tx-$run-child-staged');

      final result = await inTransaction(
        (tx) => posts
            .staged(tx)
            .createPost(payload: _post('Parent'), postId: Some(postId))
            .mapLeft<Object>((e) => e)
            .flatMap(
              (_) => comments
                  .staged(tx)
                  .createComment(
                    payload: CommentCreatePayload(
                      text: 'Child',
                      post: Some(postId),
                    ),
                    commentId: Some(commentId),
                  )
                  .mapLeft((e) => e),
            ),
      ).run();

      _right(result);
      expect(await postOf(commentId), Some(postId));
    });

    test('are created by the post itself: commit, repeated too', () async {
      final postId = newId('nested-commit');
      final commentId = CommentId('tx-$run-nested-commit');
      final create = posts.operations.createPost(
        postId: postId,
        payload: _post('Parent').copyWith(
          newComments: [
            CommentDraft(
              id: Some(commentId),
              payload: const CommentCreatePayload(text: 'Child'),
              permissions: Some([Permission.write(Role.user('someone'))]),
            ),
          ],
        ),
        permissions: [Permission.read(Role.any())],
      );

      for (var attempt = 0; attempt < 2; attempt++) {
        _right(
          await transactions.commit([create], idempotentBy: Some(create)).run(),
        );
      }

      expect(await postOf(commentId), Some(postId));
      final row = await tablesDB.getRow(
        databaseId: 'production',
        tableId: 'comments',
        rowId: commentId.value,
      );
      expect(row.$permissions, [
        Permission.update(Role.user('someone')),
        Permission.delete(Role.user('someone')),
      ]);
    });

    test('are created by the post itself: staged', () async {
      final postId = newId('nested-staged');
      final commentId = CommentId('tx-$run-nested-staged');

      final result = await inTransaction(
        (tx) => posts
            .staged(tx)
            .createPost(
              postId: Some(postId),
              payload: _post('Parent').copyWith(
                newComments: [
                  CommentDraft(
                    id: Some(commentId),
                    payload: const CommentCreatePayload(text: 'Child'),
                  ),
                ],
              ),
            )
            .mapLeft<Object>((e) => e),
      ).run();

      _right(result);
      expect(await postOf(commentId), Some(postId));
    });

    test('are created by the post itself: a create alone', () async {
      final postId = newId('nested-alone');
      final commentId = CommentId('tx-$run-nested-alone');

      final created = await posts
          .createPost(
            postId: Some(postId),
            payload: _post('Parent').copyWith(
              newComments: [
                CommentDraft(
                  id: Some(commentId),
                  payload: const CommentCreatePayload(text: 'Child'),
                ),
              ],
            ),
          )
          .run();

      expect(_right(created).id, postId);
      expect(await postOf(commentId), Some(postId));
    });

    test('conflict when the post lists the new comment', () async {
      final commentId = CommentId('tx-$run-child-listed');

      final result = await transactions.commit([
        comments.operations.createComment(
          commentId: commentId,
          payload: const CommentCreatePayload(text: 'Child'),
          permissions: const [],
        ),
        posts.operations.createPost(
          postId: newId('parent-lists'),
          payload: _post('Parent').copyWith(comments: [commentId]),
          permissions: const [],
        ),
      ]).run();

      expect(_left(result), isA<TransactionConflict>());
    });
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

  test('a counter past its bound fails the commit, and nothing is '
      'applied', () async {
    final good = newId('good');

    final result = await inTransaction(
      (tx) => posts
          .staged(tx)
          .createPost(payload: _post('Good'), postId: Option.of(good))
          .mapLeft<Object>((e) => e)
          .flatMap(
            (_) => posts
                .staged(tx)
                .incrementPost(
                  postId: good,
                  column: PostFields.views,
                  by: 10,
                  max: const Option.of(5),
                )
                .mapLeft((e) => e),
          ),
    ).run();

    expect(_left(result), isA<TransactionRejected>());
    expect(
      _left(await posts.getPost(postId: good).run()),
      isA<GetPostNotFound>(),
    );
  });

  test('a wrong value fails its step, before any request', () async {
    final result = await inTransaction(
      (tx) => posts
          .staged(tx)
          .createPost(
            payload: _post('Bad', views: -5),
            postId: Option.of(newId('bad')),
          )
          .mapLeft<Object>((e) => e),
    ).run();

    expect(
      _left(result),
      isA<CreatePostInvalidValue>().having((f) => f.column, 'column', 'views'),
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

  group('commit', () {
    test('applies every operation of one request', () async {
      final id = newId('batch');
      final before = _right(await posts.getPost(postId: existingId).run());

      final result = await transactions.commit([
        posts.operations.createPost(
          postId: id,
          payload: _post('Created in a batch'),
          permissions: const [],
        ),
        posts.operations.incrementPost(
          postId: existingId,
          column: PostFields.views,
          by: 2,
        ),
      ]).run();

      expect(_right(result), unit);
      final created = _right(await posts.getPost(postId: id).run());
      final after = _right(await posts.getPost(postId: existingId).run());
      expect(created.title, 'Created in a batch');
      expect(after.views, before.views + 2);
    });

    test('a repeat with idempotentBy is a success and writes nothing '
        'twice', () async {
      final id = newId('repeated');
      List<RowOperation> write() => [
        posts.operations.createPost(
          postId: id,
          payload: _post('Once'),
          permissions: const [],
        ),
        posts.operations.incrementPost(
          postId: existingId,
          column: PostFields.likes,
        ),
      ];
      _right(await transactions.commit(write()).run());
      final likes = _right(
        await posts.getPost(postId: existingId).run(),
      ).likes;

      final operations = write();
      final repeat = await transactions
          .commit(operations, idempotentBy: Option.of(operations.first))
          .run();

      expect(_right(repeat), unit);
      expect(
        _right(await posts.getPost(postId: existingId).run()).likes,
        likes,
        reason: 'the repeat applied nothing',
      );
    });

    test('a repeat of a write that deleted a row is a success with '
        'idempotentBy', () async {
      final id = newId('with-delete');
      final doomed = newId('doomed');
      _right(
        await posts
            .createPost(payload: _post('Doomed'), postId: Option.of(doomed))
            .run(),
      );
      List<RowOperation> write() => [
        posts.operations.createPost(
          postId: id,
          payload: _post('Replaces the doomed one'),
          permissions: const [],
        ),
        posts.operations.deletePost(postId: doomed),
      ];
      _right(await transactions.commit(write()).run());

      final operations = write();
      final repeat = await transactions
          .commit(operations, idempotentBy: Option.of(operations.first))
          .run();

      expect(_right(repeat), unit);
      final withoutMarker = await transactions.commit(write()).run();
      expect(_left(withoutMarker), isA<TransactionRejected>());
    });

    test('a taken id without idempotentBy is a conflict', () async {
      final result = await transactions.commit([
        posts.operations.createPost(
          postId: existingId,
          payload: _post('Duplicate'),
          permissions: const [],
        ),
      ]).run();

      expect(_left(result), isA<TransactionConflict>());
    });

    test('a conflict is not taken for a repeat when the row of idempotentBy '
        'is not there', () async {
      final id = newId('not-there');
      final create = posts.operations.createPost(
        postId: id,
        payload: _post('Never'),
        permissions: const [],
      );

      final result = await transactions.commit([
        create,
        posts.operations.createPost(
          postId: existingId,
          payload: _post('Duplicate'),
          permissions: const [],
        ),
      ], idempotentBy: Option.of(create)).run();

      expect(_left(result), isA<TransactionConflict>());
      expect(
        _left(await posts.getPost(postId: id).run()),
        isA<GetPostNotFound>(),
      );
    });

    test('a counter past its bound fails the commit, and nothing is '
        'applied', () async {
      final id = newId('bounded');

      final result = await transactions.commit([
        posts.operations.createPost(
          postId: id,
          payload: _post('Bounded'),
          permissions: const [],
        ),
        posts.operations.incrementPost(
          postId: existingId,
          column: PostFields.views,
          by: 1000000,
          max: const Option.of(5),
        ),
      ]).run();

      expect(_left(result), isA<TransactionRejected>());
      expect(
        _left(await posts.getPost(postId: id).run()),
        isA<GetPostNotFound>(),
      );
    });

    test('more operations than the plan allows are refused before the '
        'commit', () async {
      final result = await transactions.commit([
        for (var i = 0; i < 101; i++)
          posts.operations.updatePost(
            postId: existingId,
            payload: PostUpdatePayload(views: Option.of(i)),
          ),
      ]).run();

      expect(_left(result), isA<TransactionLimitExceeded>());
    });

    test('an update of a row that is not there is refused', () async {
      final result = await transactions.commit([
        posts.operations.updatePost(
          postId: PostId('tx-$run-missing'),
          payload: const PostUpdatePayload(views: Option.of(1)),
        ),
      ]).run();

      expect(_left(result), isA<TransactionRejected>());
    });
  });

  group('the transactions of the project', () {
    test('a user lists and deletes only the transactions they opened; the '
        'key sees them all', () async {
      // Arrange: a user of this test, signed in on a client of their own.
      final userId = 'frl654-$run';
      final email = '$userId@example.com';
      const password = 'Passw0rd-frl654';
      final asUser = Client()
          .setEndpoint('https://appwrite.egortabula.dev/v1')
          .setProject('testproject');
      final users = TransactionsClient(tablesDB: TablesDB(asUser));
      // The Flutter SDK has no Users service: the user goes with the key.
      addTearDown(() async {
        final request = await HttpClient().deleteUrl(
          Uri.parse('https://appwrite.egortabula.dev/v1/users/$userId'),
        );
        request.headers
          ..set('X-Appwrite-Project', 'testproject')
          ..set('X-Appwrite-Key', apiKey);
        await (await request.close()).drain<void>();
      });
      await Account(
        asUser,
      ).create(userId: userId, email: email, password: password);
      await Account(
        asUser,
      ).createEmailPasswordSession(email: email, password: password);
      final ofUser = TransactionId(
        (await TablesDB(asUser).createTransaction(ttl: 60)).$id,
      );
      final ofKey = TransactionId(
        (await tablesDB.createTransaction(ttl: 60)).$id,
      );
      addTearDown(() => transactions.delete(ofKey).run());

      // Act
      final seenByUser = _right(await users.list().run());
      final seenByKey = _right(
        await transactions
            .list(orderBy: [TransactionFields.createdAt.desc])
            .run(),
      );
      final otherDeleted = _left(await users.delete(ofKey).run());
      _right(await users.delete(ofUser).run());

      // Assert
      expect(seenByUser.items.map((item) => item.id), [ofUser]);
      expect(seenByUser.total, const Some(1));
      expect(
        seenByKey.items.map((item) => item.id),
        containsAll([ofUser, ofKey]),
      );
      expect(otherDeleted, isA<DeleteTransactionNotFound>());
    });
  });
}
