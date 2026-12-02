// Checks how a client reads every row: `getEveryAuthor` (`all: true`) as
// one list that is whole or fails, `getAllAuthors` as a stream of pages.

import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:posts_client/posts_client.dart';

class _MockTablesDB extends Mock implements TablesDB {}

Row _author(int number, {bool isBroken = false}) => Row.fromMap({
  r'$id': 'a$number',
  r'$sequence': '$number',
  r'$tableId': 'users',
  r'$databaseId': 'db',
  r'$createdAt': '2026-12-02T10:00:00.000+00:00',
  r'$updatedAt': '2026-12-02T10:00:00.000+00:00',
  r'$permissions': <String>[],
  // A row without its required name does not decode.
  if (!isBroken) 'name': 'Author $number',
  'social': <String>[],
});

void main() {
  late _MockTablesDB tablesDB;
  late AuthorsClient authors;

  /// The limit and the cursor of each request, in order.
  late List<(int, String?)> asked;

  /// Answers as a table of [count] authors; the ones in [broken] do not
  /// decode.
  void serve(int count, {Set<int> broken = const {}}) {
    when(
      () => tablesDB.listRows(
        databaseId: any(named: 'databaseId'),
        tableId: any(named: 'tableId'),
        queries: any(named: 'queries'),
        total: any(named: 'total'),
        ttl: any(named: 'ttl'),
      ),
    ).thenAnswer((invocation) async {
      final queries = [
        for (final query in invocation.namedArguments[#queries] as List<String>)
          jsonDecode(query) as Map<String, dynamic>,
      ];
      Object? valueOf(String method) => queries
          .where((query) => query['method'] == method)
          .map((query) => (query['values'] as List<dynamic>).first)
          .firstOrNull;
      final limit = valueOf('limit')! as int;
      final cursor = valueOf('cursorAfter') as String?;
      asked.add((limit, cursor));
      expect(invocation.namedArguments[#total], isFalse);
      final start = cursor == null ? 0 : int.parse(cursor.substring(1)) + 1;
      return RowList(
        total: 0,
        rows: [
          for (var i = start; i < count && i < start + limit; i++)
            _author(i, isBroken: broken.contains(i)),
        ],
      );
    });
  }

  setUp(() {
    tablesDB = _MockTablesDB();
    authors = AuthorsClient(tablesDB: tablesDB, databaseId: 'db');
    asked = [];
  });

  group('getEveryAuthor', () {
    test('reads page after page and gives one list', () async {
      serve(250);

      final result = await authors.getEveryAuthor().run();

      result.match((failure) => fail('$failure'), (rows) {
        expect(rows, hasLength(250));
        expect(rows.last.id, const AuthorId('a249'));
      });
      expect(asked, [(100, null), (100, 'a99'), (100, 'a199')]);
    });

    test('a row that does not decode fails the whole list', () async {
      serve(250, broken: {120});

      final result = await authors.getEveryAuthor().run();

      expect(
        result.getLeft().toNullable(),
        isA<GetAuthorsMalformedRow>().having(
          (failure) => failure.failure.itemId,
          'itemId',
          'a120',
        ),
      );
      expect(asked, hasLength(2));
    });
  });

  group('getAllAuthors', () {
    test('gives the pages one after another, a row that does not decode '
        'among the failures of its page', () async {
      serve(5, broken: {3});

      final read = await authors.getAllAuthors(pageSize: 2).toList();

      expect(asked, [(2, null), (2, 'a1'), (2, 'a3')]);
      expect(
        [for (final page in read) page.toNullable()!.items.length],
        [2, 1, 1],
      );
      expect(read[1].toNullable()!.failures.single.itemId, 'a3');
    });

    test('stops after maxPages', () async {
      serve(50);

      final read = await authors
          .getAllAuthors(pageSize: 10, maxPages: const Some(2))
          .toList();

      expect(read, hasLength(2));
    });
  });
}
