import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.7", "databaseId": "main", "tables": [{"$id": "books",
  "columns": [
    {"key": "title", "type": "varchar", "size": 64, "required": true},
    {"key": "pages", "type": "integer", "required": true}
  ]}]}
''';

String _client(String table) => generate(
  Spec.fromYaml(
    'appwrite: "2.7"\npackage: {name: blog_client}\ntables:\n  books:\n$table',
  ),
  Snapshot.fromJson(_snapshot),
)['lib/src/books_client.dart']!;

/// The source of the public method [name] of [client], up to the next one.
String _method(String client, String name) {
  final start = client.indexOf(RegExp('> $name\\({|>\\s+$name\\({'));
  expect(start, isNonNegative, reason: 'no method $name');
  final next = client.indexOf('\n  /// ', start);
  return client
      .substring(start, next < 0 ? client.length : next)
      .replaceAll(RegExp(r'\s+'), '');
}

const _query = '''
    queries:
      getLong:
        where:
          - pages > 500
''';

void main() {
  group('a named query that returns the row model', () {
    test('reads through the private list method, so it is one call for an '
        'observer and has one time limit', () {
      final client = _client('    operations: [get, list]\n$_query');
      final query = _method(client, 'getLong');

      expect(query, contains('=>_getBooks(where:['));
      expect('.observed('.allMatches(query), hasLength(1));
      expect('.timedOut('.allMatches(query), hasLength(1));
      expect(query, contains("method:'getLong'"));
    });

    test('leaves the list method a call of its own', () {
      final client = _client('    operations: [get, list]\n$_query');
      final list = _method(client, 'getBooks');

      expect(list, contains('=>_getBooks(where:where,orderBy:orderBy,'));
      expect('.observed('.allMatches(list), hasLength(1));
      expect(list, contains("method:'getBooks'"));
    });

    test('does not let the private method be observed or limited', () {
      final client = _client('    operations: [get, list]\n$_query');
      final worker = _method(client, '_getBooks');

      expect(worker, contains('_tablesDB.listRows('));
      expect(worker, isNot(contains('.observed(')));
      expect(worker, isNot(contains('.timedOut(')));
    });

    test('works without the list method being offered', () {
      final client = _client('    operations: [get]\n$_query');

      expect(client, contains(' _getBooks({'));
      expect(client, isNot(contains(' getBooks({')));
      expect(_method(client, 'getLong'), contains('=>_getBooks('));
    });
  });

  test('a list method no query shares reads through the same private '
      'method', () {
    final client = _client('    operations: [get, list]\n');

    expect(_method(client, 'getBooks'), contains('=>_getBooks('));
    expect(_method(client, '_getBooks'), contains('_tablesDB.listRows('));
  });
}
