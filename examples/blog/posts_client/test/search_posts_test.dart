// Checks which queries `searchPosts` sends: a filter whose `$?` parameter
// is not given is left out, and a group left with one filter is that filter.

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:posts_client/posts_client.dart';

class _MockTablesDB extends Mock implements TablesDB {}

class _MockRealtime extends Mock implements Realtime {}

void main() {
  late _MockTablesDB tablesDB;
  late PostsClient posts;

  setUp(() {
    tablesDB = _MockTablesDB();
    posts = PostsClient(
      tablesDB: tablesDB,
      databaseId: 'db',
      realtime: _MockRealtime(),
    );
    when(
      () => tablesDB.listRows(
        databaseId: any(named: 'databaseId'),
        tableId: any(named: 'tableId'),
        queries: any(named: 'queries'),
        total: any(named: 'total'),
        ttl: any(named: 'ttl'),
      ),
    ).thenAnswer((_) async => RowList(total: 0, rows: const []));
  });

  /// The filters [posts] sent, without the select, the sort and the limit.
  List<String> sentFilters() {
    final queries =
        verify(
              () => tablesDB.listRows(
                databaseId: 'db',
                tableId: 'posts',
                queries: captureAny(named: 'queries'),
                total: true,
              ),
            ).captured.single
            as List<String>;
    return queries
        .where(
          (query) =>
              !query.contains('"select"') &&
              !query.contains('"orderDesc"') &&
              !query.contains('"limit"'),
        )
        .toList();
  }

  test('with nothing given, no filter is sent', () async {
    await posts.searchPosts().run();

    expect(sentFilters(), isEmpty);
  });

  test('with everything given, every filter is sent', () async {
    await posts
        .searchPosts(
          type: const Some(PostType.video),
          query: const Some('dart'),
          excludeIds: const Some([PostId('p1'), PostId('p2')]),
          authorName: const Some('Ann'),
        )
        .run();

    expect(sentFilters(), [
      Query.equal('type', 'video'),
      Query.or([
        Query.contains('title', 'dart'),
        Query.contains('body', 'dart'),
      ]),
      Query.and([Query.notEqual(r'$id', 'p1'), Query.notEqual(r'$id', 'p2')]),
      Query.equal('user.name', 'Ann'),
    ]);
  });

  test('an empty list to leave out sends nothing', () async {
    await posts.searchPosts(excludeIds: const Some([])).run();

    expect(sentFilters(), isEmpty);
  });
}
