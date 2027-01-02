import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

typedef _Json = Map<String, Object?>;

void main() {
  late Directory directory;
  late StringBuffer out;
  late StringBuffer err;

  File file(String path) => File(p.join(directory.path, path));
  File schemaFile() => file('appwrite_typed.schema.json');

  Future<int> awgen(String command, [List<String> options = const []]) {
    out = StringBuffer();
    err = StringBuffer();
    return runAwgen(
      [command, '--spec', file('appwrite_typed.yaml').path, ...options],
      out: out,
      err: err,
    );
  }

  void write(String spec) =>
      file('appwrite_typed.yaml').writeAsStringSync(spec);

  /// The schema of the project, once [spec] is its spec.
  Future<_Json> schemaOf(String spec) async {
    write(spec);
    expect(await awgen('schema'), 0, reason: '$err');
    return jsonDecode(schemaFile().readAsStringSync()) as _Json;
  }

  late _Json Function(_Json root, String path) at;

  /// [node], or what it refers to.
  Object? settled(_Json root, Object? node) => switch (node) {
    {r'$ref': final String ref} => at(root, ref.substring(2)),
    {'allOf': [final Object only]} => settled(root, only),
    _ => node,
  };

  /// What is at [path] of [root], with every reference followed.
  at = (root, path) {
    Object? node = root;
    for (final key in path.split('/')) {
      node = settled(
        root,
        node is List<Object?> ? node[int.parse(key)] : (node! as _Json)[key],
      );
    }
    return node! as _Json;
  };

  const head = '''
appwrite: "2.8"
project: demo
package: {name: app_client}
''';
  const posts =
      '''
$head
tables:
  posts:
    relations: {user: id}
  users: {client: false}
  comments: {client: false}
''';

  setUp(() {
    directory = Directory.systemTemp.createTempSync('awgen_schema_test');
    File('../../examples/blog/schema.snapshot.json').copySync(
      file('schema.snapshot.json').path,
    );
  });

  tearDown(() => directory.deleteSync(recursive: true));

  group('the schema of a project', () {
    test('offers the columns of each table, with what they are', () async {
      final schema = await schemaOf(posts);
      final columns = at(
        schema,
        'properties/tables/properties/posts/properties/columns/items',
      );
      final keys = columns['enum']! as List<Object?>;
      expect(keys, containsAll(['title', 'views', 'user', 'comments']));
      String said(String key) =>
          (columns['enumDescriptions']! as List<Object?>)[keys.indexOf(key)]!
              as String;
      expect(said('title'), 'varchar(255)');
      expect(said('body'), 'mediumtext?');
      expect(said('type'), 'enum: text, image, video');
      expect(said('user'), 'a row of `users`');
      expect(said('comments'), 'many rows of `comments`');
    });

    test('goes over a relationship to the related table', () async {
      final schema = await schemaOf(posts);
      final relations = at(
        schema,
        'properties/tables/properties/posts/properties/relations',
      );
      expect((relations['properties']! as _Json).keys, ['user', 'comments']);
      expect(relations['additionalProperties'], isFalse);
      final ofUser = at(
        schema,
        'properties/tables/properties/posts/properties/relations/properties/'
        'user/oneOf/1/items',
      );
      final choices = [
        for (final part in ofUser['anyOf']! as List<Object?>)
          ...(settled(schema, part)! as _Json)['enum']! as List<Object?>,
      ];
      expect(choices, containsAll(<String>['email', r'$createdAt']));
      expect(choices, isNot(contains('title')));
    });

    test('a table it does not know is no mistake', () async {
      final schema = await schemaOf(posts);
      expect(
        at(schema, 'properties/tables')['additionalProperties'],
        {r'$ref': r'#/$defs/table'},
      );
    });

    test('offers structs, environments and what only the schema has', () async {
      final schema = await schemaOf('''
appwrite: "2.8"
pullFrom: dev
environments:
  dev: {endpoint: https://dev.example.com/v1, project: a, database: d}
  prod: {endpoint: https://example.com/v1, project: b, database: d}
schema:
  tables: {drafts: {columns: {title: text}}}
  buckets: {photos: {}}
structs:
  Line: {text: string}
package: {name: app_client}
tables:
  posts: {json: {body: Line}}
''');
      Object? offered(String path) =>
          ((at(schema, path)['anyOf']! as List<Object?>).first!
              as _Json)['enum'];
      expect(offered('properties/pullFrom'), ['dev', 'prod']);
      expect(
        offered(r'$defs/table/properties/json/additionalProperties/oneOf/0'),
        ['Line'],
      );
      expect(
        offered(r'$defs/functionValue/oneOf/0'),
        ['Line'],
      );
      expect(
        (at(schema, 'properties/tables')['properties']! as _Json).keys,
        containsAll(['posts', 'drafts']),
      );
      expect(
        (at(schema, 'properties/buckets')['properties']! as _Json).keys,
        contains('photos'),
      );
      expect(
        jsonEncode(at(schema, r'$defs/settings')),
        contains('"properties":{"dev":'),
      );
    });

    test('without a snapshot is the one of any spec', () async {
      file('schema.snapshot.json').deleteSync();
      final schema = await schemaOf(
        '$head\nauth: {methods: [anonymous]}\n',
      );
      final base =
          jsonDecode(File('spec.schema.json').readAsStringSync()) as _Json;
      for (final part in const ['schema', 'settings']) {
        // A file of its own needs nothing of what a spec needs.
        at(schema, '\$defs/$part')
          ..remove('required')
          ..remove('oneOf');
      }
      expect({...schema}..remove(r'$comment'), base);
    });
  });

  test('`schema` tells how the editor gets to know of it', () async {
    write(posts);
    expect(await awgen('schema'), 0);
    expect('$out', contains(r'# $schema: ./appwrite_typed.schema.json'));
    write('${r'# $schema: ./appwrite_typed.schema.json'}\n$posts');
    expect(await awgen('schema'), 0);
    expect('$out', '${schemaFile().path} is up to date\n');
    expect(schemaFile().readAsLinesSync(), hasLength(1));
  });

  test('`schema --print` prints the one of any spec', () async {
    expect(await awgen('schema', ['--print']), 0);
    expect('$out', File('spec.schema.json').readAsStringSync());
  });

  test('`generate` writes it, and `--check` looks at it', () async {
    write(posts);
    expect(await awgen('generate', ['--no-build']), 0, reason: '$err');
    final written = schemaFile().readAsStringSync();
    expect(await awgen('generate', ['--check']), 0);

    schemaFile().writeAsStringSync('{}');
    expect(await awgen('generate', ['--check']), 1);
    expect('$out', 'changed  appwrite_typed.schema.json\n');
    expect(await awgen('generate', ['--no-build']), 0);
    expect('$out', startsWith('Updated ${schemaFile().path}\n'));
    expect(schemaFile().readAsStringSync(), written);
  });

  test(r'the key `$schema` of a spec is for the editor', () async {
    write('${r'$schema: ./appwrite_typed.schema.json'}\n$posts');
    expect(await awgen('schema'), 0, reason: '$err');
  });
}
