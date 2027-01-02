// Runs the commands on a file of the Appwrite CLI, with no server and no key.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A table the way `appwrite pull tables` writes it.
Map<String, dynamic> _table(
  String id, {
  String database = 'main',
  bool rowSecurity = true,
  List<Map<String, dynamic>> columns = const [_title],
  List<Map<String, dynamic>> indexes = const [],
}) => {
  r'$id': id,
  r'$permissions': <String>[],
  'databaseId': database,
  'name': id,
  'enabled': true,
  'rowSecurity': rowSecurity,
  'columns': columns,
  'indexes': indexes,
};

const _title = <String, dynamic>{
  'key': 'title',
  'type': 'varchar',
  'required': true,
  'array': false,
  'size': 64,
  'default': null,
  'encrypt': false,
};

const _bucket = <String, dynamic>{
  r'$id': 'images',
  r'$permissions': <String>[],
  'fileSecurity': true,
  'name': 'Images',
  'enabled': true,
  'maximumFileSize': 1000,
  'allowedFileExtensions': <String>[],
  'compression': 'none',
  'encryption': true,
  'antivirus': true,
};

void main() {
  late StringBuffer out;
  late StringBuffer err;
  late Directory directory;
  late String specPath;
  late String configPath;

  Future<int> awgen(
    List<String> arguments, {
    Map<String, String> variables = const {},
  }) {
    out = StringBuffer();
    err = StringBuffer();
    return runAwgen(
      [...arguments, '--from-config', configPath, '--spec', specPath],
      out: out,
      err: err,
      environment: variables,
    );
  }

  File snapshot() => File(p.join(directory.path, 'schema.snapshot.json'));

  Map<String, dynamic> pulled() =>
      jsonDecode(snapshot().readAsStringSync()) as Map<String, dynamic>;

  List<Map<String, dynamic>> columns() =>
      (((pulled()['tables'] as List).first as Map)['columns'] as List).cast();

  void writeSpec(
    String rest, {
    String database = 'database: main',
  }) => File(specPath).writeAsStringSync('''
appwrite: "2.8"
$database
package: {name: notes_client, directory: notes_client}
$rest
''');

  void write(Map<String, dynamic> config) =>
      File(configPath).writeAsStringSync(jsonEncode(config));

  void writeTables(List<Map<String, dynamic>> tables) => write({
    'projectId': 'demo',
    'tables': tables,
  });

  setUp(() {
    directory = Directory.systemTemp.createTempSync('awgen_config_test');
    specPath = p.join(directory.path, 'appwrite_typed.yaml');
    configPath = p.join(directory.path, 'appwrite.config.json');
    writeSpec('tables: {notes: {}}');
    writeTables([_table('notes')]);
  });

  tearDown(() => directory.deleteSync(recursive: true));

  group('pull --from-config', () {
    test('writes the snapshot without a key, and says what it takes the '
        'server to check', () async {
      expect(await awgen(['pull']), 0, reason: '$err');

      expect(pulled()['appwrite'], '2.8');
      expect(columns().single, {
        'key': 'title',
        'type': 'varchar',
        'size': 64,
        'required': true,
        'array': false,
        'default': null,
        'encrypt': false,
      });
      expect('$out', contains('from $configPath'));
      expect('$out', contains('Not checked, for that takes the server'));
      expect('$err', isEmpty);

      expect(await awgen(['pull']), 0);
      expect('$out', contains('The snapshot is up to date with $configPath'));
    });

    test('the packages are generated from it', () async {
      expect(await awgen(['sync', '--no-build']), 0, reason: '$err');

      expect(
        File(
          p.join(directory.path, 'notes_client', 'lib', 'notes_client.dart'),
        ).existsSync(),
        isTrue,
      );
    });

    test('writes a column in the words of the server: without the mark of a '
        'rename, and without limits an older CLI rounded', () async {
      writeTables([
        _table(
          'notes',
          columns: [
            {
              'key': 'count',
              'type': 'integer',
              'required': true,
              'min': -9223372036854776000.0,
              'max': 9223372036854776000.0,
              'previousKey': 'amount',
            },
            {
              'key': 'kind',
              'type': 'string',
              'format': 'enum',
              'elements': ['a', 'b'],
              'description': 'What it is.',
            },
          ],
        ),
      ]);

      expect(await awgen(['pull']), 0, reason: '$err');

      expect(columns().first, {
        'key': 'count',
        'type': 'integer',
        'required': true,
        'array': false,
        'default': null,
        'min': -0x8000000000000000,
        'max': 0x7fffffffffffffff,
      });
      expect(columns().last, containsPair('elements', ['a', 'b']));
      expect(columns().last, containsPair('description', 'What it is.'));
    });

    test('takes the indexes, but not one that failed to build', () async {
      writeTables([
        _table(
          'notes',
          indexes: [
            {
              'key': 'by_title',
              'type': 'unique',
              'columns': ['title'],
              'orders': ['DESC'],
            },
            {
              'key': 'broken',
              'type': 'fulltext',
              'status': 'failed',
              'columns': ['title'],
              'orders': <String>[],
            },
          ],
        ),
      ]);

      expect(await awgen(['pull']), 0, reason: '$err');

      expect(((pulled()['tables'] as List).single as Map)['indexes'], [
        {
          'columns': ['title'],
          'orders': ['desc'],
          'type': 'unique',
        },
      ]);
      expect('$err', contains('Index `notes.broken` is skipped'));
    });

    test('warns of a permission policy on a table without row '
        'security', () async {
      writeSpec('tables: {notes: {permissions: private}}');
      writeTables([_table('notes', rowSecurity: false)]);

      expect(await awgen(['pull']), 0, reason: '$err');

      expect('$err', contains('row security is disabled on the table'));
    });

    test('reads the files `includes` names, and the buckets', () async {
      writeSpec('tables: {notes: {}}\nbuckets: {images: {}}');
      write({
        'includes': {'tables': 'config/tables.json'},
        'buckets': [_bucket],
      });
      File(p.join(directory.path, 'config', 'tables.json'))
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode([_table('notes')]));

      expect(await awgen(['pull']), 0, reason: '$err');

      expect(columns(), hasLength(1));
      expect(
        (pulled()['buckets'] as List).single,
        containsPair('maximumFileSize', 1000),
      );
    });

    test('takes the table of the database of the spec', () async {
      writeTables([
        _table('notes', database: 'other', columns: const []),
        _table('notes'),
      ]);

      expect(await awgen(['pull']), 0, reason: '$err');
      expect(columns(), hasLength(1));

      writeSpec('tables: {notes: {}}', database: '');
      expect(await awgen(['pull']), 2);
      expect('$err', contains('several databases: other, main'));
      expect(
        await awgen(['pull'], variables: {'APPWRITE_DATABASE': 'main'}),
        0,
        reason: '$err',
      );

      writeSpec('tables: {notes: {}}', database: 'database: third');
      expect(await awgen(['pull']), 2);
      expect('$err', contains('does not have the database `third`'));
    });

    test('takes the only database when the spec names none', () async {
      writeSpec('tables: {notes: {}}', database: '');

      expect(await awgen(['pull']), 0, reason: '$err');
    });

    test('writes nothing without a table of the spec, and knows the '
        'collections of the old API', () async {
      write({
        'collections': [
          {r'$id': 'notes', 'databaseId': 'main', 'name': 'notes'},
        ],
      });

      expect(await awgen(['pull']), 2);

      expect('$err', contains('does not have the table `notes`'));
      expect('$err', contains('`appwrite pull tables`'));
      expect(snapshot().existsSync(), isFalse);
    });

    test('keeps the vector collections of the snapshot, which the CLI does '
        'not write', () async {
      const vectors =
          'vectors: {hints: {database: ai, metadata: Hint}}\n'
          'structs: {Hint: {text: string}}';
      writeSpec('tables: {notes: {}}\n$vectors');
      expect(await awgen(['pull']), 2);
      expect('$err', contains('does not keep vector collections'));

      const collection = {
        r'$id': 'hints',
        'databaseId': 'ai',
        'dimension': 3,
      };
      snapshot().writeAsStringSync(
        jsonEncode({
          'appwrite': '2.8',
          'tables': <Object>[],
          'vectors': [collection],
        }),
      );
      expect(await awgen(['pull']), 0, reason: '$err');
      expect(pulled()['vectors'], [collection]);

      expect(await awgen(['check']), 0, reason: '$err');
      expect('$out', contains('the vector collections ai/hints'));
    });

    test('says what is wrong with the file', () async {
      Future<void> fails(String content, String message) async {
        File(configPath).writeAsStringSync(content);
        expect(await awgen(['pull']), 2);
        expect('$err', contains(message));
      }

      await fails('{', 'is not JSON');
      await fails('[]', 'is not a JSON object');
      await fails('{"tables": {}}', '`tables` of the file is not a list');
      await fails('{"tables": [{}]}', r'an entry of `tables` has no `$id`');
      await fails(
        jsonEncode({
          'tables': [
            _table(
              'notes',
              columns: const [
                {'key': 'title', 'type': 'varchar', 'size': '64'},
              ],
            ),
          ],
        }),
        'the column `notes.title` is not one the CLI writes',
      );
      await fails('{"includes": {"tables": "no.json"}}', 'There is no no.json');
      File(configPath).deleteSync();
      expect(await awgen(['pull']), 2);
      expect('$err', contains('There is no $configPath'));
    });

    test('does not go with what needs the server', () async {
      for (final option in ['--schema', '--settings', '--data', '--yes']) {
        expect(await awgen(['pull', option]), 64, reason: option);
      }
      expect(await awgen(['sync', '--data']), 64);
      expect(await awgen(['check', '--data']), 64);
      expect(await awgen(['check', '--env', 'dev']), 64);
      expect(snapshot().existsSync(), isFalse);
    });
  });

  group('check --from-config', () {
    test('passes on the file the snapshot is of', () async {
      await awgen(['pull']);

      expect(await awgen(['check']), 0, reason: '$err');

      expect('$out', contains('The snapshot matches $configPath'));
      expect('$out', contains('Not checked, for that takes the server'));
    });

    test('does not take for a difference what the file cannot say: a '
        'snapshot of the server matches', () async {
      writeSpec('tables: {notes: {}}\nbuckets: {images: {}}');
      write({
        'tables': [_table('notes')],
        'buckets': [_bucket],
      });
      snapshot().writeAsStringSync(
        jsonEncode({
          'appwrite': '2.8',
          'tables': [
            {
              r'$id': 'notes',
              'columns': [
                {..._title, 'description': 'The title.', 'format': ''},
              ],
            },
          ],
          'buckets': [
            {
              for (final key in BucketSchema.keys) key: _bucket[key],
              'transformations': true,
            },
          ],
        }),
      );

      expect(await awgen(['check']), 0, reason: '$err');
    });

    test('tells what differs, and fails with `--breaking` only for what '
        'breaks a client', () async {
      await awgen(['pull']);
      writeTables([
        _table(
          'notes',
          columns: [
            {..._title, 'size': 128},
          ],
        ),
        _table('tags'),
      ]);

      expect(await awgen(['check']), 1);
      expect('$err', contains('    notes.title: size 64 → 128'));
      expect('$out', contains('not in the spec: tables tags'));
      expect(await awgen(['check', '--breaking']), 0);

      writeTables([_table('notes', columns: const [])]);

      expect(await awgen(['check', '--breaking']), 1);
      expect(
        '$err',
        contains('  ! notes.title: in the snapshot, not in the file'),
      );

      expect(await awgen(['check', '--format', 'json']), 1);
      expect('$err', isEmpty);
      final server = ((jsonDecode('$out') as Map)['servers'] as List).single;
      expect(
        ((server as Map)['changes'] as List).single,
        allOf(
          containsPair('place', 'notes.title'),
          containsPair(
            'affects',
            contains(containsPair('name', 'NoteDocument')),
          ),
        ),
      );
    });

    test('needs a snapshot', () async {
      expect(await awgen(['check']), 2);
      expect('$err', contains('No schema snapshot'));
    });
  });
}
