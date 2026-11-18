// Checks the narrow authors client against a real Appwrite server.
//
// The `users` table is read here as authors: three chosen columns and no
// writes. The rows on the server hold more columns, some of them empty where
// the schema requires a value; none of that reaches this client.
//
// Skipped unless APPWRITE_API_KEY is set. Changes nothing on the server.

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
  final authors = AuthorsClient(tablesDB: tablesDB, databaseId: 'production');

  late List<AuthorDocument> all;

  setUpAll(() async {
    final page = _right(await authors.getAuthors(limit: 100).run());
    expect(
      page.failures,
      isEmpty,
      reason: 'the chosen columns of every row must decode',
    );
    all = page.items;
    expect(all, isNotEmpty);
  });

  test('the server is asked for the chosen columns only', () async {
    final raw = await tablesDB.listRows(
      databaseId: 'production',
      tableId: 'users',
      queries: [
        Query.select(['name', 'bio', 'social']),
        Query.limit(1),
      ],
    );

    final columns = raw.rows.single.data.keys
        .where((key) => !key.startsWith(r'$'))
        .toSet();
    expect(columns, {'name', 'bio', 'social'});
  });

  test('getAuthor returns the same row as the list', () async {
    final sample = all.first;

    final author = _right(await authors.getAuthor(authorId: sample.id).run());

    expect(author, sample);
    expect(author.name, isNotEmpty);
  });

  test('a filter can use a column that is not loaded', () async {
    final adults = _right(
      await authors
          .getAuthors(
            where: [AuthorFields.age.greaterThanEqual(18)],
            limit: 100,
          )
          .run(),
    );
    final minors = _right(
      await authors
          .getAuthors(where: [AuthorFields.age.lessThan(18)], limit: 100)
          .run(),
    );

    // The other live test creates a user of its own while this one runs, so
    // the comparison is limited to the rows seen at the start.
    final adultIds = adults.items.map((a) => a.id).toSet();
    final minorIds = minors.items.map((a) => a.id).toSet();
    expect(adultIds.intersection(minorIds), isEmpty);
    expect(adultIds.union(minorIds), containsAll(all.map((a) => a.id)));
  });

  test('the named query from the spec runs', () async {
    final sample = all.first;
    final prefix = sample.name.substring(0, 3);

    final page = _right(
      await authors.findAuthorsByName(prefix: prefix, limit: 100).run(),
    );

    expect(page.items.map((a) => a.id), contains(sample.id));
    expect(
      page.items.map((a) => a.name),
      everyElement(startsWith(prefix)),
    );
  });
}
