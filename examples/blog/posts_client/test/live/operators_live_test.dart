// Checks the operators of update and upsert against a real Appwrite server:
// the change the server makes from the value a row has, alone, next to
// plain values, staged in a transaction and sent by `commit`.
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
  final createdIds = <PostId>[];
  PostId newId(String name) {
    final id = PostId('op-$run-$name');
    createdIds.add(id);
    return id;
  }

  final published = DateTime.utc(2026, 1, 10);

  /// A post with every column the operators change.
  Future<PostId> created(
    String name, {
    int views = 10,
    int likes = 0,
    List<String> tags = const ['a', 'b'],
    List<int> scores = const [3, 1, 2],
    bool filled = true,
  }) async {
    final id = newId(name);
    _right(
      await posts
          .createPost(
            postId: Option.of(id),
            payload: PostCreatePayload(
              title: 'Operators',
              views: views,
              likes: likes,
              type: PostType.text,
              tags: tags,
              scores: scores,
              isPinned: filled ? const Some(false) : const None(),
              publishedAt: filled ? Some(published) : const None(),
              rating: filled ? const Some(2) : const None(),
              subtitle: filled ? const Some('ab') : const None(),
            ),
          )
          .run(),
    );
    return id;
  }

  Future<PostDocument> read(PostId id) async =>
      _right(await posts.getPost(postId: id).run());

  tearDownAll(() async {
    for (final id in createdIds) {
      await posts.deletePost(postId: id).run();
    }
  });

  test('an update applies operators next to plain values', () async {
    final id = await created('mixed');

    final post = _right(
      await posts
          .updatePost(
            postId: id,
            payload: const PostUpdatePayload(title: Some('Changed')),
            operators: [
              PostOperators.views.increment(by: 5),
              PostOperators.tags.append(['c']),
              PostOperators.isPinned.toggle(),
              PostOperators.publishedAt.addDays(3),
              PostOperators.rating.multiply(1.5),
              PostOperators.subtitle.append('cd'),
            ],
          )
          .run(),
    );

    expect(post.title, 'Changed');
    expect(post.views, 15);
    expect(post.tags, ['a', 'b', 'c']);
    expect(post.isPinned, const Some(true));
    expect(post.publishedAt, Some(DateTime.utc(2026, 1, 13)));
    expect(post.rating, const Some(3));
    expect(post.subtitle, const Some('abcd'));
  });

  test('the number operators', () async {
    final id = await created('numbers', views: 100);
    Future<int> views(ColumnOperator<PostDocument> operator) async => _right(
      await posts.updatePost(postId: id, operators: [operator]).run(),
    ).views;

    expect(await views(PostOperators.views.divide(3)), 33);
    expect(await views(PostOperators.views.modulo(10)), 3);
    expect(await views(PostOperators.views.power(2)), 9);
    expect(await views(PostOperators.views.multiply(4)), 36);
    expect(await views(PostOperators.views.decrement(by: 6)), 30);
  });

  test('the date and text operators', () async {
    final id = await created('dates');

    final moved = _right(
      await posts
          .updatePost(
            postId: id,
            operators: [
              PostOperators.publishedAt.subtractDays(10),
              PostOperators.subtitle.replace('b', 'Z'),
            ],
          )
          .run(),
    );
    expect(moved.publishedAt, Some(DateTime.utc(2025, 12, 31)));
    expect(moved.subtitle, const Some('aZ'));

    final before = DateTime.now().toUtc();
    final now = _right(
      await posts
          .updatePost(
            postId: id,
            operators: [PostOperators.publishedAt.setNow()],
          )
          .run(),
    );
    final setAt = now.publishedAt.getOrElse(
      () => fail('expected a date set by the server'),
    );
    expect(setAt.difference(before).inMinutes.abs(), lessThan(5));
  });

  test('the array operators', () async {
    final id = await created('arrays', tags: ['x', 'y', 'x']);
    Future<List<String>> tags(ColumnOperator<PostDocument> operator) async =>
        _right(
          await posts.updatePost(postId: id, operators: [operator]).run(),
        ).tags;

    expect(await tags(PostOperators.tags.prepend(['p'])), ['p', 'x', 'y', 'x']);
    expect(await tags(PostOperators.tags.insert(1, 'i')), [
      'p',
      'i',
      'x',
      'y',
      'x',
    ]);
    expect(await tags(PostOperators.tags.remove('x')), ['p', 'i', 'y']);
    expect(await tags(PostOperators.tags.intersect(['p', 'y', 'z'])), [
      'p',
      'y',
    ]);
    expect(await tags(PostOperators.tags.diff(['p'])), ['y']);
    expect(await tags(PostOperators.tags.append(['y', 'y'])), ['y', 'y', 'y']);
    expect(await tags(PostOperators.tags.unique()), ['y']);

    final scores = _right(
      await posts
          .updatePost(
            postId: id,
            operators: [
              PostOperators.scores.filter(ArrayCondition.greaterThan(1)),
            ],
          )
          .run(),
    ).scores;
    expect(scores, [3, 2]);
  });

  test('empty cells', () async {
    final id = await created('empty', tags: [], scores: [], filled: false);

    final post = _right(
      await posts
          .updatePost(
            postId: id,
            operators: [
              PostOperators.tags.append(['a']),
              PostOperators.isPinned.toggle(),
              PostOperators.publishedAt.addDays(1),
              PostOperators.rating.increment(by: 2),
              PostOperators.subtitle.append('s'),
            ],
          )
          .run(),
    );

    expect(post.tags, ['a']);
    expect(post.isPinned, const Some(true));
    expect(post.publishedAt, const None());
    expect(post.rating, const Some(2));
    expect(post.subtitle, const Some('s'));
  });

  group('a bound', () {
    test('of the column skips the change instead of passing it', () async {
      final id = await created('column-bound');

      final post = _right(
        await posts
            .updatePost(
              postId: id,
              operators: [
                PostOperators.likes.decrement(),
                PostOperators.rating.multiply(10),
              ],
            )
            .run(),
      );

      expect(post.likes, 0, reason: 'min 0 of the column');
      expect(post.rating, const Some(2), reason: 'max 5 of the column');
    });

    test('of the call skips the change, and can be reached', () async {
      final id = await created('call-bound');

      final reached = _right(
        await posts
            .updatePost(
              postId: id,
              operators: [
                PostOperators.views.increment(
                  by: 5,
                  onlyUpTo: const Some(15),
                ),
              ],
            )
            .run(),
      );
      expect(reached.views, 15);

      final skipped = _right(
        await posts
            .updatePost(
              postId: id,
              operators: [
                PostOperators.views.increment(onlyUpTo: const Some(15)),
              ],
            )
            .run(),
      );
      expect(skipped.views, 15);
    });
  });

  group('the server rejects', () {
    test('text longer than the column', () async {
      final id = await created('too-long');

      final result = await posts
          .updatePost(
            postId: id,
            operators: [PostOperators.subtitle.append('x' * 30)],
          )
          .run();

      expect(_left(result), isA<UpdatePostRejected>());
      expect((await read(id)).subtitle, const Some('ab'));
    });

    test('a position past the end of the array', () async {
      final id = await created('past-end');

      final result = await posts
          .updatePost(
            postId: id,
            operators: [PostOperators.tags.insert(99, 'z')],
          )
          .run();

      expect(_left(result), isA<UpdatePostRejected>());
    });
  });

  group('the client refuses before sending', () {
    test('an invalid argument', () async {
      final id = await created('invalid');

      final result = await posts
          .updatePost(postId: id, operators: [PostOperators.views.divide(0)])
          .run();

      expect(
        _left(result),
        isA<UpdatePostInvalidOperator>().having(
          (failure) => failure.problem,
          'problem',
          const OperatorZeroDivisor('views'),
        ),
      );
    });

    test('a column the payload also sets', () async {
      final id = await created('also-set');

      final result = await posts
          .updatePost(
            postId: id,
            payload: const PostUpdatePayload(views: Some(1)),
            operators: [PostOperators.views.increment()],
          )
          .run();

      expect(
        _left(result),
        isA<UpdatePostInvalidOperator>().having(
          (failure) => failure.problem,
          'problem',
          const OperatorColumnAlsoSet('views'),
        ),
      );
      expect((await read(id)).views, 10);
    });
  });

  group('upsert', () {
    PostCreatePayload payload() => const PostCreatePayload(
      title: 'Upserted',
      views: 0,
      likes: 0,
      type: PostType.text,
    );

    test('of a new row starts an operator from an empty cell', () async {
      final id = newId('upsert-new');

      final post = _right(
        await posts
            .upsertPost(
              postId: id,
              payload: payload(),
              operators: [
                PostOperators.views.increment(by: 5),
                PostOperators.tags.append(['new']),
              ],
            )
            .run(),
      );

      expect(post.views, 5);
      expect(post.tags, ['new']);
    });

    test('of an existing row starts an operator from its value', () async {
      final id = await created('upsert-existing');

      final post = _right(
        await posts
            .upsertPost(
              postId: id,
              payload: payload(),
              operators: [PostOperators.views.increment(by: 5)],
            )
            .run(),
      );

      expect(post.views, 15);
      expect(post.title, 'Upserted');
    });
  });

  group('in a transaction', () {
    test('a staged update applies its operators on commit', () async {
      final id = await created('staged');

      final result = await transactions
          .run(
            body: (tx) => posts
                .staged(tx)
                .updatePost(
                  postId: id,
                  operators: [
                    PostOperators.views.multiply(3),
                    PostOperators.tags.append(['t']),
                  ],
                )
                .mapLeft<Object>((e) => e),
            onException: (exception) => exception,
          )
          .run();

      expect(_right(result), unit);
      final post = await read(id);
      expect(post.views, 30);
      expect(post.tags, ['a', 'b', 't']);
    });

    test('commit sends the operators of an update and an upsert', () async {
      final existing = await created('commit-update');
      final fresh = newId('commit-upsert');

      final result = await transactions.commit([
        posts.operations.updatePost(
          postId: existing,
          operators: [
            PostOperators.views.increment(by: 5),
            PostOperators.subtitle.append('!'),
          ],
        ),
        posts.operations.upsertPost(
          postId: fresh,
          payload: const PostCreatePayload(
            title: 'Committed',
            views: 0,
            likes: 0,
            type: PostType.text,
          ),
          permissions: const [],
          operators: [PostOperators.views.increment(by: 7)],
        ),
      ]).run();

      expect(_right(result), unit);
      final updated = await read(existing);
      expect(updated.views, 15);
      expect(updated.subtitle, const Some('ab!'));
      expect((await read(fresh)).views, 7);
    });

    test('commit refuses an invalid operator before sending', () async {
      final id = await created('commit-invalid');

      final result = await transactions.commit([
        posts.operations.updatePost(
          postId: id,
          operators: [PostOperators.tags.append([])],
        ),
      ]).run();

      expect(_left(result), isA<TransactionRejected>());
    });
  });
}
