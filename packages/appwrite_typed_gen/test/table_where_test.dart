import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.7",
 "tables": [
  {"$id": "users", "columns": [
    {"key": "name", "type": "varchar", "size": 255, "required": true}
  ]},
  {"$id": "posts", "columns": [
    {"key": "title", "type": "varchar", "size": 255, "required": true},
    {"key": "likes", "type": "integer", "required": true},
    {"key": "status", "type": "string", "format": "enum", "elements": ["draft", "published"], "required": true},
    {"key": "mood", "type": "varchar", "size": 32, "required": false},
    {"key": "deletedAt", "type": "datetime", "required": false},
    {"key": "tags", "type": "varchar", "size": 32, "required": false, "array": true},
    {"key": "length", "type": "integer", "required": false},
    {"key": "settings", "type": "text", "required": false},
    {"key": "user", "type": "relationship", "required": false, "relatedTable": "users", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ]}
 ]}''';

Map<String, String> _generate(String table) => generate(
  Spec.fromYaml('''
appwrite: "2.7"
package: {name: blog_client}
tables:
  users: {client: false}
  posts:
    json: {settings: {list: string}}
    convert: {length: {type: duration, unit: seconds}}
$table'''),
  Snapshot.fromJson(_snapshot),
);

/// The client of a table with [where], without line breaks and indents.
String _client(String where, [String rest = '']) => _generate(
  '    where:\n      - $where\n$rest',
)['lib/src/posts_client.dart']!.replaceAll(RegExp(r'\s+'), ' ');

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

void main() {
  group('the `where` of a table', () {
    test('is in every list, and is checked on a row read by its id', () {
      final client = _client('status == published');

      expect(client, contains('PostFields.status.equal(PostStatus.published)'));
      expect(client, contains('where: [..._where, ...where],'));
      expect(client, contains('(_) => const GetPostNotFound(),'));
    });

    test('is in the queries with a shape of their own', () {
      final client = _client('status == published', '''
    queries:
      getCards: {model: PostCard, columns: [title]}
      getTopCards: {model: PostCard, columns: [title], where: [likes > 9]}
''');

      expect(client, contains('where: _where,'));
      expect(
        client,
        contains('where: [..._where, PostFields.likes.greaterThan(9)],'),
      );
    });

    test('is in the aggregates', () {
      final client = _client('status == published', r'''
    aggregates:
      countAll: {model: PostCount, select: {count: count(*)}}
      countTop:
        model: PostCount2
        select: {count: count(*)}
        where: [likes > $likes]
''');

      expect(client, contains('...filterQueries(_where),'));
      expect(
        client,
        contains(
          '...filterQueries<PostDocument>([ ..._where, '
          'PostFields.likes.greaterThan(likes), ]),',
        ),
      );
    });

    test('asks for its columns in a read by id, but not in the model', () {
      final files = _generate(r'''
    where: [status == published, likes > 9, $id != 'p0']
    columns: [title, likes]
    operations: [get]
''');

      expect(
        files['lib/src/posts_client.dart'],
        contains("select: const [..._select, 'status'],"),
      );
      expect(
        files['lib/src/models/post_document.dart'],
        isNot(contains('status')),
      );
    });

    test('is checked on the rows of events', () {
      final client = _client('status == published', '    operations: [watch]');

      expect('matches: _matchesWhere,'.allMatches(client), hasLength(2));
      // Nothing is read by id, so nothing answers that a row is not found.
      expect(client, isNot(contains('NotFound')));
    });

    test('is not there when the spec has none', () {
      final client = _generate('')['lib/src/posts_client.dart']!;

      expect(client, isNot(contains('_where')));
      expect(client, isNot(contains('_matchesWhere')));
    });

    test('leaves out a row without a value when a value is refused: '
        'databases disagree on it', () {
      expect(
        _client("mood != 'sad'"),
        contains(
          "EventFilter.and([ PostFields.mood.notEqual('sad'), "
          'PostFields.mood.isNotNull(), ])',
        ),
      );
      expect(
        _client("title != 'x'"),
        contains("[ PostFields.title.notEqual('x'), ];"),
      );
    });

    test('takes groups', () {
      expect(
        _client('''
