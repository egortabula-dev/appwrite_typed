// The expected lists hold long texts split over lines.
// ignore_for_file: no_adjacent_strings_in_list

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

String _snapshot(String postIndexes, {String userIndexes = ''}) =>
    '''
{"appwrite": "2.7",
 "tables": [
  {"\$id": "users", "columns": [
    {"key": "name", "type": "varchar", "size": 255, "required": true},
    {"key": "bio", "type": "varchar", "size": 255, "required": false}
  ], "indexes": [$userIndexes]},
  {"\$id": "posts", "columns": [
    {"key": "title", "type": "varchar", "size": 255, "required": true},
    {"key": "slug", "type": "varchar", "size": 500, "required": true},
    {"key": "body", "type": "mediumtext", "required": true},
    {"key": "type", "type": "string", "format": "enum", "elements": ["text", "video"], "required": true},
    {"key": "isPinned", "type": "boolean", "required": true},
    {"key": "views", "type": "integer", "required": true},
    {"key": "likes", "type": "integer", "required": true},
    {"key": "tags", "type": "varchar", "size": 32, "required": false, "array": true},
    {"key": "user", "type": "relationship", "required": false, "relatedTable": "users", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ], "indexes": [$postIndexes]}
 ]}''';

Spec _spec(String methods) => Spec.fromYaml('''
appwrite: "2.7"
package: {name: blog_client}
tables:
  users: {client: false}
  posts:
$methods''');

Spec _query(String query) => _spec('    queries: {getSome: $query}');

/// What the queries of [spec] lack with the indexes of the arguments.
List<String> _missing(
  Spec spec, {
  String posts = '',
  String users = '',
  String? model,
}) {
  final snapshot = Snapshot.fromJson(_snapshot(posts, userIndexes: users));
  return [
    for (final index in missingIndexes(
      indexNeedsOf(spec, snapshot),
      snapshot,
      model: model == null ? null : Snapshot.fromJson(_snapshot(model)),
    ))
      '${index.tableId}: ${index.schema}',
  ];
}

Matcher _fails(String message, {String? hint}) => throwsA(
  isA<GenerationException>()
      .having((e) => e.message, 'message', message)
      .having((e) => e.hint, 'hint', hint ?? anything),
);

