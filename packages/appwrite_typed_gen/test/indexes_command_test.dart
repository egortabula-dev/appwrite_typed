// The messages are long sentences split over lines.
// ignore_for_file: missing_whitespace_between_adjacent_strings

// Runs `awgen indexes` against a server on this machine that keeps indexes
// the way Appwrite does: it answers at once and builds them a moment later.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/index_builder.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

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

  /// The indexes of the table `notes`.
  List<Map<String, dynamic>> indexes = [];

  /// The columns the server cannot build an index of.
  Set<String> unbuildable = {};

  /// The columns the server refuses an index of.
  Set<String> refused = {};

  bool mayWrite = true;

  /// What was asked to be created and deleted.
  final writes = <String>[];

  String get endpoint => 'http://127.0.0.1:${_http.port}/v1';

  Future<void> close() => _http.close(force: true);

  Future<(int, Object?)> _write(HttpRequest request) async {
    if (!mayWrite) {
      return (
        401,
        {
          'message': 'missing scopes (["indexes.write"])',
          'type': 'general_unauthorized_scope',
        },
      );
    }
    if (request.method == 'DELETE') {
      final key = request.uri.pathSegments.last;
      writes.add('DELETE $key');
      indexes.removeWhere((index) => index['key'] == key);
      return (204, null);
    }
    final body = await utf8.decodeStream(request);
    writes.add(body);
    final index = jsonDecode(body) as Map<String, dynamic>;
    if ((index['columns'] as List).any(refused.contains)) {
      return (400, {'message': 'Too many indexes', 'type': 'index_limit'});
    }
    final made = {...index, 'status': 'processing', 'error': ''};
    indexes.add(made);
    return (202, made);
  }

  Future<void> _answer(HttpRequest request) async {
    const table = '/v1/tablesdb/main/tables/notes';
    final path = request.uri.path;
    final (status, body) = switch (path) {
      '/v1/health/version' => (200, {'version': '2.7.0'}),
      '$table/columns' => (
        200,
        {
          'columns': [
            for (final key in ['title', 'kind'])
              {'key': key, 'type': 'varchar', 'size': 64, 'required': true},
          ],
        },
      ),
      table => (200, {'rowSecurity': true, 'indexes': indexes}),
      _ when path.startsWith('$table/indexes') => await _write(request),
      _ => (404, {'message': 'no', 'type': 'general_not_found'}),
    };
    request.response.statusCode = status;
    if (body != null) {
      request.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
    }
    await request.response.close();
    if (path == table) {
      // Built by the next time someone asks.
      indexes = [
        for (final index in indexes)
          if (index['status'] != 'processing')
            index
          else if ((index['columns'] as List).any(unbuildable.contains))
            {...index, 'status': 'failed', 'error': 'Duplicate values'}
          else
            {...index, 'status': 'available'},
      ];
    }
  }
}

