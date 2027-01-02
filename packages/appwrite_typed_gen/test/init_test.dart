// Runs `init` against a server on this machine that answers as Appwrite
// does.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/delivery.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

const _key = 'the-right-key';

/// A server with one project, `demo`.
final class _Server {
  _Server._(this._http);

  static Future<_Server> start() async {
    final server = _Server._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    );
    server._http.listen(server._answer);
    return server;
  }

  final HttpServer _http;

  String version = '2.8.0';

  List<String> databases = ['main'];

  /// The tables of every database: the columns of each, by id.
  Map<String, List<Map<String, dynamic>>> tables = {};

  /// The names of the tables that are not the same as the id.
  Map<String, String> names = {};

  List<String> buckets = [];

  /// The scopes the key lacks.
  Set<String> missing = {};

  String get address => 'http://127.0.0.1:${_http.port}';

  Future<void> close() => _http.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    final (status, body) = _respond(request);
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await request.response.close();
  }

  (int, Map<String, dynamic>) _respond(HttpRequest request) {
    (int, Map<String, dynamic>) refused(int status, String type) => (
      status,
      {'message': 'Refused: $type', 'type': type},
    );
    final path = request.uri.path;
    final project = request.headers.value('X-Appwrite-Project');
    if (project != null && project != 'demo') {
      return refused(404, 'project_not_found');
    }
    if (path == '/v1/health/version') return (200, {'version': version});
    if (request.headers.value('X-Appwrite-Key') != _key) {
      return refused(401, 'user_unauthorized');
    }
    // As many as the server gives at a time.
    (int, Map<String, dynamic>) page(
      String key,
      String scope,
      List<Map<String, dynamic>> items,
    ) {
      if (missing.contains(scope)) {
        return refused(401, 'general_unauthorized_scope');
      }
      int value(String method) => [
        for (final query in request.uri.queryParametersAll['queries[]']!)
          if (jsonDecode(query) case {
            'method': final String name,
            'values': [final int value],
          } when name == method)
            value,
      ].single;
      return (
        200,
        {key: items.skip(value('offset')).take(value('limit')).toList()},
      );
    }

    final inDatabase = RegExp(
      r'^/v1/tablesdb/([\w-]+)/tables(?:/(\w+)(/columns)?)?$',
    ).firstMatch(path);
    if (inDatabase != null && !databases.contains(inDatabase[1])) {
      return refused(404, 'database_not_found');
    }
    return switch (path) {
      '/v1/tablesdb' => page('databases', 'databases.read', [
        for (final id in databases) {r'$id': id, 'name': 'Name of $id'},
      ]),
      '/v1/storage/buckets' => page('buckets', 'buckets.read', [
        for (final id in buckets) {r'$id': id, 'name': id},
      ]),
      _ when path.startsWith('/v1/storage/buckets/') => (
        200,
        {r'$id': p.url.basename(path)},
      ),
      _ when inDatabase == null => refused(404, 'general_not_found'),
      _ when inDatabase[2] == null => page('tables', 'tables.read', [
        for (final MapEntry(key: id, value: columns) in tables.entries)
          {r'$id': id, 'name': names[id] ?? id, 'columns': columns},
      ]),
      _ when inDatabase[3] == null && missing.contains('tables.read') =>
        refused(401, 'general_unauthorized_scope'),
      _ when inDatabase[3] == null => (
        200,
        {r'$id': inDatabase[2], 'rowSecurity': true, 'indexes': <Object>[]},
      ),
      _ => page('columns', 'columns.read', tables[inDatabase[2]]!),
    };
  }
}

Map<String, dynamic> _column(
  String key, {
  String type = 'varchar',
  bool required = false,
  String status = 'available',
}) => {
  'key': key,
  'type': type,
  if (type == 'varchar') 'size': 64,
  'required': required,
  'status': status,
};

Map<String, dynamic> _relation(String key, String table) => {
  'key': key,
  'type': 'relationship',
  'required': false,
  'status': 'available',
  'relatedTable': table,
  'relationType': 'manyToOne',
  'side': 'parent',
};