void main() {
  group('a query needs an index', () {
    for (final (what, query, expected) in [
      ('of nothing for every row', '{}', null),
      ('of a column it compares', '{where: [views == 1]}', 'views'),
      ('of a list of values', r'{where: [type in $types]}', 'type'),
      ('of a range', r'{where: [views >= $min]}', 'views'),
      ('of a sort', '{orderBy: [{views: desc}]}', 'views desc'),
      (
        'with the equal columns first and the sort last',
        r'{where: [isPinned == true, type == $type], orderBy: [{views: desc}]}',
        'isPinned, type, views desc',
      ),
      (
        'with the range last',
        r'{where: [views > $min, type == $type]}',
        'type, views',
      ),
      (
        'with the sort in the place of a range',
        r'{where: [views > $min, type == $type], orderBy: [likes]}',
        'type, likes',
      ),
      (
        'without a sort by a column that has one value',
        r'{where: [type == $type], orderBy: [type, views]}',
        'type, views',
      ),
      (
        'of none for what no index helps with',
        r'{where: [type != text, title contains $a, title startsWith $b, '
            r'tags contains $c, body isNotNull]}',
        null,
      ),
      ('of none for a random order', '{orderBy: [random]}', null),
      (
        'of none the server makes itself',
        r'{orderBy: [{$createdAt: desc}]}',
        null,
      ),
      ('of none for an id', r'{where: [$id in $ids], orderBy: [views]}', null),
      (
        'of none when a relationship finds the rows',
        r'{where: [user.$id == $userId], orderBy: [views]}',
        null,
      ),
      (
        'of the columns that are always there',
        r'{where: [type == $?type, views > $min]}',
        'views',
      ),
      (
        'of a filter that may be left out, when there is no other',
        r'{where: [views > $?min]}',
        'views',
      ),
      ('of none too long for the server', r'{where: [body == $body]}', null),
      (
        'of as many columns as fit',
        r'{where: [slug == $slug, title == $title, views == 1]}',
        'slug, title, views',
      ),
      (
        'without the column that does not fit',
        r'{where: [slug == $slug, type == text, title == $title, views == 1]}',
        'slug, type, views',
      ),
      (
        'without a sort that does not fit whole',
        r'{where: [slug == $slug], orderBy: [views, title, type]}',
        'slug',
      ),
    ]) {
      test(what, () {
        expect(_missing(_query(query)), [
          if (expected != null) 'posts: index on $expected',
        ]);
      });
    }

    test('of every branch of `or`, when nothing else finds the rows', () {
      const or = r'or: [views > $a, {and: [likes > $b, type == text]}]';

      expect(_missing(_query('{where: [{$or}]}')), [
        'posts: index on type, likes',
        'posts: index on views',
      ]);
      expect(_missing(_query('{where: [{$or}, isPinned == true]}')), [
        'posts: index on isPinned',
      ]);
      expect(
        _missing(_query(r'{where: [{or: [views > $a, title contains $b]}]}')),
        isEmpty,
      );
    });

    test('of the related table for a filter by a related row', () {
      final query = _query(r'{where: [user.name == $name], orderBy: [views]}');

      expect(_missing(query), ['users: index on name']);
      expect(
        _missing(query, users: '{"columns": ["name"], "type": "key"}'),
        isEmpty,
      );
    });

    test('for an aggregate, by its `where`', () {
      expect(
        _missing(
          _spec(r'''
    aggregates:
      countPopular:
        model: PopularCount
        groupBy: [type]
        select: {count: count(*)}
        where: [views > $min]
'''),
        ),
        ['posts: index on views'],
      );
    });
  });

  group('an index does for a query', () {
    const query =
        r'{where: [type == $type, isPinned == true], '
        'orderBy: [{views: desc}, {likes: asc}]}';
    for (final (what, columns, orders, isEnough) in [
      ('as it is', 'type,isPinned,views,likes', 'asc,asc,desc,asc', true),
      (
        'with the equal columns in another order and direction',
        'isPinned,type,views,likes',
        'desc,asc,desc,asc',
        true,
      ),
      ('read backwards', 'type,isPinned,views,likes', 'asc,asc,asc,desc', true),
      ('with more columns', 'type,isPinned,views,likes,title', '', false),
      (
        'with more columns in the right directions',
        'type,isPinned,views,likes,title',
        'asc,asc,desc,asc,asc',
        true,
      ),
      ('not with one direction turned', 'type,isPinned,views,likes', '', false),
      (
        'not without an equal column',
        'type,views,likes',
        'asc,desc,asc',
        false,
      ),
      ('not without half of the sort', 'type,isPinned,views', '', false),
      (
        'not with another column in between',
        'type,isPinned,title,views,likes',
        'asc,asc,asc,desc,asc',
        false,
      ),
    ]) {
      test(what, () {
        String list(String text) =>
            text.split(',').map((item) => '"$item"').join(', ');
        final directions = orders.isEmpty ? '' : '"orders": [${list(orders)}],';

        expect(
          _missing(
            _query(query),
            posts: '{"columns": [${list(columns)}], $directions "type": "key"}',
          ),
          isEnough ? isEmpty : hasLength(1),
        );
      });
    }

    test('when it finds the range of a query sorted by something else', () {
      expect(
        _missing(
          _query(r'{where: [type == $type, views > $min], orderBy: [likes]}'),
          posts: '{"columns": ["type", "views"], "type": "key"}',
        ),
        isEmpty,
      );
    });

    test('when it is a unique one of columns that all have a value', () {
      const unique = '{"columns": ["slug"], "type": "unique"}';

      expect(
        _missing(
          _query(r'{where: [slug == $slug, type == text], orderBy: [views]}'),
          posts: unique,
        ),
        isEmpty,
      );
      expect(_missing(_query('{orderBy: [slug]}'), posts: unique), isEmpty);
    });

    test('not when it is of another kind', () {
      expect(
        _missing(
          _query(r'{where: [title == $title]}'),
          posts: '{"columns": ["title"], "type": "fulltext"}',
        ),
        ['posts: index on title'],
      );
    });
  });

  group('the missing indexes', () {
    final spec = _spec(r'''
    queries:
      getByType: {where: [type == $type]}
      getTop: {orderBy: [{views: desc}]}
      getBottom: {orderBy: [views]}
      getTopByType: {where: [type == $type], orderBy: [{views: desc}]}
''');

    test('are as few as do for every query', () {
      final snapshot = Snapshot.fromJson(_snapshot(''));
      final missing = missingIndexes(indexNeedsOf(spec, snapshot), snapshot);

      expect(missing.map((index) => '$index'), [
        'posts: index on type, views desc\n'
            '    for posts.getTopByType, posts.getByType',
        'posts: index on views desc\n'
            '    for posts.getTop, posts.getBottom',
      ]);
    });

    test('are the ones of the snapshot, where those do', () {
      expect(
        _missing(
          spec,
          model: '{"columns": ["type", "views", "likes"], "type": "key"}',
        ),
        ['posts: index on type, views, likes', 'posts: index on views desc'],
      );
    });

    test('include the ones a query cannot do without', () {
      expect(
        _missing(
          _spec(r'''
    queries:
      getBySlug: {by: slug}
      getWith: {where: [{or: [title search $text, slug search $text]}]}
      getSame: {where: [slug == $slug]}
'''),
        ),
        [
          'posts: unique index on slug',
          'posts: fulltext index on title',
          'posts: fulltext index on slug',
        ],
      );
    });
  });

  group('generation stops', () {
    void generated(String query, {String posts = ''}) =>
        generate(_query(query), Snapshot.fromJson(_snapshot(posts)));

    test('at a search without a fulltext index of that column alone', () {
      const query = r'{where: [title search $text]}';
      final fails = _fails(
        'Query `posts.getSome`: the server refuses a search in `title` of '
        '`posts` without a fulltext index on that column alone.',
        hint:
            'Run `awgen indexes` to create the index on the server, then '
            '`awgen sync`.',
      );

      expect(() => generated(query), fails);
      expect(
        () => generated(
          query,
          posts: '{"columns": ["title", "slug"], "type": "fulltext"}',
        ),
        fails,
      );
      generated(query, posts: '{"columns": ["title"], "type": "fulltext"}');
    });

    test('at a search in a related row, which the server never takes', () {
      expect(
        () => generated(r'{where: [user.bio search $text]}'),
        _fails(
          'Query `posts.getSome`: `search` does not work on `user.bio`: the '
          'server searches only in columns of the table itself, whatever '
          'indexes the related one has.',
        ),
      );
    });

    test('not at a query that is only slow', () {
      generated(r'{where: [views > $min]}');
    });
  });
}
