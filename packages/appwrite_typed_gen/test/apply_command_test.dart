// The messages are long sentences split over lines.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// ignore_for_file: no_adjacent_strings_in_list

// Runs the commands that work with the `schema` of a spec against a server
// on this machine that keeps tables the way Appwrite does.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/json_format.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

typedef _Json = Map<String, dynamic>;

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

  /// The tables by id, or null without a database.
  Map<String, _Json>? tables = {};

  Map<String, _Json> buckets = {};

  /// The VectorsDB databases by id, each with its `collections` by id.
  Map<String, _Json> vectors = {};

  /// The columns and indexes that end up as `failed`.
  Set<String> unmakeable = {};

  /// The columns some row has no value in.
  Set<String> emptyIn = {};

  /// The first parts of the paths the key may not ask for.
  Set<String> forbidden = {};

  /// What was asked to be written: the method, the end of the path and the
  /// body.
  final writes = <String>[];

  String get endpoint => 'http://127.0.0.1:${_http.port}/v1';

  Future<void> close() => _http.close(force: true);

  List<_Json> columnsOf(String table) =>
      (tables![table]!['columns'] as List).cast();

  List<_Json> indexesOf(String table) =>
      (tables![table]!['indexes'] as List).cast();

  _Json _column(String route, _Json body) {
    const formats = {'email', 'url', 'ip', 'enum'};
    return {
      'type': switch (route) {
        'float' => 'double',
        _ when formats.contains(route) => 'string',
        _ => route,
      },
      if (formats.contains(route)) 'format': route,
      'array': false,
      'default': null,
      ...body,
      if (route == 'relationship') ...{
        'required': false,
        'relatedTable': body['relatedTableId'],
        'relationType': body['type'],
        'type': 'relationship',
        'side': 'parent',
      },
      // Made by the next time someone asks.
      'status': 'processing',
      'error': '',
    };
  }

  _Json? _collection(String database, String id) =>
      (vectors[database]?['collections'] as Map?)?[id] as _Json?;

  (int, Object?) _vectors(String method, List<String> path, _Json body) {
    const noDatabase = (404, {'message': 'no', 'type': 'database_not_found'});
    switch ((method, path)) {
      case ('GET', []):
        return (200, {'databases': vectors.values.toList()});
      case ('POST', []):
        final id = body.remove('databaseId') as String;
        vectors[id] = {r'$id': id, 'enabled': true, ...body}
          ..['collections'] = <String, _Json>{};
        return (201, vectors[id]);
      case (_, [final id, ...]) when !vectors.containsKey(id):
        return noDatabase;
      case ('GET', [final id]):
        return (200, vectors[id]);
      case ('PUT', [final id]):
        return (200, vectors[id]!..addAll({'enabled': true, ...body}));
      case ('GET', [final id, 'collections']):
        final all = vectors[id]!['collections'] as Map;
        return (200, {'collections': all.values.toList()});
      case ('POST', [final id, 'collections']):
        final collection = body.remove('collectionId') as String;
        final made = {
          r'$id': collection,
          r'$permissions': body.remove('permissions') ?? <Object>[],
          'documentSecurity': false,
          'enabled': true,
          ...body,
          'attributes': [
            {'key': 'embeddings', 'size': body['dimension']},
          ],
          'indexes': <_Json>[
            {
              'key': '_key_metadata',
              'type': 'object',
              'attributes': ['metadata'],
              'status': 'available',
            },
          ],
        };
        (vectors[id]!['collections'] as Map)[collection] = made;
        return (201, made);
      case (_, [final database, 'collections', final id, ...])
          when _collection(database, id) == null:
        return (404, {'message': 'no', 'type': 'collection_not_found'});
      case ('GET', [final database, 'collections', final id]):
        return (200, _collection(database, id));
      case ('PUT', [final database, 'collections', final id]):
        if (body.remove('permissions') case final Object permissions) {
          _collection(database, id)![r'$permissions'] = permissions;
        }
        return (200, _collection(database, id)!..addAll(body));
      case ('DELETE', [final database, 'collections', final id]):
        (vectors[database]!['collections'] as Map).remove(id);
        return (204, null);
      case ('POST', [final database, 'collections', final id, 'indexes']):
        final index = {...body, 'status': 'processing', 'error': ''};
        (_collection(database, id)!['indexes'] as List).add(index);
        return (202, index);
      case (
        'DELETE',
        [final database, 'collections', final id, 'indexes', final key],
      ):
        (_collection(database, id)!['indexes'] as List).removeWhere(
          (index) => (index as Map)['key'] == key,
        );
        return (204, null);
    }
    return (404, {'message': 'no route', 'type': 'general_route_not_found'});
  }

  void _settle() {
    for (final database in vectors.values) {
      for (final collection in (database['collections'] as Map).values) {
        for (final index
            in ((collection as _Json)['indexes'] as List).cast<_Json>()) {
          if (index['status'] != 'processing') continue;
          index['status'] = unmakeable.contains(index['key'])
              ? 'failed'
              : 'available';
        }
      }
    }
    for (final table in tables?.values ?? const <_Json>[]) {
      for (final item in [
        ...(table['columns'] as List).cast<_Json>(),
        ...(table['indexes'] as List).cast<_Json>(),
      ]) {
        if (item['status'] != 'processing') continue;
        final isFailed = unmakeable.contains(item['key']);
        item['status'] = isFailed ? 'failed' : 'available';
        if (isFailed) item['error'] = 'No room';
      }
    }
  }

  (int, Object?) _reply(String method, List<String> path, _Json body) {
    const noTable = (404, {'message': 'no', 'type': 'table_not_found'});
    switch ((method, path)) {
      case (_, [final first, ...]) when forbidden.contains(first):
        return (
          401,
          {'message': 'no scope', 'type': 'general_unauthorized_scope'},
        );
      case ('GET', ['functions', 'runtimes']):
        return (
          200,
          {
            'runtimes': [
              {r'$id': 'dart-3.11'},
            ],
          },
        );
      case ('GET', ['functions', _]):
        return (404, {'message': 'no', 'type': 'function_not_found'});
      case ('GET', ['functions']):
        return (200, {'functions': <Object>[]});
      case (_, ['vectorsdb', ...final rest]):
        return _vectors(method, rest, body);
      case (_, ['health', 'version']):
        return (200, {'version': '2.8.2'});
      case ('GET', ['storage', 'buckets']):
        return (200, {'buckets': buckets.values.toList()});
      case ('GET', ['storage', 'buckets', final id]):
        return buckets.containsKey(id)
            ? (200, buckets[id])
            : (404, {'message': 'no', 'type': 'storage_bucket_not_found'});
      case ('POST', ['storage', 'buckets']):
        final id = body.remove('bucketId') as String;
        return (
          201,
          buckets[id] = {
            r'$id': id,
            r'$permissions': body.remove('permissions') ?? <Object>[],
            ...body,
          },
        );
      case ('PUT', ['storage', 'buckets', final id]):
        // Everything that is left out is reset.
        return (
          200,
          buckets[id] = {
            r'$id': id,
            r'$permissions': body.remove('permissions') ?? <Object>[],
            ...body,
          },
        );
      case ('POST', ['tablesdb']):
        tables = {};
        return (201, body);
      case ('GET', ['tablesdb', _]) when tables != null:
        return (200, {'name': 'Main'});
      case (_, ['tablesdb', _, ...]) when tables == null:
        return (404, {'message': 'no', 'type': 'database_not_found'});
      case ('GET', ['tablesdb', _, 'tables']):
        return (200, {'tables': tables!.values.toList()});
      case ('POST', ['tablesdb', _, 'tables']):
        final id = body['tableId'] as String;
        return (
          201,
          tables![id] = {
            r'$id': id,
            'name': body['name'],
            r'$permissions': body['permissions'] ?? <Object>[],
            'rowSecurity': body['rowSecurity'] ?? false,
            'enabled': true,
            'columns': <_Json>[],
            'indexes': <_Json>[],
          },
        );
      case (_, ['tablesdb', _, 'tables', final id, ...])
          when !tables!.containsKey(id):
        return noTable;
      case ('GET', ['tablesdb', _, 'tables', final id]):
        return (200, tables![id]);
      case ('PUT', ['tablesdb', _, 'tables', final id]):
        if (body.remove('permissions') case final Object permissions) {
          tables![id]![r'$permissions'] = permissions;
        }
        return (200, tables![id]!..addAll(body));
      case ('GET', ['tablesdb', _, 'tables', final id, 'columns']):
        return (200, {'columns': columnsOf(id)});
      case ('GET', ['tablesdb', _, 'tables', _, 'rows']):
        return (200, {'rows': <Object>[]});
      case (
        'POST',
        ['tablesdb', _, 'tables', final id, 'columns', final route],
      ):
        final column = _column(route, body);
        columnsOf(id).add(column);
        if (body case {
          'twoWay': true,
          'twoWayKey': final String other,
          'relatedTableId': final String related,
        }) {
          columnsOf(related).add({
            ...column,
            'key': other,
            'relatedTable': id,
            'twoWayKey': body['key'],
            'side': 'child',
          });
        }
        return (202, column);
      case (
        'PATCH',
        ['tablesdb', _, 'tables', final id, 'columns', _, final key],
      ):
        final column = columnsOf(id).firstWhere((c) => c['key'] == key);
        final renamed = body.remove('newKey');
        column.addAll({...body, 'key': renamed ?? key});
        for (final index in indexesOf(id)) {
          index['columns'] = [
            for (final column in index['columns'] as List)
              if (column == key) renamed ?? key else column,
          ];
        }
        return (200, column);
      case (
        'DELETE',
        ['tablesdb', _, 'tables', final id, 'columns', final key],
      ):
        columnsOf(id).removeWhere((column) => column['key'] == key);
        return (204, null);
      case ('POST', ['tablesdb', _, 'tables', final id, 'indexes']):
        final index = {...body, 'status': 'processing', 'error': ''};
        indexesOf(id).add(index);
        return (202, index);
      case (
        'DELETE',
        ['tablesdb', _, 'tables', final id, 'indexes', final key],
      ):
        indexesOf(id).removeWhere((index) => index['key'] == key);
        return (204, null);
    }
    return (404, {'message': 'no route', 'type': 'general_route_not_found'});
  }

  Future<void> _answer(HttpRequest request) async {
    final text = await utf8.decodeStream(request);
    final path = request.uri.pathSegments.skip(1).toList();
    if (request.method != 'GET') {
      writes.add(
        [request.method, path.skip(2).join('/'), text].join(' ').trim(),
      );
    }
    final queries = request.uri.queryParametersAll['queries[]'] ?? const [];
    var (status, body) = _reply(
      request.method,
      path,
      text.isEmpty ? {} : jsonDecode(text) as _Json,
    );
    final isNull = [
      for (final query in queries)
        if (jsonDecode(query) case {'method': 'isNull', 'attribute': final key})
          key,
    ];
    if (isNull.any(emptyIn.contains)) {
      body = {
        'rows': [
          {r'$id': '1'},
        ],
      };
    }
    // What is answered is what was there when it was asked.
    final answer = jsonEncode(body);
    if (request.method == 'GET') _settle();
    request.response.statusCode = status;
    if (body != null) {
      request.response
        ..headers.contentType = ContentType.json
        ..write(answer);
    }
    await request.response.close();
  }
}

