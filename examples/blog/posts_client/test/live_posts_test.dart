// Checks a live list of the generated client, whose model has a related row:
// what an event does to it, what it asks the server for, and what the
// observer hears. No server: the SDK is replaced by fakes.

import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' show Row, RowList;
import 'package:flutter/widgets.dart' hide Row;
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';

Map<String, Object?> _row(
  String id, {
  int second = 0,
  bool isPinned = true,
  bool hasAuthor = true,
}) => {
  r'$id': id,
  r'$sequence': id.substring(1),
  r'$createdAt': '2026-12-01T10:00:00.000+00:00',
  r'$updatedAt': '2026-12-01T10:00:0$second.000+00:00',
  r'$permissions': <String>[],
  r'$tableId': 'posts',
  r'$databaseId': 'any',
  'title': 'Post $id',
  'views': 1,
  'likes': 0,
  'type': 'text',
  'isPinned': isPinned,
  if (hasAuthor)
    'user': {
      r'$id': 'u1',
      r'$createdAt': '2026-12-01T10:00:00.000+00:00',
      r'$updatedAt': '2026-12-01T10:00:00.000+00:00',
      'name': 'Ann',
      'gender': 'female',
    },
};

class _Rows extends Fake implements TablesDB {
  List<Map<String, Object?>> rows = [];
  final queries = <List<Object?>>[];

  @override
  Future<RowList> listRows({
    required String databaseId,
    required String tableId,
    List<String>? queries,
    String? transactionId,
    bool? total,
    int? ttl,
  }) async {
    this.queries.add([for (final query in queries!) jsonDecode(query)]);
    return RowList(total: 0, rows: rows.map(Row.fromMap).toList());
  }
}

class _Events extends Fake implements Realtime {
  final _source = StreamController<RealtimeMessage>.broadcast(sync: true);
  final channels = <Object>[];

  @override
  RealtimeSubscription subscribe(
    List<Object> channels, {
    List<String> queries = const [],
  }) {
    this.channels.addAll(channels);
    expect(queries, isEmpty, reason: 'a row that stops matching tells nobody');
    return RealtimeSubscription(
      close: () async {},
      unsubscribe: () async {},
      update: ({channels, queries}) async {},
      channels: [for (final channel in channels) '$channel'],
      queries: queries,
      controller: _source,
    );
  }

  void send(String action, Map<String, Object?> row) => _source.add(
    RealtimeMessage(
      events: [
        'tablesdb.any.tables.posts.rows.${row[r'$id']}.$action',
      ],
      payload: row,
      channels: const [],
      timestamp: '',
    ),
  );
}

void main() {
  testWidgets('an event of a post with an author makes the list read, and a '
      'post that is no longer pinned leaves without that', (tester) async {
    // Arrange
    final tables = _Rows()..rows = [_row('p2'), _row('p1')];
    final events = _Events();
    final lines = <String>[];
    final posts = PostsClient(
      tablesDB: tables,
      databaseId: 'any',
      realtime: events,
      observer: Some(LineObserver(lines.add)),
    );
    final states = <LiveRowsState<PostDocument>>[];
    List<String> shown() => [
      for (final post in states.last.rows) post.id.value,
    ];

    // Act & Assert
    final listening = posts
        .livePinnedPosts(type: const Some(PostType.text))
        .states
        .listen(states.add);
    await tester.pump(const Duration(seconds: 6));
    expect(states.first.isLoaded, isFalse);
    expect(shown(), ['p2', 'p1']);
    expect(states.last.rows.first.user.isSome(), isTrue);
    expect(
      [
        for (final query in tables.queries.single.skip(1))
          if (query case final Map<String, dynamic> query)
            '${query['method']} ${query['attribute']}',
      ],
      [
        'equal isPinned',
        'equal type',
        r'orderDesc $createdAt',
        r'orderDesc $sequence',
        'limit null',
      ],
    );

    events.send(
      'update',
      _row('p2', second: 1, isPinned: false, hasAuthor: false),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(shown(), ['p1']);
    expect(tables.queries, hasLength(1));

    tables.rows = [_row('p3'), _row('p1')];
    events.send('create', _row('p3', hasAuthor: false));
    await tester.pump(const Duration(seconds: 3));
    expect(shown(), ['p3', 'p1']);
    expect(tables.queries, hasLength(2));

    await listening.cancel();
    expect(lines, hasLength(2));
    expect(lines, everyElement(contains('PostsClient.livePinnedPosts')));
  });

  testWidgets('a screen that is built again goes on with the same list', (
    tester,
  ) async {
    // Arrange
    final tables = _Rows()..rows = [_row('p1')];
    final live = PostsClient(
      tablesDB: tables,
      databaseId: 'any',
      realtime: _Events(),
    ).livePosts();
    final built = <bool>[];
    Widget screen() => StreamBuilder(
      stream: live.states,
      builder: (context, snapshot) {
        built.add(snapshot.data?.isLoaded ?? false);
        return const SizedBox();
      },
    );
    await tester.pumpWidget(screen());
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(built.last, isTrue);
    built.clear();

    // Act
    await tester.pumpWidget(screen());
    await tester.pump(const Duration(seconds: 6));

    // Assert
    expect(built, isNotEmpty);
    expect(built, everyElement(isTrue));
    expect(tables.queries, hasLength(1));

    await tester.pumpWidget(const SizedBox());
  });
}
