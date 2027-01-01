// The commands that work with functions already on the server, against a
// server on this machine.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

Map<String, dynamic> _function(
  String id, {
  bool isOurs = true,
  String deploymentId = '',
}) => {
  r'$id': id,
  'name': 'The $id',
  'deploymentId': deploymentId,
  'vars': [
    if (isOurs) {r'$id': 'v', 'key': versionVariable, 'value': 'x'},
  ],
};

void main() {
  late HttpServer http;
  late Directory directory;
  late StringBuffer out;
  late StringBuffer err;
  late List<Map<String, dynamic>> functions;
  late List<Map<String, dynamic>> deployments;
  late List<String> writes;

  setUp(() async {
    out = StringBuffer();
    err = StringBuffer();
    writes = [];
    functions = [
      _function('reports', deploymentId: 'd3'),
      _function('old'),
      _function('foreign', isOurs: false),
    ];
    deployments = [
      for (final (id, day, status) in [
        ('d4', 4, 'failed'),
        ('d3', 3, 'ready'),
        ('d2', 2, 'ready'),
        ('d1', 1, 'ready'),
      ])
        {
          r'$id': id,
          r'$createdAt': '2027-01-0${day}T00:00:00.000+00:00',
          'status': status,
        },
    ];
    directory = Directory.systemTemp.createTempSync('awgen_functions_test');
    final bound = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    http = bound;
    bound.listen((request) async {
      final body = await utf8.decodeStream(request);
      final path = request.uri.pathSegments.skip(1).join('/');
      if (request.method != 'GET') {
        writes.add('${request.method} $path $body'.trim());
      }
      final queries = [
        for (final query
            in request.uri.queryParametersAll['queries[]'] ?? const <String>[])
          jsonDecode(query) as Map<String, dynamic>,
      ];
      List<Object> page(List<Map<String, dynamic>> items) {
        final after = queries
            .where((query) => query['method'] == 'cursorAfter')
            .map((query) => (query['values'] as List).single)
            .firstOrNull;
        return after == null
            ? items
            : items.skipWhile((item) => item[r'$id'] != after).skip(1).toList();
      }

      final found = functions
          .where((function) => path == 'functions/${function[r'$id']}')
          .firstOrNull;
      final answer = switch (path) {
        'functions' => {'functions': page(functions)},
        'functions/reports/deployments' => {'deployments': page(deployments)},
        'functions/reports/variables' => {'variables': <Object>[]},
        'functions/runtimes' => {
          'runtimes': [
            {r'$id': 'dart-3.9'},
            {r'$id': 'node-22'},
          ],
        },
        'functions/specifications' => {
          'specifications': [
            {'slug': 's-1vcpu-512mb', 'enabled': true},
            {'slug': 's-8vcpu-8gb', 'enabled': false},
          ],
        },
        _ => found ?? {'message': 'no such thing'},
      };
      final isKnown =
          found != null ||
          !answer.containsKey('message') ||
          request.method != 'GET';
      request.response.statusCode = !isKnown
          ? 404
          : request.method == 'DELETE'
          ? 204
          : 200;
      if (request.method != 'DELETE') {
        request.response.write(jsonEncode(answer));
      }
      await request.response.close();
    });
  });

  tearDown(() async {
    await http.close(force: true);
    directory.deleteSync(recursive: true);
  });

  Future<int> awgen(
    List<String> arguments, {
    String? answer,
    String deploy = '{}',
  }) {
    out.clear();
    err.clear();
    final spec = File(p.join(directory.path, 'appwrite_typed.yaml'))
      ..writeAsStringSync('''
appwrite: "2.8"
endpoint: http://127.0.0.1:${http.port}/v1
project: demo
package: {name: reports_client}
functions:
  reports:
    package: {}
    deploy: $deploy
    routes:
      getTags: {method: GET, path: /tags, output: {list: string}}
''');
    return runAwgen(
      [...arguments, '--spec', spec.path],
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

  group('deploy --delete', () {
    test('deletes a function that is gone from the spec', () async {
      expect(await awgen(['deploy', '--delete', 'old', '--dry-run']), 0);
      expect('$out', contains('  old (The old)\n'));
      expect(await awgen(['deploy', '--delete', 'old'], answer: 'n'), 0);
      expect(await awgen(['deploy', '--delete', 'old']), 2);
      expect('$err', contains('no terminal'));
      expect(writes, isEmpty);

      expect(await awgen(['deploy', '--delete', 'old'], answer: 'y'), 0);
      expect('$out', contains('This cannot be undone.'));
      expect(writes, ['DELETE functions/old']);
    });

    test('deletes nothing when it may not delete one of them', () async {
      expect(
        await awgen([
          'deploy', '--yes', '--delete', 'old', '--delete', 'reports', //
          '--delete', 'foreign', '--delete', 'olt',
        ]),
        2,
      );
      expect('$err', contains('Function `reports` is in the spec'));
      expect('$err', contains('`foreign` was not deployed by `awgen`'));
      expect('$err', contains('no function `olt`'));
      expect('$err', contains('Did you mean `old`?'));
      expect(writes, isEmpty);
    });

    test('goes alone', () async {
      expect(await awgen(['deploy', '--delete', 'old', '--force']), 64);
      expect(await awgen(['deploy', '--yes']), 64);
    });
  });

  test('deploy names what the server cannot run before it writes', () async {
    expect(
      await awgen(
        ['deploy'],
        deploy: '{specification: {run: s-1vcpu-512mb, build: s-8vcpu-8gb}}',
      ),
      2,
    );
    expect(
      '$err',
      contains(
        'Function `reports`: the server does not run `dart-3.11`. It runs '
        'dart-3.9.',
      ),
    );
    expect('$err', contains('no specification `s-8vcpu-8gb` for builds'));
    expect('$err', isNot(contains('for executions')));
    expect(writes, isEmpty);
  });

  test('deploy --dry-run names the functions the spec no longer has', () async {
    final code = Directory(p.join(directory.path, 'reports_function', 'lib'))
      ..createSync(recursive: true);
    File(p.join(code.path, 'main.dart')).writeAsStringSync('');
    File(
      p.join(code.parent.path, 'pubspec.yaml'),
    ).writeAsStringSync('name: reports_function\n');
    expect(
      await awgen(['deploy', '--dry-run'], deploy: '{runtime: dart-3.9}'),
      0,
      reason: '$err',
    );
    expect(
      '$out',
      contains('Deployed by `awgen` before, and not in this spec: old. '),
    );
  });

  group('rollback', () {
    test('runs the deployment built before the active one', () async {
      expect(await awgen(['rollback', '--dry-run']), 0);
      expect('$out', '''
Deployments of reports:
  d3  2027-01-03T00:00:00.000+00:00  active
  d2  2027-01-02T00:00:00.000+00:00
  d1  2027-01-01T00:00:00.000+00:00
Would run d2
''');
      expect(await awgen(['rollback'], answer: 'n'), 0);
      expect(await awgen(['rollback']), 2);
      expect(writes, isEmpty);
      expect(await awgen(['rollback'], answer: 'y'), 0);
      expect(writes, [
        'PATCH functions/reports/deployment {"deploymentId":"d2"}',
      ]);
    });

    test('runs the one it is told', () async {
      expect(await awgen(['rollback', '--yes', '--to', 'd1']), 0);
      expect(writes.single, endsWith('{"deploymentId":"d1"}'));
      expect(await awgen(['rollback', '--yes', '--to', 'd4']), 2);
      expect('$err', contains('no built deployment `d4`. It has d3, d2, d1.'));
      expect(await awgen(['rollback', '--yes', '--to', 'd3']), 2);
      expect('$err', contains('is active already'));
    });

    test('has nowhere to go from the first one', () async {
      functions.first['deploymentId'] = 'd1';
      expect(await awgen(['rollback', '--yes']), 2);
      expect('$err', contains('no deployment built before the active one'));
      functions.first['deploymentId'] = '';
      expect(await awgen(['rollback', '--yes']), 2);
      expect('$err', contains('Name one with `--to`'));
      expect(await awgen(['rollback', '-f', 'report']), 2);
      expect('$err', contains('Did you mean `reports`?'));
      expect(writes, isEmpty);
    });
  });
}
