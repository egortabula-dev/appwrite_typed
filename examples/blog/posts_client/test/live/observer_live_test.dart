// Checks that a ClientObserver hears about the calls of a generated client
// against a real Appwrite server.
//
// Skipped unless APPWRITE_API_KEY is set. Reads only.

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

class _Recorder extends ClientObserver {
  final events = <String>[];
  final failures = <Object>[];

  @override
  void onCall(ClientCall call) => events.add('call $call');

  @override
  void onSuccess(ClientCall call, Duration took) => events.add('success $call');

  @override
  void onFailure(ClientCall call, Object failure, Duration took) {
    events.add('failure $call');
    failures.add(failure);
  }

  @override
  void onListen(ClientCall call) => events.add('listen $call');

  @override
  void onClose(ClientCall call, Duration lasted) => events.add('close $call');
}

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
  final recorder = _Recorder();
  final posts = PostsClient(
    tablesDB: tablesDB,
    databaseId: 'production',
    realtime: Realtime(tablesDB.client),
    observer: Some(recorder),
  );

  setUp(recorder.events.clear);

  test('a call that succeeds is heard starting and succeeding', () async {
    final page = await posts.getPosts(limit: 1).run();

    expect(page.isRight(), isTrue);
    expect(recorder.events, [
      'call PostsClient.getPosts(table posts)',
      'success PostsClient.getPosts(table posts)',
    ]);
  });

  test('a call that fails is heard with the id it was given and the typed '
      'failure', () async {
    final result = await posts
        .getPost(postId: const PostId('no-such-post'))
        .run();

    expect(result.isLeft(), isTrue);
    expect(recorder.events, [
      'call PostsClient.getPost(table posts, no-such-post)',
      'failure PostsClient.getPost(table posts, no-such-post)',
    ]);
    expect(recorder.failures.single, isA<GetPostNotFound>());
  });

  test('a stream is heard when listening starts and when it is '
      'cancelled', () async {
    final listening = posts.watchPosts().listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await listening.cancel();

    expect(recorder.events, [
      'listen PostsClient.watchPosts(table posts)',
      'close PostsClient.watchPosts(table posts)',
    ]);
  });
}
