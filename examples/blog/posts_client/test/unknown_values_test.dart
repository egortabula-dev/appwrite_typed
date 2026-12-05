// Checks what an observer hears when the server holds values of enums this
// build does not know. A local server answers in place of Appwrite.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';

Map<String, Object?> _row(String id, {String type = 'text', String? gender}) =>
    {
      r'$id': id,
      r'$createdAt': '2026-12-01T10:00:00.000+00:00',
      r'$updatedAt': '2026-12-01T10:00:00.000+00:00',
      r'$permissions': <String>[],
      r'$tableId': 'posts',
      r'$databaseId': 'any',
      'title': 'Post $id',
      'views': 1,
      'likes': 0,
      'type': type,
      if (gender != null)
        'user': {
          r'$id': 'u1',
          r'$createdAt': '2026-12-01T10:00:00.000+00:00',
          r'$updatedAt': '2026-12-01T10:00:00.000+00:00',
          r'$permissions': <String>[],
          r'$tableId': 'users',
          r'$databaseId': 'any',
          'name': 'Ann',
          'gender': gender,
        },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );

  late HttpServer server;
  late List<List<Map<String, Object?>>> pages;
  late List<String> lines;
  late PostsClient posts;

  setUp(() async {
    lines = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final rows = pages.isEmpty
            ? <Map<String, Object?>>[]
            : pages.removeAt(0);
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'total': rows.length, 'rows': rows}));
        await request.response.close();
      });
    final client = Client()
        .setEndpoint('http://127.0.0.1:${server.port}/v1')
        .setProject('any');
    posts = PostsClient(
      tablesDB: TablesDB(client),
      databaseId: 'any',
      realtime: Realtime(client),
      observer: Some(LineObserver(lines.add)),
    );
  });

  tearDown(() => server.close(force: true));

  Iterable<String> unknown() => lines
      .where((line) => line.startsWith('?'))
      .map((line) => line.split('unknown value: ').last);

  test(
    'a page reports each unknown value once, with the related row',
    () async {
      pages = [
        [
          _row('p1', type: 'audio', gender: 'nonbinary'),
          _row('p2', type: 'audio', gender: 'nonbinary'),
          _row('p3', type: 'audio'),
          _row('p4'),
        ],
      ];

      final result = await posts.getPosts().run();

      expect(result.getRight().toNullable()!.items, hasLength(4));
      expect(unknown(), ['posts.type = audio', 'users.gender = nonbinary']);
    },
  );

  test('a read of every page reports a value once in the walk', () async {
    pages = [
      [_row('p1', type: 'audio'), _row('p2', type: 'audio')],
      [_row('p3', type: 'audio'), _row('p4', type: 'podcast')],
      [_row('p5', type: 'audio')],
    ];

    final read = await posts.getAllPosts(pageSize: 2).toList();

    expect(read, hasLength(3));
    expect(unknown(), ['posts.type = audio', 'posts.type = podcast']);
  });

  test('a shape that does not read the enum reports nothing', () async {
    pages = [
      [_row('p1', type: 'audio')],
    ];

    final result = await posts.getPostPreviews().run();

    expect(result.isRight(), isTrue);
    expect(unknown(), isEmpty);
  });

  test('known values report nothing, and the model tells its own', () async {
    pages = [
      [_row('p1', gender: 'male')],
    ];

    final page = (await posts.getPosts().run()).getRight().toNullable()!;

    expect(unknown(), isEmpty);
    expect(page.items.single.unknownValues, isEmpty);
  });
}