void main() {
  late StringBuffer out;
  late StringBuffer err;
  late Directory directory;
  late _Server server;
  late String specPath;

  Future<int> awgen(List<String> arguments, {String? answer}) {
    out = StringBuffer();
    err = StringBuffer();
    return runAwgen(
      [...arguments, '--spec', specPath],
      out: out,
      err: err,
      environment: const {'APPWRITE_API_KEY': 'key'},
      ask: answer == null
          ? null
          : (question, {isSecret = false}) async {
              out.writeln(question);
              return answer;
            },
    );
  }

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('awgen_indexes_test');
    server = await _Server.start();
    specPath = p.join(directory.path, 'appwrite_typed.yaml');
    File(specPath).writeAsStringSync('''
appwrite: "2.7"
endpoint: ${server.endpoint}
project: demo
database: main
package: {name: notes_client, directory: notes_client}
tables:
  notes:
    queries:
      getByTitle: {by: title}
      getNewest: {where: [kind == \$kind], orderBy: [{\$createdAt: desc}]}
      find: {where: [title search \$text]}
''');
  });

  tearDown(() async {
    await server.close();
    directory.deleteSync(recursive: true);
  });

  const listed =
      'Missing on the server:\n'
      '  notes: unique index on title\n'
      '    for notes.getByTitle\n'
      '  notes: fulltext index on title\n'
      '    for notes.find\n'
      r'  notes: index on kind, $createdAt desc'
      '\n'
      '    for notes.getNewest\n';

  test('shows what is missing, asks, creates it and waits for it', () async {
    expect(await awgen(['indexes'], answer: 'y'), 0);

    expect('$err', isEmpty);
    expect(
      '$out',
      '${listed}Create these 3? [y/N] \n'
          'Built notes.unique_title: unique index on title\n'
          'Built notes.search_title: fulltext index on title\n'
          r'Built notes.by_kind_createdAt: index on kind, $createdAt desc'
          '\n'
          'Next: run `awgen sync` to take them into the snapshot.\n',
    );
    expect(server.writes.map(jsonDecode), [
      {
        'key': 'unique_title',
        'type': 'unique',
        'columns': ['title'],
        'orders': ['asc'],
      },
      {
        'key': 'search_title',
        'type': 'fulltext',
        'columns': ['title'],
      },
      {
        'key': 'by_kind_createdAt',
        'type': 'key',
        'columns': ['kind', r'$createdAt'],
        'orders': ['asc', 'desc'],
      },
    ]);

    // Now there is nothing to do, and the packages can be generated.
    expect(await awgen(['indexes']), 0);
    expect('$out', startsWith('Nothing to create'));
    expect(await awgen(['sync', '--no-build', '--strict']), 0);
  });

  test('creates nothing without a yes', () async {
    for (final answer in ['', 'n', 'what']) {
      expect(await awgen(['indexes'], answer: answer), 0);
      expect('$out', endsWith('Nothing was created.\n'));
    }
    expect(await awgen(['indexes']), 2);
    expect('$out', listed);
    expect('$err', contains('pass `--yes`'));
    expect(server.writes, isEmpty);
  });

  test('deletes again what it could not get built, and nothing else', () async {
    server
      ..indexes = [
        {
          'key': 'Unique_Title',
          'type': 'key',
          'columns': ['kind'],
          'status': 'available',
        },
      ]
      ..unbuildable = {'title'};

    expect(await awgen(['indexes', '--yes']), 2);

    expect(
      '$err',
      'Failed: notes: unique index on title: the server could not build it: '
          'Duplicate values\n'
          'Failed: notes: fulltext index on title: the server could not build '
          'it: Duplicate values\n',
    );
    expect('$out', contains('Built notes.by_kind_createdAt'));
    // The name was taken by another index.
    expect(
      server.writes.where((write) => write.startsWith('DELETE')),
      ['DELETE unique_title_2', 'DELETE search_title'],
    );
    expect(server.indexes.map((index) => index['key']), [
      'Unique_Title',
      'by_kind_createdAt',
    ]);
  });

  test('one the server refuses does not stop the others', () async {
    server.refused = {'kind'};

    expect(await awgen(['indexes', '--yes']), 2);
    expect('$out', contains('Built notes.unique_title'));
    expect('$err', contains(r'index on kind, $createdAt desc: The server'));
    expect('$err', contains('Too many indexes'));
  });

  test('waits for what is being built, and leaves alone what failed '
      'before', () async {
    server.indexes = [
      {
        'key': 'mine',
        'type': 'unique',
        'columns': ['title'],
        'status': 'failed',
        'error': 'Duplicate values',
      },
      {
        'key': 'text',
        'type': 'fulltext',
        'columns': ['title'],
        'status': 'stuck',
      },
      {
        'key': 'newest',
        'type': 'key',
        'columns': ['kind', r'$createdAt'],
        'orders': ['ASC', 'DESC'],
        'status': 'processing',
      },
    ];
    expect(await awgen(['indexes']), 2);

    expect(server.writes, isEmpty);
    expect('$out', contains('Built notes.newest'));
    expect(
      '$err',
      contains(
        'Failed: notes: unique index on title: the server has it as `mine`, '
        'with the status `failed` (Duplicate values). Delete it in the '
        'console and run the command again.',
      ),
    );
    expect('$err', contains('with the status `stuck`. Delete it'));
  });

  test('sends a key that may not write to the console', () async {
    server.mayWrite = false;

    expect(await awgen(['indexes', '--yes']), 2);
    expect(
      '$err',
      'The key has neither the indexes.write nor the tables.write scope. '
          'Nothing was created.\n'
          'Give APPWRITE_API_KEY another key, or create them in the console:\n'
          '  ${server.endpoint.replaceAll('/v1', '')}/console/'
          'project-default-demo/databases/database-main/table-notes/indexes\n',
    );
  });

  test('the console of Appwrite Cloud is not at the address of its API', () {
    expect(
      '${consoleIndexes(
        endpoint: 'https://fra.cloud.appwrite.io/v1',
        project: 'demo',
        database: 'main',
        tableId: 'notes',
      )}',
      'https://cloud.appwrite.io/console/project-fra-demo/databases/'
          'database-main/table-notes/indexes',
    );
  });

  group('a query that is only slow', () {
    setUp(() {
      server.indexes = [
        for (final type in ['unique', 'fulltext'])
          {
            'key': type,
            'type': type,
            'columns': ['title'],
          },
      ];
    });

    test('is warned about, and the package is generated', () async {
      expect(await awgen(['sync', '--no-build']), 0);
      expect(
        '$err',
        'Warning: the snapshot has no index for some queries, so the server '
            'looks through the whole table for them:\n'
            r'  notes: index on kind, $createdAt desc'
            '\n'
            '    for notes.getNewest\n'
            'Run `awgen indexes` to create them, then `awgen sync`.\n',
      );
    });

    test('stops the generation with `--strict`', () async {
      expect(await awgen(['sync', '--no-build', '--strict']), 2);
      expect('$err', startsWith('With `--strict`: the snapshot has no index'));
      expect(
        Directory(p.join(directory.path, 'notes_client')).existsSync(),
        isFalse,
      );
    });
  });
}