void main() {
  late StringBuffer out;
  late StringBuffer err;
  late Directory directory;
  late _Server server;
  late String specPath;

  Future<int> awgen(
    List<String> arguments, {
    List<String>? answers,
    Map<String, String> environment = const {'APPWRITE_API_KEY': 'key'},
  }) {
    out = StringBuffer();
    err = StringBuffer();
    final left = [...?answers];
    return runAwgen(
      [...arguments, '--spec', specPath],
      out: out,
      err: err,
      environment: environment,
      ask: answers == null
          ? null
          : (question, {isSecret = false}) async {
              out.writeln(question);
              return left.removeAt(0);
            },
    );
  }

  File file(String name) => File(p.join(directory.path, name));

  void writeSpec(String rest) => file('appwrite_typed.yaml').writeAsStringSync(
    'appwrite: "2.8"\n'
    'endpoint: ${server.endpoint}\n'
    'project: demo\n'
    'database: main\n'
    '$rest',
  );

  const package = 'package: {name: notes_client, directory: notes_client}\n';

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('awgen_apply_test');
    server = await _Server.start();
    specPath = file('appwrite_typed.yaml').path;
  });

  tearDown(() async {
    await server.close();
    directory.deleteSync(recursive: true);
  });

  void writeNotes(String schema, {String queries = ''}) => writeSpec('''
$package
tables: {notes: {queries: {$queries}}}
schema:
$schema''');

  group('apply', () {
    const schema = '''
  tables:
    notes:
      permissions: {read: [any]}
      columns:
        title: varchar(64)
        about: {relation: topics, kind: manyToOne}
    topics:
      columns: {name: text}
  buckets:
    files: {fileSecurity: true}
''';

    test('changes nothing when the packages could not be generated', () async {
      server.tables = null;
      // The spec has no `topics`, which the client of `notes` needs.
      writeNotes(schema, queries: 'one: {by: title}');
      for (final flag in ['--dry-run', '--yes']) {
        expect(await awgen(['apply', flag]), 2);
        expect('$err', contains('points at table `topics`'));
      }
      expect(server.writes, isEmpty);
    });

    test('creates in the order the server needs', () async {
      server.tables = null;
      writeSpec('''
$package
tables:
  notes: {queries: {one: {by: title}}}
  topics: {client: false}
schema:
$schema''');
      expect(await awgen(['apply'], answers: ['y']), 0, reason: '$err');
      expect(
        '$out',
        startsWith('''
To change:
    + database main: new database
    + notes: new table
    + notes.title: varchar(64)
    + notes.about: manyToOne relation to topics
    + notes: unique index on title, for notes.one
    + topics: new table
    + topics.name: text
    + bucket files: new bucket
Make these 8 changes? [y/N] 
'''),
      );
      expect(server.writes, [
        'POST  {"databaseId":"main","name":"main"}',
        'POST  {"bucketId":"files","name":"files","fileSecurity":true}',
        'POST tables {"tableId":"notes","name":"notes",'
            r'"permissions":["read(\"any\")"]}',
        'POST tables {"tableId":"topics","name":"topics"}',
        'POST tables/notes/columns/varchar '
            '{"key":"title","required":true,"size":64}',
        'POST tables/topics/columns/text {"key":"name","required":true}',
        'POST tables/notes/columns/relationship {"key":"about",'
            '"relatedTableId":"topics","type":"manyToOne",'
            '"onDelete":"restrict","twoWay":false}',
        'POST tables/notes/indexes {"key":"unique_title","type":"unique",'
            '"columns":["title"],"orders":["asc"]}',
      ]);
      // The snapshot is of the server it is pulled from.
      expect(file('schema.snapshot.json').existsSync(), isTrue);

      expect(await awgen(['apply', '--yes']), 0);
      expect('$out', contains('Nothing to change'));
      expect(await awgen(['check']), 0, reason: '$err');
      expect('$out', contains('The server is what the schema says'));
    });

    test('deletes a column the server could not make', () async {
      server.unmakeable = {'title'};
      writeNotes('  tables: {notes: {columns: {title: text}}}\n');
      expect(await awgen(['apply', '--yes']), 2);
      expect(
        '$err',
        contains('notes.title: the server could not make the column: No room'),
      );
      expect(server.columnsOf('notes'), isEmpty);
    });
  });

  group('a server that has changed', () {
    const schema = '''
  tables:
    notes:
      columns:
        title: varchar(64)
        body: text?
''';

    setUp(() async {
      writeNotes(schema);
      expect(await awgen(['apply', '--yes']), 0, reason: '$err');
      server.writes.clear();
    });

    test('asks twice for what breaks the clients', () async {
      writeNotes(schema.replaceFirst('body: text?', 'kind: text'));
      expect(await awgen(['apply'], answers: ['y', 'n']), 0);
      expect(
        '$out',
        contains('''
To change:
  ! + notes.kind: text
Only with `--allow-delete`, because something is lost:
  ! - notes.body: text?, not in the schema
'''),
      );
      expect('$out', contains('1 of them may break the clients in use.'));
      expect('$out', endsWith('Nothing was changed.\n'));

      expect(await awgen(['apply', '--yes']), 2);
      expect('$err', contains('Pass `--allow-breaking`'));
      expect(await awgen(['apply']), 2);
      expect('$err', contains('no terminal'));
      expect(server.writes, isEmpty);

      expect(
        await awgen([
          'apply', '--yes', '--allow-breaking', '--allow-delete', //
        ]),
        0,
      );
      expect(server.writes, [
        'POST tables/notes/columns/text {"key":"kind","required":true}',
        'DELETE tables/notes/columns/body',
      ]);
    });

    test('makes a column required only when no row is without', () async {
      writeNotes(schema.replaceFirst('text?', 'text'));
      server.emptyIn = {'body'};
      expect(await awgen(['apply', '--yes', '--allow-breaking']), 2);
      expect('$out', contains('some rows have no value. Fill them in first'));
      expect(server.writes, isEmpty);

      server.emptyIn = {};
      expect(await awgen(['apply', '--yes', '--allow-breaking']), 0);
      expect(server.writes, [
        'PATCH tables/notes/columns/text/body '
            '{"required":true,"default":null}',
      ]);
    });

    test('renames and changes a column in one request', () async {
      writeNotes(
        schema.replaceFirst(
          'title: varchar(64)',
          'headline: {type: varchar(128), renamedFrom: title}',
        ),
      );
      expect(await awgen(['apply', '--yes', '--allow-breaking']), 0);
      expect(server.writes, [
        'PATCH tables/notes/columns/varchar/title {"newKey":"headline",'
            '"required":true,"default":null,"size":128}',
      ]);
      expect(await awgen(['apply', '--yes']), 0);
      expect('$out', contains('Nothing to change'));
    });

    test('generate says the schema is ahead of the snapshot', () async {
      writeNotes(schema.replaceFirst('64', '99'));
      expect(await awgen(['generate', '--dry-run']), 0);
      expect(
        '$err',
        contains(
          '  notes.title: size 64 in the snapshot, 99 in the schema\n'
          'Run `awgen apply`',
        ),
      );
    });

    test('check says so of the server', () async {
      writeNotes(schema.replaceFirst('64', '99'));
      expect(await awgen(['check']), 1);
      expect('$err', contains('The server is not what the schema says:'));
      expect('$err', contains('notes.title: size 64 on the server, 99 in the'));
    });

    group('in the console', () {
      setUp(() {
        server.columnsOf('notes').add({
          'key': 'nick',
          'type': 'varchar',
          'size': 20,
          'required': false,
          'array': false,
          'default': null,
          'status': 'available',
        });
      });

      test('sync takes it into the schema when told to', () async {
        expect(await awgen(['sync', '--no-build'], answers: ['y']), 0);
        expect(
          '$out',
          startsWith('''
The server differs from the schema:
  notes.nick: varchar(20)? on the server, not in the schema
Take it into the schema? [y/N] 
'''),
        );
        expect(
          file('appwrite_typed.yaml').readAsStringSync(),
          endsWith('$schema        nick: varchar(20)?\n'),
        );
        expect(
          file(
                'notes_client/lib/src/generated/models/note.dart',
              ).existsSync() ||
              directory
                  .listSync(recursive: true)
                  .whereType<File>()
                  .any((file) => file.readAsStringSync().contains('nick')),
          isTrue,
        );
        expect(server.writes, isEmpty);
      });

      test('sync leaves the schema alone when told so, and alone', () async {
        final before = file('appwrite_typed.yaml').readAsStringSync();
        expect(await awgen(['sync', '--no-build'], answers: ['n']), 0);
        expect(file('appwrite_typed.yaml').readAsStringSync(), before);
        // The snapshot is what the server has, whatever the schema says.
        expect(
          file('schema.snapshot.json').readAsStringSync(),
          contains('nick'),
        );
        // Without a terminal it ends with an error.
        expect(await awgen(['sync', '--no-build']), 1);
        expect('$err', contains('notes.nick'));
        expect(file('appwrite_typed.yaml').readAsStringSync(), before);
        expect(await awgen(['pull']), 1);
      });

      test('sync does not undo what is not applied yet', () async {
        writeNotes('$schema        draft: text?\n');
        expect(await awgen(['sync', '--no-build'], answers: ['y']), 0);
        final spec = file('appwrite_typed.yaml').readAsStringSync();
        expect(spec, contains('draft: text?'));
        expect(spec, contains('nick: varchar(20)?'));
        expect(
          '$out',
          contains(
            'In the schema, and not on the server yet:\n'
            '  notes.draft: in the schema, not on the server\n',
          ),
        );
      });

      test('pull --schema takes what the server has', () async {
        server.tables!['extra'] = {
          r'$id': 'extra',
          'name': 'extra',
          r'$permissions': <Object>[],
          'rowSecurity': false,
          'columns': <_Json>[],
          'indexes': <_Json>[],
        };
        writeNotes('$schema        draft: text?\n');
        expect(await awgen(['pull', '--schema']), 2);
        expect('$err', contains('pass `--yes`'));
        expect('$out', contains('not in the schema: extra. Add one with'));
        expect(
          await awgen(['pull', '--schema', '--yes', '--add', 'extra']),
          0,
          reason: '$err',
        );
        final spec = file('appwrite_typed.yaml').readAsStringSync();
        expect(spec, isNot(contains('draft')));
        expect(spec, contains('nick: varchar(20)?'));
        expect(spec, contains('    extra:\n      permissions: {}\n'));
        expect(await awgen(['pull', '--schema', '--add', 'extra']), 2);
        expect('$err', contains('has `extra` already'));
      });

      test('what a table not applied yet has is never taken away', () async {
        const reactions = '''
    reactions:
      columns:
        kind: varchar(20)
        weight: integer?
      indexes: [kind, {unique: [weight]}]
''';
        final snapshot = file('schema.snapshot.json');
        final applied = snapshot.readAsStringSync();
        const withNick = '$schema        nick: varchar(20)?\n';
        for (final (taken, command, answers, code) in [
          (false, ['pull', '--schema', '--yes'], null, 0),
          (true, ['pull', '--schema', '--yes'], null, 0),
          (true, ['pull', '--schema'], ['y'], 0),
          (true, ['pull'], ['y'], 0),
          (true, ['sync', '--no-build'], ['y'], 0),
          (false, ['pull'], null, 1),
        ]) {
          snapshot.writeAsStringSync(applied);
          // Whether there is something else on the server to take.
          writeNotes('${taken ? schema : withNick}$reactions');
          expect(await awgen(command, answers: answers), code, reason: '$err');
          final spec = file('appwrite_typed.yaml').readAsStringSync();
          expect(spec, contains(reactions), reason: '$command');
          expect(spec, contains('nick: varchar(20)?'), reason: '$command');
          expect(
            '$out$err',
            allOf(
              contains('  reactions: the table is not on the server\n'),
              isNot(contains('reactions.')),
            ),
          );
        }
      });
    });
  });

  group('what only the schema has', () {
    const old = '''
  tables:
    notes:
      columns:
        title: varchar(64)
''';
    const added = '''
    reactions:
      columns:
        kind: {type: enum, values: [like, heart]}
        code: varchar(20)
        weight: {type: integer?, min: 0, max: 5, default: 1}
        note: {relation: notes, kind: manyToOne, twoWay: reactions}
  buckets:
    stickers: {maximumFileSize: 2MB, allowedFileExtensions: [png]}
  vectors:
    search:
      collections:
        hints: {dimension: 3}
''';
    const packages = '''
structs: {Hint: {text: string}}
packages:
  notes_client:
    directory: notes_client
    tables: {notes: {}}
  notes_server:
    directory: notes_server
    target: server
    tables:
      notes: {}
      reactions:
        queries:
          byCode: {by: code}
          light: {where: [weight < 3], orderBy: [weight]}
    buckets: {stickers: {operations: [upload]}}
    vectors: {hints: {database: search, metadata: Hint}}
    functions:
      react:
        package: {directory: react_function}
        deploy: false
        uses:
          tables: {reactions: [get], notes: [get]}
          buckets: {stickers: {operations: [upload]}}
        routes:
          react: {method: POST, path: /}
''';

    setUp(() async {
      writeSpec('''
$package
tables: {notes: {}}
schema:
$old''');
      expect(await awgen(['apply', '--yes']), 0, reason: '$err');
      server.writes.clear();
      writeSpec(
        '${packages.replaceFirst('''
    tables: {notes: {}}
''', '''
    tables: {notes: {}, reactions: {client: false}}
''')}schema:\n$old$added',
      );
    });

    Map<String, String> generated() => {
      for (final item in directory.listSync(recursive: true))
        if (item is File && p.extension(item.path) == '.dart')
          p.relative(item.path, from: directory.path): item.readAsStringSync(),
    };

    test('is generated from it, and the same code once it is made', () async {
      expect(await awgen(['generate', '--no-build']), 0, reason: '$err');
      expect(
        '$err',
        startsWith(
          'Warning: not in the schema snapshot, so taken from the `schema` of '
          'the spec: the table `reactions`, the bucket `stickers`, the vector '
          'collection `search/hints`. ',
        ),
      );
      // The indexes its queries need are made with it.
      expect('$err', isNot(contains('index')));
      final before = generated();
      expect(before.keys, contains(startsWith('react_function')));
      expect(
        before.values,
        contains(contains('maximumFileSize = 2000000')),
      );
      expect(await awgen(['generate', '--check']), 0, reason: '$err$out');

      expect(
        await awgen(['apply', '--yes', '--allow-breaking']),
        0,
        reason: '$err',
      );
      expect(
        file('schema.snapshot.json').readAsStringSync(),
        allOf(contains('reactions'), contains('stickers'), contains('hints')),
      );
      expect(await awgen(['generate', '--check']), 0, reason: '$err$out');
      expect('$err', isEmpty);
      expect(generated(), before);
    });

    test('needs no snapshot when nothing else is named', () async {
      file('schema.snapshot.json').deleteSync();
      expect(await awgen(['generate', '--no-build']), 0, reason: '$err');
      expect('$err', contains('the table `notes`, the table `reactions`'));
      expect(await awgen(['check', '--breaking']), 1);
      expect('$err', contains('  ! reactions: the table is not on the server'));
      expect('$err', isNot(contains('! notes:')));
    });

    test('pull goes on without it, and not without what it had', () async {
      expect(await awgen(['pull']), 1);
      expect(
        '$err',
        contains(
          'Warning: the server does not have the table `reactions`, the '
          'bucket `stickers`, the vector collection `search/hints` yet.',
        ),
      );
      expect('$out', contains('The snapshot is up to date'));

      server.tables!.remove('notes');
      final snapshot = file('schema.snapshot.json').readAsStringSync();
      expect(await awgen(['pull']), 2);
      expect(
        '$err',
        contains(
          'the server does not have the table `notes`, which the spec names. '
          'Nothing was written. The `schema` of the spec has it: `awgen '
          'apply` makes it.',
        ),
      );
      expect(file('schema.snapshot.json').readAsStringSync(), snapshot);
    });

    test('check says the code does not work with a server without it, or '
        'with another one', () async {
      expect(await awgen(['check', '--breaking']), 1);
      expect(
        '$err',
        allOf(
          contains('  ! reactions: the table is not on the server\n'),
          contains('  ! bucket stickers: not on the server\n'),
          contains('  ! vectors search/hints: not on the server\n'),
        ),
      );

      // Made on the server, and the snapshot is not pulled yet.
      final snapshot = file('schema.snapshot.json').readAsStringSync();
      expect(await awgen(['apply', '--yes', '--allow-breaking']), 0);
      file('schema.snapshot.json').writeAsStringSync(snapshot);
      expect(await awgen(['check', '--breaking']), 0, reason: '$err');

      server
              .columnsOf('reactions')
              .firstWhere(
                (column) => column['key'] == 'code',
              )['type'] =
          'integer';
      server.buckets['stickers']!['maximumFileSize'] = 1000;
      expect(await awgen(['check', '--breaking']), 1);
      expect(
        '$err',
        allOf(
          contains('  ! reactions.code: type "varchar" → "integer"\n'),
          contains('  ! bucket stickers: maximumFileSize 2000000 → 1000\n'),
          isNot(contains('! reactions.kind')),
        ),
      );
    });

    test('deploy stops until the server has it', () async {
      final spec = file('appwrite_typed.yaml');
      spec.writeAsStringSync(
        spec.readAsStringSync().replaceFirst('deploy: false', 'deploy: {}'),
      );
      expect(await awgen(['deploy']), 2);
      expect(
        '$err',
        'The server does not have:\n'
            '  the table `reactions`, used by `react`\n'
            '  the bucket `stickers`, used by `react`\n'
            'Run `awgen apply` first. Nothing was deployed.\n',
      );
      expect(server.writes, isEmpty);

      // A key that may not look.
      server.forbidden = {'storage', 'tablesdb'};
      expect(await awgen(['deploy']), 2);
      expect(
        '$err',
        contains(
          'the key in APPWRITE_API_KEY has no tables.read and no '
          'buckets.read scope. Nothing was deployed.',
        ),
      );
      server.forbidden = {};

      expect(await awgen(['apply', '--yes', '--allow-breaking']), 0);
      // Goes on to the code, which is not generated here.
      expect(await awgen(['deploy']), 2);
      expect('$err', isNot(contains('does not have')));
      server.forbidden = {'storage', 'tablesdb'};
      expect(await awgen(['deploy']), 2);
      expect(
        '$err',
        startsWith('Warning: not checked whether the server has what the'),
      );
    });

    test('a query it cannot answer is still a mistake', () async {
      final spec = file('appwrite_typed.yaml');
      spec.writeAsStringSync(
        spec.readAsStringSync().replaceFirst('by: code', 'by: cod'),
      );
      expect(await awgen(['generate', '--no-build']), 2);
      expect('$err', contains('`cod`'));
      expect('$err', isNot(contains('unique index')));
    });
  });

  test('pull --schema writes the first schema', () async {
    server.tables = {
      'notes': {
        r'$id': 'notes',
        'name': 'Notes',
        r'$permissions': ['read("any")'],
        'rowSecurity': true,
        'columns': <_Json>[
          for (final key in ['site', 'photo'])
            {
              'key': key,
              'type': 'varchar',
              'size': 99,
              'required': key == 'site',
              'array': false,
              'default': null,
              'status': 'available',
            },
        ],
        'indexes': <_Json>[
          for (final (key, type) in [('a', 'key'), ('b', 'unique')])
            {
              'key': key,
              'type': type,
              'columns': ['site'],
              'orders': <Object>[],
              'lengths': [0],
              'status': 'available',
            },
        ],
      },
    };
    writeSpec('''

packages:
  one:
    tables: {notes: {convert: {site: uri, photo: uri}}}
  two:
    tables: {notes: {convert: {site: uri}, queries: {one: {by: site}}}}
''');
    expect(await awgen(['pull', '--schema']), 0, reason: '$err');
    expect(file('schema.yaml').readAsStringSync(), r'''
# $schema: ./appwrite_typed.schema.json#/$defs/schema
# What the server has to have. `awgen apply` brings a change here to the
# server, `awgen pull --schema` a change of the server here.
database: {name: Main}
tables:
  notes:
    name: Notes
    permissions:
      read: [any]
    rowSecurity: true
    columns:
      site:
        type: varchar(99)
        convert: uri
      photo: varchar(99)?
    indexes: [site]
''');
    expect(
      file('appwrite_typed.yaml').readAsStringSync(),
      contains('database: main\nschema: schema.yaml\n\npackages:'),
    );

    expect(
      '$out',
      contains('''
They can be removed from the spec:
  one: notes, `convert`, site
  two: notes, `convert`, site
'''),
    );
    expect('$out', contains('stay where they are:\n  one: notes, `convert`, '));

    expect(await awgen(['apply', '--dry-run']), 0);
    expect('$out', contains('Nothing to change'));
    expect('$err', contains('can be removed here'));

    expect(await awgen(['indexes']), 0);
    expect('$out', contains('unique index on site (b)\n    for notes.one'));
    expect(
      '$out',
      contains('index on site (a)\n    in the schema, for no query'),
    );
    expect(server.writes, isEmpty);

    // The same for a spec in JSON, and then a change of the server.
    specPath = file('appwrite_typed.json').path;
    file('appwrite_typed.json').writeAsStringSync(
      yamlToJson(
        file(
          'appwrite_typed.yaml',
        ).readAsStringSync().replaceFirst('schema: schema.yaml\n', ''),
      ),
    );
    expect(await awgen(['pull', '--schema']), 0, reason: '$err');
    const schema = r'''
{
  "$schema": "./appwrite_typed.schema.json#/$defs/schema",
  "database": {
    "name": "Main"
  },
  "tables": {
    "notes": {
      "name": "Notes",
      "permissions": {
        "read": ["any"]
      },
      "rowSecurity": true,
      "columns": {
        "site": {
          "type": "varchar(99)",
          "convert": "uri"
        },
        "photo": "varchar(99)?"
      },
      "indexes": ["site"]
    }
  }
}
''';
    expect(file('schema.json').readAsStringSync(), schema);
    expect(
      file('appwrite_typed.json').readAsStringSync(),
      contains('  "database": "main",\n  "schema": "schema.json",\n'),
    );
    server.columnsOf('notes').last['size'] = 20;
    expect(await awgen(['pull', '--schema', '--yes']), 0, reason: '$err');
    expect(
      file('schema.json').readAsStringSync(),
      schema.replaceFirst('(99)?', '(20)?'),
    );
  });

  test('apply changes the environment it is told', () async {
    file('appwrite_typed.yaml').writeAsStringSync('''
appwrite: "2.8"
environments:
  dev: {endpoint: ${server.endpoint}, project: demo, database: main}
  prod: {endpoint: ${server.endpoint}, project: demo, database: main}
pullFrom: dev
$package
tables: {notes: {}}
schema: {tables: {notes: {columns: {a: text}}}}
''');
    const keys = {'APPWRITE_API_KEY_PROD': 'key'};
    expect(await awgen(['apply', '--yes'], environment: keys), 2);
    expect('$err', contains('say which one with `--env <name>`'));
    expect(
      await awgen(['apply', '--yes', '--env', 'prod'], environment: keys),
      0,
      reason: '$err',
    );
    expect('$out', startsWith('Environment `prod`: to change:'));
    // It is `dev` the packages are generated for.
    expect(file('schema.snapshot.json').existsSync(), isFalse);
  });

  group('VectorsDB', () {
    const spec = '''
structs: {Hint: {title: string!}}
package: {name: hints_client, directory: hints_client}
vectors: {hints: {database: search, metadata: Hint}}
''';

    void writeVectors(
      String hints, {
      String settings = 'name: Search',
    }) => writeSpec('''
${spec}schema:
  vectors:
    search:
      $settings
      collections:
        hints: $hints   # of the shop
''');

    /// What was written, with the whole path: `writes` leave out the id of
    /// the database.
    List<String> written() {
      final writes = [...server.writes];
      server.writes.clear();
      return writes;
    }

    test('makes databases, collections and indexes', () async {
      // There is no database of tables, and nobody asks for one.
      server.tables = null;
      writeVectors(
        '{dimension: 4, permissions: {read: [any]}, '
        r'indexes: [hnsw_cosine, "$updatedAt desc"]}',
      );
      expect(await awgen(['apply', '--yes']), 0, reason: '$err');
      expect('$out', contains('+ vectors search/hints: new collection'));
      expect(written(), [
        'POST  {"databaseId":"search","name":"Search"}',
        'POST collections {"collectionId":"hints","name":"hints",'
            r'"dimension":4,"permissions":["read(\"any\")"]}',
        'POST collections/hints/indexes {"key":"hnsw_cosine_embeddings",'
            '"type":"hnsw_cosine","attributes":["embeddings"]}',
        'POST collections/hints/indexes {"key":"by_updatedAt","type":"key",'
            r'"attributes":["$updatedAt"],"orders":["DESC"]}',
      ]);
      // The index the server makes itself is not one too many.
      expect(await awgen(['apply', '--yes']), 0);
      expect('$out', contains('Nothing to change'));
      expect(await awgen(['check']), 0, reason: '$err');
    });

    test('a vector of another length takes a new collection', () async {
      writeVectors('{dimension: 4, indexes: [hnsw_cosine, hnsw_dot]}');
      await awgen(['apply', '--yes']);
      written();
      // What an update says of the length changes nothing in the server.
      server._collection('search', 'hints')!['dimension'] = 8;
      expect(await awgen(['check']), 0, reason: '$err');

      writeVectors(
        '{dimension: 8, documentSecurity: true, indexes: [hnsw_cosine]}',
        settings: 'description: All of it',
      );
      expect(await awgen(['apply', '--yes']), 0, reason: '$err');
      expect(
        '$out',
        contains('! - vectors search/hints: dimension 4 → 8 (the server'),
      );
      expect(written(), [
        // The server would turn the database on otherwise.
        'PUT  {"name":"Search","enabled":true,"description":"All of it"}',
        'PUT collections/hints {"name":"hints","documentSecurity":true}',
      ]);

      expect(
        await awgen(['apply', '--yes', '--allow-delete', '--allow-breaking']),
        0,
        reason: '$err',
      );
      expect(written(), [
        'DELETE collections/hints',
        'POST collections {"collectionId":"hints","name":"hints",'
            '"dimension":8,"permissions":[],"documentSecurity":true,'
            '"enabled":true,"description":""}',
        'POST collections/hints/indexes {"key":"hnsw_cosine_embeddings",'
            '"type":"hnsw_cosine","attributes":["embeddings"]}',
      ]);
      expect(await awgen(['check']), 0, reason: '$err');
    });

    test('pull --schema keeps a collection not applied yet', () async {
      writeVectors('{dimension: 4, indexes: [hnsw_cosine]}');
      expect(await awgen(['apply', '--yes']), 0, reason: '$err');
      final spec = file('appwrite_typed.yaml');
      spec.writeAsStringSync(
        '${spec.readAsStringSync()}'
        '        fresh: {dimension: 3, indexes: [hnsw_dot]}\n',
      );
      final before = spec.readAsStringSync();
      expect(await awgen(['pull', '--schema', '--yes']), 0, reason: '$err');
      expect(spec.readAsStringSync(), before);
      expect('$out', contains('Only `awgen apply` can settle these:'));
      expect('$out', contains('search/fresh'));
    });

    test('an index that was not built is deleted and told', () async {
      server.unmakeable = {'hnsw_dot_embeddings'};
      writeVectors('{dimension: 4, indexes: [hnsw_dot]}');
      expect(await awgen(['apply', '--yes']), 2);
      expect(
        '$err',
        contains(
          'Failed: vectors search/hints: hnsw_dot index on embeddings: the '
          'server could not build it',
        ),
      );
      expect(
        written().last,
        'DELETE collections/hints/indexes/hnsw_dot_embeddings',
      );
    });

    test('pull --schema takes what the server has', () async {
      writeVectors('{dimension: 4, indexes: [hnsw_cosine]}');
      await awgen(['apply', '--yes']);
      server._vectors(
        'POST',
        ['search', 'collections'],
        {
          'collectionId': 'other',
          'name': 'Other',
          'dimension': 3,
        },
      );
      written();
      writeVectors(
        '{dimension: 5, enabled: false, indexes: [hnsw_dot]}',
        settings: 'name: Find',
      );
      expect(await awgen(['pull', '--schema', '--yes']), 0, reason: '$err');
      expect(
        '$out',
        contains('not in the schema: search/other. Add one with `--add'),
      );
      expect(
        await awgen(['pull', '--schema', '--yes', '--add', 'search/other']),
        0,
        reason: '$err',
      );
      expect(
        file('appwrite_typed.yaml').readAsStringSync(),
        endsWith('''
  vectors:
    search:
      name: Search
      collections:
        hints: {dimension: 4, enabled: true, indexes: [hnsw_cosine]}   # of the shop
        other:
          name: Other
          dimension: 3
          permissions: {}
          documentSecurity: false
'''),
      );
      expect(
        await awgen(['pull', '--schema', '--yes', '--add', 'search/none']),
        2,
      );
      expect('$err', contains('no vector collection `search/none`'));
      expect(written(), isEmpty);
    });

    test('the first schema has the vector collections', () async {
      writeVectors('{dimension: 4, indexes: [hnsw_cosine]}');
      await awgen(['apply', '--yes']);
      // A collection of another app, which no package of the spec names.
      server._vectors(
        'POST',
        ['search', 'collections'],
        {'collectionId': 'other', 'name': 'Other', 'dimension': 3},
      );
      writeSpec(spec);
      expect(await awgen(['pull', '--schema']), 0, reason: '$err');
      expect(
        '$out',
        allOf(
          contains('1 vector collections'),
          contains(
            'that no package of the spec names are not in the schema: '
            'search/other. Add one with',
          ),
        ),
      );
      expect(
        file('schema.yaml').readAsStringSync(),
        endsWith('''
vectors:
  search:
    name: Search
    collections:
      hints:
        dimension: 4
        permissions: {}
        documentSecurity: false
        indexes: [hnsw_cosine]
'''),
      );
      expect(await awgen(['apply', '--dry-run']), 0);
      expect('$out', contains('Nothing to change'));
    });

    test('what the server cannot make is told before', () async {
      for (final (hints, told) in [
        ('{}', 'needs `dimension`'),
        ('{dimension: 20000}', 'a number from 1 to 16000'),
        (
          '{dimension: 2048, indexes: [hnsw_cosine]}',
          'more than 2000 numbers, and these have 2048',
        ),
        (
          '{dimension: 4, indexes: [hnsw_cosin]}',
          'Did you mean `hnsw_cosine`?',
        ),
        (
          '{dimension: 4, indexes: [metadata.kind]}',
          'makes no index of a key of the metadata',
        ),
        ('{dimension: 4, rowSecurity: true}', 'called `documentSecurity`'),
      ]) {
        writeVectors(hints);
        expect(await awgen(['apply', '--dry-run']), 2, reason: hints);
        expect('$err', contains(told));
      }
    });
  });
}
