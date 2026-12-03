import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.7",
 "tables": [
  {"$id": "users", "columns": [
    {"key": "name", "type": "varchar", "size": 255, "required": true}
  ]},
  {"$id": "chats", "columns": [
    {"key": "userId", "type": "varchar", "size": 36, "required": true},
    {"key": "kind", "type": "string", "format": "enum", "elements": ["main", "support"], "required": false, "default": "main"},
    {"key": "email", "type": "string", "format": "email", "required": false},
    {"key": "title", "type": "varchar", "size": 64, "required": true},
    {"key": "tags", "type": "varchar", "size": 32, "required": false, "array": true},
    {"key": "settings", "type": "text", "required": false},
    {"key": "user", "type": "relationship", "required": false, "relatedTable": "users", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ], "indexes": [
    {"columns": ["email"], "type": "unique"},
    {"columns": ["userId"], "type": "unique"},
    {"columns": ["userId", "kind"], "type": "unique"}
  ]}
 ]}''';

Map<String, String> _generate(
  String query, {
  String table = '',
  String snapshot = _snapshot,
}) => generate(
  Spec.fromYaml('''
appwrite: "2.7"
package: {name: chats_client}
tables:
  users: {client: false}
  chats:
    json: {settings: {list: string}}
$table
    queries:
      getChatBy: $query
