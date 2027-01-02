// Runs the commands against servers on this machine that answer as Appwrite
// does: one for each environment of the spec.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A server with the tables [tables] in the database `main`.
final class _Server {
  _Server._(this._http, this.tables);

  static Future<_Server> start(
    Map<String, List<Map<String, dynamic>>> tables,
  ) async {
    final server = _Server._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
      tables,
    );
    server._http.listen(server._answer);
    return server;
  }

  final HttpServer _http;

  /// The columns of each table.
  Map<String, List<Map<String, dynamic>>> tables;

  /// What the server answers everything with instead, when it is set: a
  /// page of a proxy, say.
  String? garbage;

  /// The keys the requests came with.
  final keys = <String>{};

  String get endpoint => 'http://127.0.0.1:${_http.port}/v1';

  Future<void> close() => _http.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    final key = request.headers.value('X-Appwrite-Key');
    if (key != null) keys.add(key);
    final table = RegExp(
      r'^/v1/tablesdb/main/tables/(\w+)(/columns)?$',
    ).firstMatch(request.uri.path);
    final (status, body) = switch (request.uri.path) {
      _ when garbage != null => (200, garbage),
      '/v1/health/version' => (200, jsonEncode({'version': '2.8.0'})),
      _ when table != null && !tables.containsKey(table[1]) => (
        404,
        jsonEncode({
          'message': 'Table with the requested ID could not be found.',
          'type': 'table_not_found',
        }),
      ),
      _ when table != null && table[2] != null => (
        200,
        jsonEncode({'columns': tables[table[1]]}),
      ),
      _ when table != null => (200, jsonEncode({'rowSecurity': true})),
      _ => (404, jsonEncode({'message': 'no', 'type': 'general_not_found'})),
    };
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(body);
    await request.response.close();
  }
}

Map<String, dynamic> _column(String key, {bool required = false}) => {
  'key': key,
  'type': 'varchar',
  'size': 64,
  'required': required,
  'status': 'available',
};

const _keys = {
  'APPWRITE_API_KEY_DEV': 'dev-key',
  'APPWRITE_API_KEY_PROD': 'prod-key',
};

