// Checks the realtime streams against a real Appwrite server.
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

/// Listens to a stream of events and keeps what arrives.
class _Listener {
  _Listener(Stream<_Event> stream) {
    _subscription = stream.listen(results.add);
  }

  final results = <_Event>[];
  late final StreamSubscription<_Event> _subscription;

  List<RowEvent<PostId, PostEventDocument>> get events =>
      results.map(_right).toList();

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
  final transactions = TransactionsClient(tablesDB: tablesDB);

  final run = DateTime.now().millisecondsSinceEpoch;
  var counter = 0;
  final created = <PostId>[];
  PostId newId() {
    final id = PostId('rt-$run-${counter++}');
    created.add(id);
    return id;
  }

  PostCreatePayload payload({String title = 'Realtime', int views = 1}) =>
      PostCreatePayload(
        title: title,
        views: views,
        likes: 0,
        type: PostType.text,
      );

  Future<void> create(PostId id, {int views = 1}) async => _right(
    await posts
        .createPost(
          payload: payload(views: views),
          postId: Option.of(id),
        )
        .run(),
  );

  tearDownAll(() async {
    for (final id in created) {
      await posts.deletePost(postId: id).run();
    }
    await realtime.disconnect();
  });

  test('an update by operators reaches the stream with its results, '
      'directly, staged and in a commit', () async {
    // Arrange
    final id = newId();
    await create(id, views: 10);
    final listener = _Listener(
      posts.watchPosts(where: [PostFields.id.equal(id)]),
    );
    await _settle();

    // Act
    _right(
      await posts
          .updatePost(
            postId: id,
            operators: [
              PostOperators.views.increment(by: 5),
              PostOperators.tags.append(['live']),
            ],
          )
          .run(),
    );
    _right(
      await transactions
          .run(
            body: (tx) => posts
                .staged(tx)
                .updatePost(
                  postId: id,
                  operators: [PostOperators.views.multiply(2)],
                )
                .mapLeft<Object>((e) => e),
            onException: (exception) => exception,
          )
          .run(),
    );
    _right(
      await transactions.commit([
        posts.operations.updatePost(
          postId: id,
          operators: [PostOperators.isPinned.toggle()],
        ),
      ]).run(),
    );
    await _settle();
    await listener.cancel();

    // Assert
    final events = listener.events;
    expect(events, hasLength(3));
    final rows = [
      for (final event in events)
        (event as RowUpdated<PostId, PostEventDocument>).row,
    ];
    expect(rows[0].views, 15);
    expect(rows[0].tags, ['live']);
    expect(rows[1].views, 30);
    expect(rows[2].isPinned, const Some(true));
  });

