// Checks what the generated clients return when the server cannot be
// reached. Needs no server and no key: the address does not exist.

import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';

class _Failures extends ClientObserver {
  final seen = <Object>[];

  @override
  void onFailure(ClientCall call, Object failure, Duration took) =>
      seen.add(failure);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );

  // `.invalid` never resolves: this is a device without a network.
  final client = Client()
      .setEndpoint('https://no-such-host.invalid/v1')
      .setProject('any');
  final failures = _Failures();
  final posts = PostsClient(
    tablesDB: TablesDB(client),
    databaseId: 'any',
    realtime: Realtime(client),
    observer: Some(failures),
  );
  final images = PostImagesClient(
    storage: Storage(client),
    realtime: Realtime(client),
  );

  test('reading a row without a connection is NoConnection', () async {
    final result = await posts.getPost(postId: const PostId('p1')).run();

    expect(result.getLeft().toNullable(), isA<GetPostNoConnection>());
    expect(failures.seen.last, isA<GetPostNoConnection>());
  });

  test('reading a page without a connection is NoConnection', () async {
    final result = await posts.getPosts().run();

    expect(result.getLeft().toNullable(), isA<GetPostsNoConnection>());
  });

  test('deleting a row without a connection is NoConnection', () async {
    final result = await posts.deletePost(postId: const PostId('p1')).run();

    expect(result.getLeft().toNullable(), isA<DeletePostNoConnection>());
  });

  test('reading a file without a connection is NoConnection', () async {
    final result = await images
        .getPostImage(postImageId: const PostImageId('f1'))
        .run();

    expect(result.getLeft().toNullable(), isA<GetFileNoConnection>());
  });

  group('a server that takes the connection and never answers', () {
    late ServerSocket silent;
    late PostsClient slow;

    setUp(() async {
      silent = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0)
        ..listen((socket) {});
      final stalled = Client()
          .setEndpoint('http://127.0.0.1:${silent.port}/v1')
          .setProject('any');
      slow = PostsClient(
        tablesDB: TablesDB(stalled),
        databaseId: 'any',
        realtime: Realtime(stalled),
        observer: Some(failures),
        timeout: const Some(Duration(milliseconds: 500)),
      );
    });

    tearDown(() => silent.close());

    test('a read gives up at the limit of the client with TimedOut', () async {
      final watch = Stopwatch()..start();

      final result = await slow.getPost(postId: const PostId('p1')).run();

      expect(result.getLeft().toNullable(), isA<GetPostTimedOut>());
      expect(watch.elapsedMilliseconds, inInclusiveRange(450, 3000));
      expect(failures.seen.last, isA<GetPostTimedOut>());
    });

    test('a write gives up the same way', () async {
      final result = await slow.deletePost(postId: const PostId('p1')).run();

      expect(result.getLeft().toNullable(), isA<DeletePostTimedOut>());
    });
  });

  group('a server that is away for a while', () {
    late HttpServer server;
    late PostsClient retrying;
    late PostsClient plain;
    late int requests;
    late int failing;
    final lines = <String>[];

    setUp(() async {
      requests = 0;
      lines.clear();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
        ..listen((request) async {
          requests++;
          request.response.headers.contentType = ContentType.json;
          if (requests <= failing) {
            request.response
              ..statusCode = 503
              ..write('{"message":"away","code":503}');
          } else {
            request.response.write('{"total":0,"rows":[]}');
          }
          await request.response.close();
        });
      final away = Client()
          .setEndpoint('http://127.0.0.1:${server.port}/v1')
          .setProject('any');
      retrying = PostsClient(
        tablesDB: TablesDB(away),
        databaseId: 'any',
        realtime: Realtime(away),
        observer: Some(LineObserver(lines.add)),
        retry: const Some(
          RetryPolicy(firstPause: Duration(milliseconds: 10)),
        ),
      );
      plain = PostsClient(
        tablesDB: TablesDB(away),
        databaseId: 'any',
        realtime: Realtime(away),
      );
    });

    tearDown(() => server.close(force: true));

    test('a read is repeated until it succeeds', () async {
      failing = 2;

      final result = await retrying.getPosts().run();

      expect(result.isRight(), isTrue);
      expect(requests, 3);
      expect([for (final line in lines) line[0]], ['→', '↻', '↻', '✓']);
    });

    test('a read of every page repeats the page', () async {
      failing = 2;

      final pages = await retrying.getAllPosts().toList();

      expect(pages.single.isRight(), isTrue);
      expect(requests, 3);
      expect([for (final line in lines) line[0]], ['◉', '↻', '↻', '○']);
    });

    test('a read gives up with the failure it would have without '
        'retries', () async {
      failing = 100;

      final result = await retrying.getPosts().run();

      expect(result.getLeft().toNullable(), isA<GetPostsServerError>());
      expect(requests, 3);
    });

    test('a write is sent once', () async {
      failing = 100;

      final result = await retrying
          .deletePost(postId: const PostId('p1'))
          .run();

      expect(result.getLeft().toNullable(), isA<DeletePostServerError>());
      expect(requests, 1);
    });

    test('without a policy a read is sent once too', () async {
      failing = 100;

      await plain.getPosts().run();

      expect(requests, 1);
    });
  });
}