'''),
  Snapshot.fromJson(snapshot),
);

/// The client without line breaks and indents.
String _client(String query, {String table = ''}) => _generate(
  query,
  table: table,
)['lib/src/chats_client.dart']!.replaceAll(RegExp(r'\s+'), ' ');

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => '${e.message} ${e.hint ?? ''}',
    'message',
    contains(fragment),
  ),
);

void main() {
  group('`by` with a unique index', () {
    test('reads one row or none by its column', () {
      final client = _client('{by: userId}');

      expect(
        client,
        contains(
          'TaskEither<GetChatsException, Option<ChatDocument>> getChatBy({ '
          'required String userId, })',
        ),
      );
      expect(client, contains('where: [ChatFields.userId.equal(userId)],'));
      expect(client, contains('limit: 1, countTotal: false,'));
    });

    test('takes every column of the index, in any order', () {
      final client = _client('{by: [kind, userId]}');

      expect(
        client,
        contains(
          'getChatBy({ required ChatKind kind, required String userId, })',
        ),
      );
      expect(client, contains('ChatFields.kind.equal(kind),'));
      expect(client, contains('ChatFields.userId.equal(userId),'));
    });

    test('can have a shape of its own', () {
      final client = _client('{by: email, model: ChatCard, columns: [title]}');

      expect(client, contains('Option<ChatCardDocument>> getChatBy('));
      expect(client, contains('select: _chatCardSelect,'));
      expect(client, contains('limit: const Option.of(1),'));
    });

    test('keeps to the `where` of the table', () {
      const table = '    where: [kind == main]';

      expect(
        _client('{by: email, model: ChatCard, columns: [title]}', table: table),
        contains('where: [..._where, ChatFields.email.equal(email)],'),
      );
      expect(_client('{by: email, orCreate: false}', table: table), isNotEmpty);
    });

    test('fails with a malformed row, which a page does not', () {
      const path = 'lib/src/exceptions/get_chats_exception.dart';

      expect(
        _generate('{by: userId}')[path],
        contains('class GetChatsMalformedRow'),
      );
      expect(
        _generate('{where: [kind == main]}')[path],
        isNot(contains('MalformedRow')),
      );
    });

    test('needs the index to be on exactly these columns', () {
      expect(
        () => _generate('{by: title}'),
        _fails(
          'no unique index of `chats` is on exactly `title`, so more than one '
          'row may match. Unique indexes of the table: `email`, `userId`, '
          '`[userId, kind]`.',
        ),
      );
      expect(
        () => _generate('{by: [userId, title]}'),
        _fails('is on exactly `userId` and `title`'),
      );
      expect(
        () => _generate(
          '{by: userId}',
          snapshot: _snapshot.replaceAll('"indexes"', '"other"'),
        ),
        _fails('The snapshot has no unique index of the table.'),
      );
    });

    test('takes only columns that hold one value', () {
      for (final (by, message) in [
        ('tags', '`tags` is an array'),
        ('user', '`user` is a relationship'),
        ('settings', '`settings` holds JSON'),
        (r'$createdAt', r'`$createdAt` is a field of the server'),
        ('id', r'The id of the row is written `by: $id`'),
        (r'[$id, userId]', r'tells one row from the others: `by: $id`'),
        ('userid', 'table `chats` has no column `userid`'),
      ]) {
        expect(() => _generate('{by: $by}'), _fails(message), reason: by);
      }
    });

    test('is a column, or a list that names each once', () {
      expect(() => _generate('{by: []}'), _fails(r'`by` is `$id`, the key of'));
      expect(
        () => _generate('{by: {a: b}}'),
        _fails(r'`by` is `$id`, the key of'),
      );
      expect(
        () => _generate('{by: [userId, userId]}'),
        _fails('`by` names a column twice'),
      );
    });

    test('goes with nothing that makes a list', () {
      for (final rest in [
        'where: [kind == main]',
        'orderBy: [title]',
        'limit: 5',
        'allRows: true',
      ]) {
        expect(
          () => _generate('{by: [userId, kind], $rest}'),
          _fails('reads one row by `userId` and `kind`, so it cannot have'),
          reason: rest,
        );
      }
    });
  });

  group('`orCreate`', () {
    test('takes a payload and looks for the row by what it holds', () {
      final client = _client('{by: [userId, kind], orCreate: true}');

      expect(
        client,
        contains(
          'TaskEither<GetOrCreateChatException, ChatDocument> getChatBy({ '
          'required ChatCreatePayload payload, '
          'Option<ChatId> chatId = const Option.none(), '
          'Option<List<String>> permissions = const Option.none(), })',
        ),
      );
      expect(client, contains('ChatFields.userId.equal(payload.userId),'));
      expect(client, contains('ChatFields.kind.equal(payload.kind),'));
    });

    test('has a failure of its own, only when the spec asks for it', () {
      const path = 'lib/src/exceptions/get_or_create_chat_exception.dart';

      expect(
        _generate('{by: userId, orCreate: true}'),
        contains(path),
      );
      expect(_generate('{by: userId}'), isNot(contains(path)));
    });

    test('by the id takes it, reads that row and creates it with the same '
        'id', () {
      const query = r'{by: $id, orCreate: true}';
      final client = _client(query, table: '    operations: [create]');

      expect(
        client,
        contains(
          'getChatBy({ required ChatId chatId, '
          'required ChatCreatePayload payload, '
          'Option<List<String>> permissions = const Option.none(), })',
        ),
      );
      final method = client.split('getChatBy({')[1].split('.observed(').first;
      expect(method, contains('rowOrNone( () => _tablesDB.getRow('));
      expect('rowId: chatId.value,'.allMatches(method), hasLength(2));
      expect(
        _generate(query, table: '    operations: [create]'),
        isNot(contains('lib/src/exceptions/get_chat_exception.dart')),
      );
      expect(
        () => _generate(query, table: '    operations: [get]'),
        _fails('`create` is not in `operations`'),
      );
    });

    test('by the id does not return a row the client hides', () {
      expect(
        _client(
          r'{by: $id, orCreate: true}',
          table: '    operations: [create]\n    where: [kind == main]',
        ),
        contains('found.filter((row) => _matchesWhere(row.toModelMap()))'),
      );
    });

    test('needs no list method', () {
      final files = _generate(
        '{by: userId, orCreate: true}',
        table: '    operations: [create]',
      );

      expect(
        files['lib/src/chats_client.dart'],
        isNot(contains('_getChats')),
      );
      expect(
        files,
        isNot(contains('lib/src/exceptions/get_chats_exception.dart')),
      );
    });

    test('looks only among the rows the client shows', () {
      expect(
        _client(
          '{by: userId, orCreate: true}',
          table: '    where: [kind == main]',
        ),
        contains('where: [..._where, ChatFields.userId.equal(payload.userId)]'),
      );
    });

    test('is refused where it cannot work', () {
      for (final (query, table, message) in [
        ('{by: email, orCreate: true}', '', '`email` is optional'),
        ('{orCreate: true}', '', '`orCreate` needs `by`'),
        ('{by: userId, orCreate: 1}', '', '`orCreate` is `true` or `false`'),
        (
          '{by: userId, orCreate: true, model: Card, columns: [title]}',
          '',
          'cannot have a `model`',
        ),
        (
          '{by: userId, orCreate: true}',
          '    operations: [get]',
          '`create` is not in `operations`',
        ),
        (
          '{by: [userId, kind], orCreate: true}',
          '    columns: [userId, title]',
          'the client has to write `kind`',
        ),
      ]) {
        expect(
          () => _generate(query, table: table),
          _fails(message),
          reason: '$query $table',
        );
      }
    });
  });
}
