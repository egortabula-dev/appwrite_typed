// Checks that one call of a named query is one call for an observer. Needs
// no server: the address does not exist, so every call ends in a failure.

import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';

class _Calls extends ClientObserver {
  final started = <String>[];
  final failed = <String>[];

  @override
  void onCall(ClientCall call) => started.add(call.method);

  @override
  void onFailure(ClientCall call, Object failure, Duration took) =>
      failed.add(call.method);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
  final client = Client()
      .setEndpoint('https://no-such-host.invalid/v1')
      .setProject('any');

  test(
    'a named query is told to the observer once, under its own name',
    () async {
      final calls = _Calls();
      final posts = PostsClient(
        tablesDB: TablesDB(client),
        databaseId: 'any',
        realtime: Realtime(client),
        observer: Some(calls),
      );

      await posts.getPostsByUser(userId: const AuthorId('u1')).run();
      await posts.getPosts().run();

      expect(calls.started, ['getPostsByUser', 'getPosts']);
      expect(calls.failed, ['getPostsByUser', 'getPosts']);
    },
  );
}