void main() {
  late StringBuffer out;
  late StringBuffer err;
  late Directory directory;
  late _Server dev;
  late _Server prod;
  late String specPath;

  Future<int> awgen(
    List<String> arguments, {
    Map<String, String> variables = _keys,
  }) {
    out = StringBuffer();
    err = StringBuffer();
    return runAwgen(
      [...arguments, '--spec', specPath],
      out: out,
      err: err,
      environment: variables,
    );
  }

  File snapshot() => File(p.join(directory.path, 'schema.snapshot.json'));

  void writeSpec({String tables = 'tables: {notes: {}}'}) =>
      File(specPath).writeAsStringSync('''
appwrite: "2.8"
environments:
  dev: {endpoint: ${dev.endpoint}, project: demo-dev, database: main}
  prod: {endpoint: ${prod.endpoint}, project: demo, database: main}
pullFrom: dev
package: {name: notes_client, directory: notes_client}
$tables
''');

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('awgen_env_test');
    dev = await _Server.start({
      'notes': [_column('title'), _column('note')],
    });
    prod = await _Server.start({
      'notes': [_column('title'), _column('note')],
    });
    specPath = p.join(directory.path, 'appwrite_typed.yaml');
    writeSpec();
  });

  tearDown(() async {
    await dev.close();
    await prod.close();
    directory.deleteSync(recursive: true);
  });

  group('pull', () {
    test('reads the environment the spec pulls from, with the key of that '
        'environment, and takes no `--env`', () async {
      expect(await awgen(['pull']), 0);

      expect('$out', contains('from the environment `dev`'));
      expect(
        (jsonDecode(snapshot().readAsStringSync()) as Map)['tables'],
        [
          containsPair('columns', [
            containsPair('key', 'title'),
            containsPair('key', 'note'),
          ]),
        ],
      );
      expect(dev.keys, {'dev-key'});
      expect(prod.keys, isEmpty);
      expect(await awgen(['pull', '--env', 'prod']), 64);
      expect(await awgen(['sync', '--env', 'prod']), 64);
    });

    test('writes the same snapshot whichever server holds the schema: it '
        'names no server', () async {
      await awgen(['pull']);
      final fromDev = snapshot().readAsStringSync();
      File(specPath).writeAsStringSync(
        File(specPath).readAsStringSync().replaceFirst(
          'pullFrom: dev',
          'pullFrom: prod',
        ),
      );

      expect(await awgen(['pull']), 0);

      expect('$out', contains('The snapshot is up to date'));
      expect(snapshot().readAsStringSync(), fromDev);
    });

    test('does not write a snapshot without a table of the spec', () async {
      writeSpec(tables: 'tables: {notes: {}, tags: {}}');

      expect(await awgen(['pull']), 2);

      expect(
        '$err',
        contains(
          'Environment `dev`: the server does not have the table `tags`',
        ),
      );
      expect(snapshot().existsSync(), isFalse);
    });
  });

  group('check', () {
    test('compares every environment with the snapshot when none is '
        'named', () async {
      await awgen(['pull']);

      expect(await awgen(['check']), 0);

      expect(
        '$out',
        'Environment `dev`: the server schema matches the snapshot\n'
            'Environment `prod`: the server schema matches the snapshot\n',
      );
      expect('$err', isEmpty);
      expect(prod.keys, {'prod-key'});
    });

    test('tells the environment that fell behind, and marks what the '
        'generated client may not survive there', () async {
      // Arrange: the client is generated from dev, which got a column the
      // client uses; prod has neither it nor a column prod alone has.
      dev.tables['notes'] = [_column('title'), _column('note'), _column('due')];
      await awgen(['pull']);
      prod.tables['notes'] = [
        _column('title'),
        _column('note'),
        _column('legacy'),
      ];

      // Act
      final code = await awgen(['check']);

      // Assert
      expect(code, 1);
      expect(
        '$out',
        'Environment `dev`: the server schema matches the snapshot\n',
      );
      expect(
        '$err',
        'Environment `prod`: the server schema differs from the snapshot:\n'
            '    notes.legacy: on the server, not in the snapshot\n'
            '  ! notes.due: in the snapshot, not on the server\n'
            '      notes_client: model `NoteDocument`, `createNote`, '
            '`updateNote`\n'
            '`!` marks what a client generated from the snapshot may not '
            'survive: a read that fails to decode, or a request the '
            'server refuses.\n'
            'The snapshot is the schema of `dev`. Where it is `dev` that '
            'differs, `awgen sync` regenerates the packages; another '
            'environment has to catch up with it. `awgen indexes --env <name>` '
            'creates the indexes the queries need, `awgen deploy --env <name>` '
            'is for the function.\n',
      );
    });

    test('a table an environment does not have yet is a difference that '
        'breaks the client, not a server out of reach', () async {
      // Arrange
      dev.tables['tags'] = [_column('name')];
      writeSpec(tables: 'tables: {notes: {}, tags: {}}');
      await awgen(['pull']);
      prod.tables['notes'] = [_column('title')];

      // Act
      final code = await awgen(['check']);

      // Assert
      expect(code, 1);
      expect(
        '$err',
        startsWith(
          'Environment `prod`: the server schema differs from the snapshot:\n'
          '  ! tags: the table is not on the server\n'
          '      notes_client: client `TagsClient`\n'
          // What else differs there is still told.
          '  ! notes.note: in the snapshot, not on the server\n',
        ),
      );
    });

    test('with `--breaking` fails only for what is marked', () async {
      // Arrange: prod keeps a column nobody uses any more.
      await awgen(['pull']);
      prod.tables['notes'] = [
        _column('title'),
        _column('note'),
        _column('legacy'),
      ];

      // Act and assert
      expect(await awgen(['check']), 1);
      expect(await awgen(['check', '--breaking']), 0);
      // It is printed all the same.
      expect(
        '$err',
        contains('    notes.legacy: on the server, not in the snapshot'),
      );
      expect('$err', isNot(contains('`!` marks')));

      prod.tables['notes'] = [_column('title')];
      expect(await awgen(['check', '--breaking']), 1);
    });

    group('with what the packages do with the schema', () {
      const spec = '''
tables:
  notes:
    columns: [title, note]
    operations: [get, create]
    queries:
      getByStage:
        doc: Reads the notes of a stage.
        where: [stage == open]
        orderBy: [rank]
''';

      Map<String, dynamic> stage(List<String> values) => {
        ..._column('stage'),
        'type': 'string',
        'format': 'enum',
        'elements': values,
      };

      List<Map<String, dynamic>> columns({
        List<String> values = const ['open', 'done'],
      }) => [
        _column('title'),
        _column('note'),
        _column('rank'),
        _column('legacy'),
        stage(values),
      ];

      setUp(() async {
        writeSpec(tables: spec);
        dev.tables['notes'] = columns();
        prod.tables['notes'] = columns();
        expect(await awgen(['pull']), 0, reason: '$err');
      });

      test('a column no package works with is not marked', () async {
        prod.tables['notes']!.removeWhere((c) => c['key'] == 'legacy');

        expect(await awgen(['check', '--breaking']), 0);

        expect(
          '$err',
          contains(
            '    notes.legacy: in the snapshot, not on the server\n'
            '      no client is affected\n',
          ),
        );
      });

      test('a query is named with the keys that name the column', () async {
        prod.tables['notes']!.removeWhere((c) => c['key'] == 'rank');

        expect(await awgen(['check', '--breaking']), 1);

        expect(
          '$err',
          contains(
            '  ! notes.rank: in the snapshot, not on the server\n'
            '      notes_client: query `notes.getByStage` (orderBy)\n',
          ),
        );
      });

      test('a value of an enum that is gone stops the packages from being '
          'generated, where the schema is pulled from', () async {
        prod.tables['notes'] = columns(values: ['done']);
        // The client only filters by it, which the server still takes.
        expect(await awgen(['check', '--breaking']), 0, reason: '$err');
        expect('$err', contains('The server takes no `open` any more'));
        expect('$err', isNot(contains('will not be generated')));

        dev.tables['notes'] = columns(values: ['done']);
        expect(await awgen(['check', '--breaking']), 1);
        expect(
          '$err',
          allOf(
            contains('With this schema these will not be generated:'),
            contains('appwrite_typed.yaml:14:17: notes_client: Query'),
          ),
        );
      });

      test('a package that does not fit the snapshot makes nothing '
          'harmless', () async {
        writeSpec(tables: spec.replaceFirst('[rank]', '[rang]'));
        prod.tables['notes']!.removeWhere((c) => c['key'] == 'legacy');

        expect(await awgen(['check', '--breaking']), 1);

        expect(
          '$err',
          allOf(
            contains('Warning: `notes_client` does not fit the snapshot'),
            contains('  ! notes.legacy: in the snapshot'),
          ),
        );
      });

      test('`--format json` prints one document and nothing else', () async {
        prod.tables['notes']!.removeWhere((c) => c['key'] == 'rank');

        expect(await awgen(['check', '--format', 'json']), 1);

        expect('$err', isEmpty);
        final found = jsonDecode('$out') as Map<String, dynamic>;
        expect(found, containsPair('breaks', true));
        final [inDev as Map, inProd as Map] = found['servers'] as List;
        expect(inDev, containsPair('environment', 'dev'));
        expect(inDev, containsPair('differs', false));
        expect(inProd['changes'], [
          {
            'place': 'notes.rank',
            'message': 'notes.rank: in the snapshot, not on the server',
            'breaks': true,
            'note': null,
            'affects': [
              {
                'package': 'notes_client',
                'kind': 'query',
                'name': 'notes.getByStage',
                'in': ['orderBy'],
                'file': p.split(p.normalize(specPath)).join('/').substring(1),
                'line': 15,
                'column': 19,
              },
            ],
          },
        ]);

        await prod.close();
        expect(await awgen(['check', '--format', 'json', '-e', 'prod']), 2);
        expect(
          ((jsonDecode('$out') as Map)['servers'] as List).single,
          containsPair('error', startsWith('Cannot reach')),
        );
      });

      test('`--format github` puts a difference on the line of the spec it '
          'reaches', () async {
        prod.tables['notes']!.removeWhere(
          (c) => const ['rank', 'legacy'].contains(c['key']),
        );

        expect(
          await awgen(
            ['check', '--format', 'github'],
            variables: {..._keys, 'GITHUB_WORKSPACE': directory.path},
          ),
          1,
        );

        expect('$err', contains('  ! notes.rank:'));
        final [_, error, warning] = '$out'.trim().split('\n');
        expect(
          error,
          '::error file=appwrite_typed.yaml,line=15,col=19,title=awgen '
          'check%3A prod::notes.rank: in the snapshot, not on the '
          'server%0Anotes_client: query `notes.getByStage` (orderBy)',
        );
        expect(
          warning,
          '::warning file=appwrite_typed.yaml,line=1,title=awgen '
          'check%3A prod::notes.legacy: in the snapshot, not on '
          'the server%0Ano client is affected',
        );
      });
    });

    test('of one environment leaves the others alone', () async {
      await awgen(['pull']);
      prod.tables['notes'] = [_column('title')];

      expect(await awgen(['check', '--env', 'dev']), 0);

      expect('$out$err', isNot(contains('prod')));
      expect(prod.keys, isEmpty);
      expect(await awgen(['check', '--env', 'prod']), 1);
    });

    test('an environment that cannot be asked does not hide what the others '
        'say, and fails the command', () async {
      // Arrange
      await awgen(['pull']);
      await prod.close();
      dev.tables['notes'] = [_column('title')];

      // Act
      final code = await awgen(['check']);

      // Assert
      expect(code, 2);
      expect(
        '$err',
        allOf(
          contains('Environment `dev`: the server schema differs'),
          contains('  ! notes.note: in the snapshot, not on the server'),
          contains('Environment `prod`: could not be checked: Cannot reach'),
        ),
      );
    });

    test('an endpoint that is not the API of Appwrite is a server that '
        'could not be checked, not a bug', () async {
      await awgen(['pull']);
      prod.garbage = '<html>Sign in to the proxy</html>';

      expect(await awgen(['check']), 2);

      expect('$out', contains('Environment `dev`: the server schema matches'));
      expect(
        '$err',
        contains(
          'Environment `prod`: could not be checked: ${prod.endpoint} '
          'answered /health/version with something that is not what '
          'Appwrite sends',
        ),
      );
    });

    test('an environment without its key is told the variable to set, and '
        'the key of another server is not sent to it', () async {
      await awgen(['pull']);

      final code = await awgen(
        ['check'],
        variables: const {
          'APPWRITE_API_KEY_DEV': 'dev-key',
          'APPWRITE_API_KEY': 'some-key',
        },
      );

      expect(code, 2);
      expect('$out', contains('Environment `dev`: the server schema matches'));
      expect(
        '$err',
        contains(
          'Environment `prod`: could not be checked: Set the '
          'APPWRITE_API_KEY_PROD environment variable',
        ),
      );
      expect(prod.keys, isEmpty);
    });

    test('what is wrong with the snapshot is said once, not for every '
        'environment', () async {
      snapshot().writeAsStringSync('<<<<<<< HEAD');

      expect(await awgen(['check']), 2);

      expect('The schema snapshot is not one'.allMatches('$err'), hasLength(1));
      expect('$err', isNot(contains('could not be checked')));
    });

    test('a warning names the environment it is about', () async {
      // Arrange: a column became required on prod, where rows lack it. The
      // fake server answers a question about rows with 404, which is "could
      // not tell".
      await awgen(['pull']);
      prod.tables['notes'] = [
        _column('title'),
        _column('note', required: true),
      ];

      // Act
      await awgen(['check']);

      // Assert
      expect(
        '$err',
        contains(
          'Warning: Environment `prod`: Could not check whether every row '
          'has a value in the required column `notes.note`.',
        ),
      );
    });

    test('a name the spec does not have is a failure with a hint', () async {
      expect(await awgen(['check', '--env', 'prd']), 2);

      expect('$err', contains('The spec has no environment `prd`'));
      expect('$err', contains('Did you mean `prod`?'));
    });

    test('says so when the spec has nothing on a server to compare', () async {
      writeSpec(tables: 'auth: {methods: [anonymous]}');

      expect(await awgen(['check'], variables: const {}), 0);

      expect('$out', startsWith('Nothing to check:'));
      expect('$out', isNot(contains('matches')));
    });
  });

  test('deploy checks the name of the environment before it finds nothing '
      'to do', () async {
    expect(await awgen(['deploy', '--env', 'prd']), 2);
    expect('$err', contains('Did you mean `prod`?'));

    expect(await awgen(['deploy']), 2);
    expect('$err', contains('say which one with `--env <name>`'));

    expect(await awgen(['deploy', '--env', 'prod']), 0);
    expect('$out', startsWith('Nothing to deploy'));
  });

  test('a spec with one server takes its database from the variable and '
      'no `--env`', () async {
    // Arrange
    File(specPath).writeAsStringSync('''
appwrite: "2.8"
endpoint: ${dev.endpoint}
project: demo-dev
package: {name: notes_client, directory: notes_client}
tables: {notes: {}}
''');
    const variables = {
      'APPWRITE_API_KEY': 'k',
      'APPWRITE_DATABASE': 'main',
    };

    // Act and assert
    expect(await awgen(['pull'], variables: variables), 0);
    expect(await awgen(['check'], variables: variables), 0);
    expect('$out', 'The server schema matches the snapshot\n');
    expect(await awgen(['check', '--env', 'dev'], variables: variables), 2);
    expect('$err', contains('The spec has no `environments`'));
    expect(
      await awgen(['pull'], variables: const {'APPWRITE_API_KEY': 'k'}),
      2,
    );
    expect('$err', contains('database (or APPWRITE_DATABASE)'));
  });
}