void main() {
  late StringBuffer out;
  late StringBuffer err;
  late Directory directory;
  late _Server server;
  late String specPath;
  late List<String> asked;

  /// Runs the command with nobody to ask, or with [answers] typed one after
  /// another.
  Future<int> awgen(
    List<String> arguments, {
    Map<String, String> variables = const {'APPWRITE_API_KEY': _key},
    List<String>? answers,
  }) {
    out = StringBuffer();
    err = StringBuffer();
    asked = [];
    final left = [...?answers];
    return runAwgen(
      [...arguments, '--spec', specPath],
      out: out,
      err: err,
      environment: variables,
      ask: answers == null
          ? null
          : (question, {isSecret = false}) async {
              asked.add(
                '${question.split(RegExp('[ ,]')).first}'
                '${isSecret ? ' (secret)' : ''}',
              );
              return left.isEmpty ? null : left.removeAt(0);
            },
    );
  }

  Future<int> init([List<String> options = const []]) => awgen([
    'init',
    '--endpoint',
    server.address,
    '--project',
    'demo',
    ...options,
  ]);

  String written() => File(specPath).readAsStringSync();

  ProjectSpec spec() => ProjectSpec.fromYaml(written());

  /// Generates every package of what was written.
  Future<void> expectGenerates() async {
    expect(await awgen(['generate', '--no-build']), 0, reason: '$err');
  }

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('awgen_init_test');
    specPath = p.join(directory.path, 'appwrite_typed.yaml');
    server = await _Server.start()
      ..tables = {
        'authors': [
          _column('name', required: true),
          _column('bio'),
          _column('city'),
        ],
        'posts': [_column('title'), _relation('author', 'authors')],
        'notes': [_column('text')],
      }
      ..buckets = ['images'];
  });

  tearDown(() async {
    await server.close();
    directory.deleteSync(recursive: true);
  });

  group('init', () {
    test('writes a spec of every table and bucket, and the snapshot, that '
        'packages can be generated from', () async {
      expect(await init(), 0, reason: '$err');

      expect(written(), contains('endpoint: ${server.address}/v1\n'));
      expect(written(), contains('project: demo\ndatabase: main\n'));
      expect(
        written(),
        startsWith('${r'# $schema: ./appwrite_typed.schema.json'}\n'),
      );
      expect(
        File(
          p.join(directory.path, 'appwrite_typed.schema.json'),
        ).readAsStringSync(),
        contains('"columns.authors":'),
      );
      expect(written(), isNot(contains(_key)));
      expect(spec().tableIds, ['authors', 'posts', 'notes']);
      expect(spec().bucketIds, ['images']);
      expect(spec().packages.single.packageName, 'appwrite_client');
      expect('$err', isEmpty);
      await expectGenerates();
      expect(await awgen(['check']), 0);
      expect('$out', isNot(contains('not in the spec')));
    });

    test('writes JSON when the spec is to be a JSON file', () async {
      specPath = p.join(directory.path, 'appwrite_typed.json');
      expect(await init(), 0, reason: '$err');
      final json = jsonDecode(written()) as Map<String, Object?>;
      expect(json.keys.take(3), [r'$schema', 'appwrite', 'awgen']);
      expect(json[r'$schema'], './appwrite_typed.schema.json');
      expect(json['appwrite'], '2.8');
      expect('$out', isNot(contains('For hints in the editor')));
      await expectGenerates();
      expect(await awgen(['check']), 0);
    });

    test('shows how to read related rows in a comment that works when it '
        'is uncommented', () async {
      await init();
      expect(written(), contains('#   author: [name, bio]'));

      File(specPath).writeAsStringSync(
        written()
            .replaceFirst('    # relations:', '    relations:')
            .replaceFirst('    #   author:', '      author:')
            .replaceFirst(
              '  #   operations: [get, list, watch]\n  authors: {}',
              '  authors:\n    operations: [get, list, watch]',
            ),
      );

      expect(spec().packages.single.tables.first.operations, {
        'get',
        'list',
        'watch',
      });
      await expectGenerates();
    });

    test('asks for what is not given, once more when the server does not '
        'take it, and never shows the key', () async {
      server.databases = ['main', 'other'];

      expect(
        await awgen(
          ['init'],
          variables: const {},
          answers: [
            'not an address',
            '',
            server.address,
            'nope',
            'demo',
            'wrong',
            _key,
            'third',
            '2',
          ],
        ),
        0,
        reason: '$err',
      );

      expect(asked, [
        'Endpoint', 'Endpoint', 'Endpoint', //
        'Project', 'Project',
        'API (secret)', 'API (secret)',
        'Database', 'Database',
      ]);
      expect('$out', contains('  2. other (Name of other)\n'));
      expect(spec().database, 'other');
      expect('$out$err${written()}', isNot(contains(_key)));
    });

    test('asks for nothing an option or a variable gives', () async {
      expect(
        await awgen(
          ['init', '--project', 'demo'],
          variables: {
            'APPWRITE_ENDPOINT': '${server.address}/v1/',
            'APPWRITE_PROJECT': 'not this one',
            'APPWRITE_API_KEY': _key,
          },
          answers: [],
        ),
        0,
        reason: '$err',
      );

      expect(asked, isEmpty);
      expect('$out', contains('Database: main, the only one'));
    });

    test('asks for the id of the database when the key may not list '
        'them', () async {
      server.missing = {'databases.read'};

      expect(
        await awgen(
          ['init', '--endpoint', server.address, '--project', 'demo'],
          answers: ['main'],
        ),
        0,
      );

      expect(asked, ['Database']);
    });

    test('never waits where there is nobody to ask', () async {
      expect(await awgen(['init'], variables: const {}), 2);
      expect(
        '$err',
        allOf(
          contains('--endpoint (or APPWRITE_ENDPOINT)'),
          contains('--project (or APPWRITE_PROJECT)'),
          contains('APPWRITE_API_KEY'),
        ),
      );

      server.databases = ['main', 'other'];
      expect(await init(), 2);
      expect('$err', contains('  1. main (Name of main)'));
      expect(await init(['--database', 'other']), 0);
    });

    test('writes nothing when the input ends, or over a file that is '
        'there', () async {
      expect(await awgen(['init'], answers: []), 2);
      expect(File(specPath).existsSync(), isFalse);

      File(specPath).writeAsStringSync('mine');
      expect(await init(), 2);
      expect('$err', contains('does not replace it'));
      expect(written(), 'mine');
    });

    test('refuses a server of another release line', () async {
      server.version = '2.9.0';

      expect(await init(), 2);
      expect('$err', contains('The server runs Appwrite 2.9.0'));
    });

    test('a key without buckets.read gives a spec without buckets, and one '
        'without tables.read is refused', () async {
      server.missing = {'buckets.read'};
      expect(await init(['--buckets', 'images']), 2);
      expect(await init(), 0);
      expect('$err', contains('no buckets.read scope'));
      expect(spec().bucketIds, isEmpty);

      File(specPath).deleteSync();
      File(p.join(directory.path, 'schema.snapshot.json')).deleteSync();
      server.missing = {'tables.read'};
      expect(await init(), 2);
      expect('$err', contains('general_unauthorized_scope'));
    });

    test('--tables keeps the models of what the chosen ones point '
        'at', () async {
      expect(await init(['--tables', 'posts', '--buckets', 'images']), 0);

      final tables = {
        for (final table in spec().packages.single.tables)
          table.id: table.hasClient,
      };
      expect(tables, {'authors': false, 'posts': true});
      await expectGenerates();
    });

    test('--tables names only what the server has', () async {
      expect(await init(['--tables', 'posts,autors']), 2);
      expect('$err', contains('`--tables`: the server has no `autors`'));
      expect('$err', contains('Did you mean `authors`?'));
    });

    test('--split per-table gives each table and bucket a package', () async {
      server.buckets = ['images', 'notes'];
      Directory(p.join(directory.path, 'packages')).createSync();

      expect(await init(['--split', 'per-table']), 0);

      expect(
        {
          for (final package in spec().packages)
            package.packageName: [
              for (final table in package.tables) table.id,
              for (final bucket in package.buckets) 'bucket ${bucket.id}',
            ],
        },
        {
          'authors_client': ['authors'],
          'posts_client': ['authors', 'posts'],
          'notes_client': ['notes'],
          'images_client': ['bucket images'],
          'notes_files_client': ['bucket notes'],
        },
      );
      expect(spec().packages.first.directory, 'packages/authors_client');
      await expectGenerates();
    });

    test('names what an id does not name', () async {
      server
        ..tables = {
          '6afde2afb8d21b79ad3e': [_column('a')],
          '6afde2af2103c1f536bc': [_column('a')],
          'category': [_column('a')],
          'news': [_column('a')],
          'orders': [_column('a')],
          'order': [_column('a')],
        }
        ..names = {
          '6afde2afb8d21b79ad3e': 'Blog posts',
          '6afde2af2103c1f536bc': 'Заказы v2',
        }
        ..buckets = ['orders'];

      expect(await init(), 0);

      expect('$err', isEmpty);
      expect(written(), contains('model: BlogPost\n    plural: BlogPosts\n'));
      expect(written(), contains('category:\n    plural: Categories\n'));
      expect(written(), contains('news:\n    model: NewsItem\n'));
      expect(written(), contains('order:\n    model: Order2\n'));
      expect(written(), contains('orders:\n    model: StoredOrder\n'));
      await expectGenerates();
    });

    test('leaves out the columns with no Dart type, and `create` where one '
        'of them is required', () async {
      server.tables = {
        'places': [
          _column('name'),
          _column('at', type: 'vector', required: true),
        ],
        'routes': [_column('name'), _column('way', type: 'line')],
      };

      expect(await init(), 0);

      expect('$err', isEmpty);
      final [places, routes] = spec().packages.single.tables;
      expect(places.operations, {'get', 'list', 'update', 'delete'});
      expect(routes.operations, contains('create'));
      expect(written(), contains('#   at (vector), required\n'));
      await expectGenerates();
    });

    test('reads a list longer than a page', () async {
      server.tables = {
        for (var i = 0; i < 101; i++) 'things_of$i': [_column('a')],
      };

      expect(await init(), 0);

      expect(spec().tableIds, hasLength(101));
    });

    test('says when there is nothing on the server', () async {
      server
        ..tables = {}
        ..buckets = [];

      expect(await init(), 2);
      expect('$err', contains('nothing to generate yet'));
      expect(File(specPath).existsSync(), isFalse);
    });

    test('warns that generating replaces a directory that is there', () async {
      Directory(p.join(directory.path, 'appwrite_client')).createSync();

      expect(await init(), 0);
      expect('$err', contains('appwrite_client is already there'));
    });

    test('writes which awgen the spec is for', () async {
      await init();

      expect(
        File(specPath).readAsStringSync(),
        contains('\nawgen: ^$generatorVersion\n'),
      );
    });

    test('brings awgen with `--tool`, and keeps what is there', () async {
      await init(['--tool']);

      final tool = toolFile(specPath);
      expect('$out', contains('Wrote ${tool.path}'));
      final pubspec = loadYaml(tool.readAsStringSync()) as Map;
      expect(pubspec['dependencies'], {
        'appwrite_typed_gen': {
          'git': {
            'url': repositoryUrl,
            'ref': 'v$generatorVersion',
            'path': 'packages/appwrite_typed_gen',
          },
        },
      });

      tool.writeAsStringSync('mine');
      File(specPath).deleteSync();
      File(
        p.join(directory.path, 'schema.snapshot.json'),
      ).deleteSync();
      expect(await init(['--tool']), 0);
      expect('$err', contains('${tool.path} is already there'));
      expect(tool.readAsStringSync(), 'mine');
    });

    test(
      'writes no `core`: pubspec.yaml says where packages come from',
      () async {
        await init();

        expect(File(specPath).readAsStringSync(), isNot(contains('core')));
      },
    );
  });

  group('check', () {
    test('lists what the spec does not name and does not fail for '
        'it', () async {
      await init(['--tables', 'notes']);
      server
        ..tables['tags'] = [_column('a')]
        ..buckets.add('avatars');

      expect(await awgen(['check']), 0);

      expect(
        '$out',
        'Tables of the server that are not in the spec: authors, posts, tags\n'
            'Buckets of the server that are not in the spec: avatars\n'
            'The server schema matches the snapshot\n',
      );
    });

    test('says nothing of a list the key may not read', () async {
      server.buckets = ['covers'];
      await init(['--tables', 'notes']);
      server
        ..buckets.add('avatars')
        ..missing = {'buckets.read'};

      expect(await awgen(['check']), 0);

      expect(
        '$out',
        'Tables of the server that are not in the spec: authors, posts\n'
            'The server schema matches the snapshot\n',
      );
    });
  });
}