or:
          - likes >= 100
          - and:
              - deletedAt isNull
              - likes in [1]'''),
        contains(
          'EventFilter.or([ PostFields.likes.greaterThanEqual(100), '
          'EventFilter.and([ PostFields.deletedAt.isNull(), '
          'PostFields.likes.isIn([1]), ]), ])',
        ),
      );
    });
  });

  group('the `where` of a table refuses', () {
    for (final (what, where, message) in [
      (
        'a parameter',
        r'likes > $likes',
        r'`likes > $likes` takes a parameter',
      ),
      ('an optional parameter', r'likes > $?likes', 'takes a parameter'),
      (
        'a column of a related row',
        "user.name == 'Ann'",
        'filters by a column of a related row',
      ),
      ('a relationship', 'user isNull', '`user` is a relationship'),
      ('an array', 'tags isNull', '`tags` is an array'),
      (
        'a filter by a part of the text',
        "title startsWith 'A'",
        '`startsWith` does not work on `title`, which is text, in the `where` '
            'of a table. Use one of ==, !=, in, notIn, isNull, isNotNull.',
      ),
      ('the order of text', "title > 'A'", '`>` does not work on `title`'),
      (
        'a range',
        'likes between 1 9',
        'Use one of ==, !=, in, notIn, >, >=, <, <=, isNull, isNotNull.',
      ),
      (
        'a value of a converted column',
        'length > 5',
        'Use one of isNull, isNotNull.',
      ),
      ('a value of JSON', "settings == 'a'", '`settings` holds JSON'),
      ('an unknown column', 'stat == published', 'has no column `stat`'),
      ('an unknown operator', 'likes ~ 5', 'cannot read filter'),
    ]) {
      test(what, () => expect(() => _client(where), _fails(message)));
    }

    test('a client that only writes', () {
      expect(
        () => _client('likes > 1', '    operations: [create]'),
        _fails('the client only writes rows'),
      );
    });

    test('`client: false`', () {
      expect(
        () => _client('likes > 1', '    client: false'),
        _fails('generates no read methods'),
      );
    });

    test('every wrong filter in one run', () {
      expect(
        () => _client('a == 1\n      - b == 2'),
        throwsA(
          isA<GenerationException>().having(
            (e) => e.problems,
            'problems',
            hasLength(2),
          ),
        ),
      );
    });
  });

  group('a date written in the spec', () {
    for (final (text, date) in [
      ('2026-01-31', '2026, 1, 31'),
      ('2026-01-31T10:00', '2026, 1, 31, 10'),
      ('2026-01-31T10:05:07.250Z', '2026, 1, 31, 10, 5, 7, 250'),
      ('2026-01-31T01:00:00+03:00', '2026, 1, 30, 22'),
    ]) {
      test('`$text` is read in UTC', () {
        expect(
          _client("deletedAt > '$text'"),
          contains('deletedAt.greaterThan(DateTime.utc($date))'),
        );
      });
    }

    for (final text in ["'2026-02-30'", "'2026-01-31T25:00'", '2026-01-31']) {
      test('is refused as $text', () {
        expect(
          () => _client('deletedAt > $text'),
          _fails('is not a date in quotes'),
        );
      });
    }

    test('works in a named query too', () {
      expect(
        _generate('''
    queries:
      getRecent:
        where: ["deletedAt between '2026-01-01' '2026-02-01'"]
''')['lib/src/posts_client.dart']!.replaceAll(RegExp(r'\s+'), ' '),
        contains('DateTime.utc(2026, 1, 1), DateTime.utc(2026, 2, 1)'),
      );
    });
  });
}
