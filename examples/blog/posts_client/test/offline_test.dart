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
}
