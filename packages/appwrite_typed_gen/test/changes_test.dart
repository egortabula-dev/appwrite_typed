import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

String _snapshot(String extra) =>
    '''
{
  "appwrite": "2.8",
  "databaseId": "main",
  "tables": [
    {
      "\$id": "authors",
      "columns": [
        {"key": "name", "type": "varchar", "size": 64, "required": true}
      ]
    },
    {
      "\$id": "posts",
      "columns": [
        {"key": "title", "type": "varchar", "size": 64, "required": true},
        {"key": "state", "type": "string", "format": "enum",
          "elements": ["draft", "live"], "required": true},
        {"key": "mood", "type": "string", "format": "enum",
          "elements": ["calm", "loud"], "required": false},
        {"key": "marks", "type": "string", "format": "enum",
          "elements": ["a", "b"], "required": false, "array": true},
        {"key": "author", "type": "relationship", "relatedTable": "authors",
          "relationType": "manyToOne"},
        {"key": "readers", "type": "relationship", "relatedTable": "authors",
          "relationType": "manyToMany"}$extra
      ]
    }
  ]
}
''';

/// The files of a package whose table `posts` is [table], without
/// whitespace.
Map<String, String> _generate(String table, {String extra = ''}) =>
    generate(
      Spec.fromYaml('''
appwrite: "2.8"
package: {name: blog_client}
tables:
  posts:
$table
  authors:
    client: false
'''),
      Snapshot.fromJson(_snapshot(extra)),
    ).map(
      (path, source) => MapEntry(path, source.replaceAll(RegExp(r'\s+'), '')),
    );

String _text(String key) =>
    ', {"key": "$key", "type": "varchar", "size": 9, "required": false}';

const _document = 'lib/src/models/post_document.dart';
const _payload = 'lib/src/models/post_update_payload.dart';

void main() {
  test('a row is compared column by column, related rows by id', () {
    final source = _generate('''
    operations: [get, update]
    relations: {author: [name]}
''')[_document]!;

    expect(source, contains('PostUpdatePayloadchangesTo(PostDocumentedited)'));
    expect(source, contains('title:ColumnChanges.of(title,edited.title),'));
    expect(source, contains('state:ColumnChanges.ofEnum(state,edited.state),'));
    expect(
      source,
      contains('mood:ColumnChanges.ofOptionalEnum(mood,edited.mood),'),
    );
    expect(
      source,
      contains('marks:ColumnChanges.ofEnumList(marks,edited.marks),'),
    );
    expect(
      source,
      contains(
        'author:ColumnChanges.of(author.map((row)=>row.id),'
        'edited.author.map((row)=>row.id),),',
      ),
    );
    // Not listed under `relations`, so not read.
    expect(source, isNot(contains('readers:ColumnChanges')));
  });

  test('a relationship read as ids is compared as it is', () {
    final source = _generate('''
    operations: [get, update]
    relations: {author: id, readers: id}
''')[_document]!;

    expect(source, contains('author:ColumnChanges.of(author,edited.author),'));
    expect(
      source,
      contains('readers:ColumnChanges.ofRelatedIds(readers,edited.readers),'),
    );
  });

  test('a relationship read with a limit is left out: the rows it did not '
      'give would be lost', () {
    final source = _generate('''
    operations: [get, update]
    queries:
      getRecent:
        model: PostRecent
        relations: {readers: {columns: [name], limit: 3}}
''')['lib/src/models/post_recent_document.dart']!;

    expect(source, contains('changesTo('));
    expect(source, isNot(contains('readers:ColumnChanges')));
  });

  test('a client that does not update rows has no such method', () {
    final files = _generate('    operations: [get, create]');

    expect(files, isNot(contains(_payload)));
    expect(files[_document], isNot(contains('changesTo')));
  });

  test('a column takes the name of the method, the parameter or `isEmpty`', () {
    const table = '    operations: [get, update]';

    expect(
      _generate(table, extra: _text('changesTo'))[_document],
      isNot(contains('ColumnChanges')),
    );
    expect(
      _generate(table, extra: _text('edited'))[_document],
      contains('edited:ColumnChanges.of(edited,editedRow.edited),'),
    );
    expect(_generate(table)[_payload], contains('getisEmpty'));
    expect(
      _generate(table, extra: _text('isEmpty'))[_payload],
      isNot(contains('getisEmpty')),
    );
  });
}