  group('watchPosts', () {
    test(
      'reports a creation, a change, a counter, an upsert and a deletion',
      () async {
        // Arrange
        final id = newId();
        final listener = _Listener(
          posts.watchPosts(where: [PostFields.id.equal(id)]),
        );
        await _settle();

        // Act
        await create(id);
        _right(
          await posts
              .updatePost(
                postId: id,
                payload: const PostUpdatePayload(title: Option.of('Changed')),
              )
              .run(),
        );
        _right(
          await posts.incrementPost(postId: id, column: PostFields.likes).run(),
        );
        _right(
          await posts
              .upsertPost(
                postId: id,
                payload: payload(title: 'Upserted'),
              )
              .run(),
        );
        _right(await posts.deletePost(postId: id).run());
        await _settle();
        await listener.cancel();

        // Assert
        final events = listener.events;
        expect(events, hasLength(5));
        expect(
          events[0],
          isA<RowCreated<PostId, PostEventDocument>>()
              .having((e) => e.row.id, 'id', id)
              .having((e) => e.row.title, 'title', 'Realtime')
              .having(
                (e) => e.row.type,
                'type',
                const KnownValue(PostType.text),
              )
              .having((e) => e.row.body, 'body', const Option<String>.none()),
        );
        expect(
          events[1],
          isA<RowUpdated<PostId, PostEventDocument>>().having(
            (e) => e.row.title,
            'title',
            'Changed',
          ),
        );
        expect(
          events[2],
          isA<RowUpdated<PostId, PostEventDocument>>().having(
            (e) => e.row.likes,
            'likes',
            1,
          ),
        );
        expect(
          events[3],
          isA<RowUpserted<PostId, PostEventDocument>>().having(
            (e) => e.row.title,
            'title',
            'Upserted',
          ),
        );
        expect(
          events[4],
          isA<RowDeleted<PostId, PostEventDocument>>().having(
            (e) => e.id,
            'id',
            id,
          ),
        );
      },
    );

    test('where keeps only the events of the rows that match', () async {
      // Arrange
      final quiet = newId();
      final loud = newId();
      final listener = _Listener(
        posts.watchPosts(
          where: [
            PostFields.id.isIn([quiet, loud]),
            PostFields.views.greaterThan(100),
          ],
        ),
      );
      await _settle();

      // Act
      await create(quiet);
      await create(loud, views: 500);
      await _settle();
      await listener.cancel();

      // Assert
      expect(
        listener.events.single,
        isA<RowCreated<PostId, PostEventDocument>>().having(
          (e) => e.row.id,
          'id',
          loud,
        ),
      );
    });

    test(
      'where compares a date by the moment, also when it is the same',
      () async {
        // Arrange
        final id = newId();
        final post = _right(
          await posts
              .createPost(payload: payload(), postId: Option.of(id))
              .run(),
        );
        const date = PostFields.createdAt;
        final at = post.createdAt;
        final filters = {
          'equal': (date.equal(at), true),
          'isIn': (date.isIn([at]), true),
          'greaterThanEqual': (date.greaterThanEqual(at), true),
          'lessThanEqual': (date.lessThanEqual(at), true),
          'notEqual': (date.notEqual(at), false),
          'isNotIn': (date.isNotIn([at]), false),
          'greaterThan': (date.greaterThan(at), false),
          'lessThan': (date.lessThan(at), false),
        };
        final listeners = {
          for (final MapEntry(key: name, value: (filter, _)) in filters.entries)
            name: _Listener(
              posts.watchPosts(where: [PostFields.id.equal(id), filter]),
            ),
        };
        await _settle();

        // Act
        _right(
          await posts
              .updatePost(
                postId: id,
                payload: const PostUpdatePayload(views: Option.of(2)),
              )
              .run(),
        );
        await _settle();
        for (final listener in listeners.values) {
          await listener.cancel();
        }

        // Assert
        expect(
          {
            for (final MapEntry(key: name, value: listener)
                in listeners.entries)
              name: listener.events.isNotEmpty,
          },
          {
            for (final MapEntry(key: name, value: (_, matches))
                in filters.entries)
              name: matches,
          },
        );
      },
    );

    test('reports what a committed transaction did', () async {
      // Arrange
      final id = newId();
      final listener = _Listener(
        posts.watchPosts(where: [PostFields.id.equal(id)]),
      );
      await _settle();

      // Act
      _right(
        await transactions
            .run<CreatePostException, PostId>(
              onException: (e) => fail('transaction failed: $e'),
              body: (tx) => posts
                  .staged(tx)
                  .createPost(payload: payload(), postId: Option.of(id)),
            )
            .run(),
      );
      await _settle();
      await listener.cancel();

      // Assert
      expect(
        listener.events.single,
        isA<RowCreated<PostId, PostEventDocument>>(),
      );
    });

    test('stops reporting once the listener cancels', () async {
      // Arrange
      final id = newId();
      final listener = _Listener(
        posts.watchPosts(where: [PostFields.id.equal(id)]),
      );
      await _settle();
      await listener.cancel();

      // Act
      await create(id);
      await _settle();

      // Assert
      expect(listener.results, isEmpty);
    });
  });

  group('watchPost', () {
    test('reports only the events of that post', () async {
      // Arrange
      final watched = newId();
      final other = newId();
      await create(watched);
      final listener = _Listener(posts.watchPost(postId: watched));
      await _settle();

      // Act
      await create(other);
      _right(
        await posts
            .updatePost(
              postId: watched,
              payload: const PostUpdatePayload(views: Option.of(9)),
            )
            .run(),
      );
      await _settle();
      await listener.cancel();

      // Assert
      expect(
        listener.events.single,
        isA<RowUpdated<PostId, PostEventDocument>>()
            .having((e) => e.row.id, 'id', watched)
            .having((e) => e.row.views, 'views', 9),
      );
    });
  });
}
