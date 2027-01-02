// The messages are long sentences split over lines.
// ignore_for_file: no_adjacent_strings_in_list

// Runs `doctor` against a server on this machine that looks at the scopes of
// a key as Appwrite does.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/key_rights.dart';
import 'package:appwrite_typed_gen/src/settings_kinds.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _key = 'the-right-key';

void main() {
  late Directory directory;
  late HttpServer http;
  late String version;
  late Set<String> scopes;
  late List<String> asked;
  late String dartVersion;

  File file(String path) => File(p.join(directory.path, path));

  (int, Object) answer(HttpRequest request) {
    final path = request.uri.path.replaceFirst('/v1', '');
    asked.add('${request.method} $path');
    if (path == '/health/version') return (200, {'version': version});
    (int, Object) refused(int status, String type) => (
      status,
      {'message': type, 'type': type},
    );
    if (request.headers.value('X-Appwrite-Key') != _key) {
      return refused(401, 'user_unauthorized');
    }
    final scope = switch (path) {
      '/project' => 'project.read',
      '/project/keys' => 'keys.read',
      '/storage/buckets' => 'buckets.read',
      '/tablesdb/main/tables' => 'tables.read',
      '/tablesdb/main/tables/awgen/columns' => 'columns.read',
      _ => fail('Asked for $path'),
    };
    if (!scopes.contains(scope)) {
      return refused(401, 'general_unauthorized_scope');
    }
    return switch (path) {
      '/project/keys' => (
        200,
        {
          'keys': [
            {'secret': 'another', 'scopes': <String>[]},
            {'secret': _key, 'scopes': scopes.toList()},
          ],
        },
      ),
      _ when path.contains('awgen') => refused(404, 'table_not_found'),
      _ => (200, <String, Object>{}),
    };
  }

  void spec([String more = '']) =>
      file('appwrite_typed.yaml')..writeAsStringSync('''
# \$schema: ./appwrite_typed.schema.json
appwrite: "2.8"
awgen: ^$generatorVersion
endpoint: http://127.0.0.1:${http.port}/v1
project: demo
database: main
package: {name: posts_client}
tables:
  users: {client: false}
  comments: {client: false}
  posts: {}
$more''');

  Future<ProcessResult> run(List<String> command, String _) async =>
      switch (command) {
        ['flutter', '--version'] => ProcessResult(
          0,
          0,
          'Flutter 3.44.0 • channel stable\nTools • Dart $dartVersion',
          '',
        ),
        ['dart', '--version'] => ProcessResult(
          0,
          0,
          'Dart SDK version: $dartVersion (stable)',
          '',
        ),
        // The directory is in no repository.
        ['git', ...] => ProcessResult(0, 128, '', 'not a git repository'),
        // What pub and build_runner leave.
        [_, 'pub', 'get'] => () {
          file('posts_client/.dart_tool/package_config.json')
            ..createSync(recursive: true)
            ..writeAsStringSync('{}');
          file('posts_client/pubspec.lock').writeAsStringSync(
            'packages: {appwrite: {version: "$appwriteSdkVersion"}}',
          );
          return ProcessResult(0, 0, '', '');
        }(),
        _ => () {
          for (final model in Directory(
            file('posts_client/lib').path,
          ).listSync(recursive: true).whereType<File>()) {
            if (!model.readAsStringSync().contains(".mapper.dart';")) continue;
            File(
              model.path.replaceFirst(RegExp(r'\.dart$'), '.mapper.dart'),
            ).writeAsStringSync('');
          }
          return ProcessResult(0, 0, '', '');
        }(),
      };

  Future<({int code, String out})> awgen(
    String command, {
    List<String> arguments = const [],
    String? key = _key,
  }) async {
    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runAwgen(
      [command, '--spec', file('appwrite_typed.yaml').path, ...arguments],
      out: out,
      err: err,
      environment: {'APPWRITE_API_KEY': ?key},
      run: run,
    );
    expect('$out$err', isNot(contains(_key)));
    return (code: code, out: '$out$err');
  }

  /// The lines of `doctor` that say that something is not in order, or is
  /// worth knowing.
  List<String> wrong(String out) => [
    for (final line in out.split('\n'))
      if (line.startsWith(RegExp('  [✗!]'))) line.trim(),
  ];

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('awgen_doctor');
    http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    // ignore: cascade_invocations, it is awaited first
    http.listen((request) async {
      final (status, body) = answer(request);
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
      await request.response.close();
    });
    version = '2.8.2';
    dartVersion = '3.12.0';
    scopes = {'keys.read', 'tables.read', 'columns.read', 'indexes.write'};
    asked = [];
    File(
      '../../examples/blog/schema.snapshot.json',
    ).copySync(file('schema.snapshot.json').path);
    spec();
    expect((await awgen('generate')).code, 0);
  });

  tearDown(() async {
    await http.close(force: true);
    directory.deleteSync(recursive: true);
  });

  test('a project in order has nothing to tell', () async {
    final (:code, :out) = await awgen('doctor');
    expect(wrong(out), isEmpty);
    expect(code, 0);
    for (final line in [
      'awgen: ^$generatorVersion allows $generatorVersion',
      'Flutter 3.44.0 from PATH',
      'Dart 3.12.0 from PATH',
      'schema.snapshot.json, Appwrite 2.8, last changed today',
      'appwrite_typed.schema.json is up to date',
      'posts_client: as the spec says, appwrite $appwriteSdkVersion',
      'http://127.0.0.1:${http.port}/v1 runs Appwrite 2.8.2',
      'the key in APPWRITE_API_KEY is accepted',
      'pull, sync: the key has the scopes',
      'indexes: the key has the scopes',
    ]) {
      expect(out, contains('  ✓ $line\n'));
    }
    expect(asked, everyElement(startsWith('GET ')));
  });

  test('what is wrong with the packages is told, and fails', () async {
    file('posts_client/lib/src/posts_client.dart').writeAsStringSync('// Mine');
    Directory(file('posts_client/lib').path)
        .listSync(recursive: true)
        .firstWhere((file) => file.path.endsWith('.mapper.dart'))
        .deleteSync();
    file('posts_client/pubspec.lock').writeAsStringSync(
      'packages: {appwrite: {version: "28.0.0"}}',
    );
    file('appwrite_typed.schema.json').writeAsStringSync('{}');
    dartVersion = '3.11.4';
    final (:code, :out) = await awgen('doctor', arguments: ['--offline']);
    expect(code, 1);
    expect(wrong(out), [
      '✗ Dart 3.11.4 from PATH: the packages need 3.12.0 or newer',
      '✗ appwrite_typed.schema.json is not of this spec and snapshot: run '
          '`awgen schema`',
      '✗ posts_client: 1 file differs from the spec, 1 `.mapper.dart` not '
          'built: run `awgen generate`',
      '✗ posts_client: `appwrite` is 28.0.0, and the code is written for '
          '$appwriteSdkVersion',
    ]);
    expect(asked, isEmpty);
  });

  test('a spec that does not read ends it', () async {
    spec('tabels: {}\n');
    final (:code, :out) = await awgen('doctor');
    expect(code, 1);
    expect(out, contains('✗ '));
    expect(out, contains('unknown key `tabels`'));
    expect(out, isNot(contains('Packages')));
  });

  test('what is generated from the schema is told, and is not wrong', () async {
    final specFile = file('appwrite_typed.yaml');
    file('schema.snapshot.json').deleteSync();
    specFile.writeAsStringSync(
      '${specFile.readAsStringSync()}\n'
      'schema: schema.yaml\n',
    );
    File(
      '../../examples/blog/schema.yaml',
    ).copySync(file('schema.yaml').path);
    final out = (await awgen('doctor', arguments: ['--offline'])).out;
    expect(out, contains('- no schema.snapshot.json yet'));
    expect(
      out,
      contains(
        '! generated from the `schema`, not in the snapshot: the table '
        '`users`, the table `comments`, the table `posts`. `awgen apply` '
        'makes what the server lacks',
      ),
    );
    // The same code as from the snapshot of the server the schema is of.
    expect(out, contains('✓ posts_client: as the spec says'));
    expect(out, isNot(contains('run `awgen pull`')));
  });

  test('no snapshot and no package are told', () async {
    file('schema.snapshot.json').deleteSync();
    var out = (await awgen('doctor', arguments: ['--offline'])).out;
    expect(wrong(out), ['✗ no schema.snapshot.json: run `awgen pull`']);
    File(
      '../../examples/blog/schema.snapshot.json',
    ).copySync(file('schema.snapshot.json').path);
    Directory(file('posts_client').path).deleteSync(recursive: true);
    out = (await awgen('doctor', arguments: ['--offline'])).out;
    expect(wrong(out), [
      '✗ posts_client: not generated yet: run `awgen generate`',
    ]);
  });

  group('the key', () {
    test('that lacks a scope to write, by the list of keys', () async {
      scopes = {'keys.read', 'tables.read', 'columns.read'};
      final (:code, :out) = await awgen('doctor');
      expect(code, 1);
      expect(wrong(out), ['✗ indexes: the key lacks indexes.write']);
    });

    test('has a scope by a wider one too', () async {
      scopes = {'keys.read', 'tables.read', 'tables.write'};
      expect((await awgen('doctor')).code, 0);
    });

    test('that may not read the keys is tried', () async {
      scopes = {'tables.read', 'columns.read'};
      var (:code, :out) = await awgen('doctor');
      expect(code, 0);
      expect(wrong(out), [
        '! indexes: cannot tell whether the key has indexes.write: with '
            '`keys.read` it could look',
      ]);
      scopes = {'tables.read'};
      (:code, :out) = await awgen('doctor');
      expect(code, 1);
      expect(wrong(out).first, '✗ pull, sync: the key lacks columns.read');
      expect(asked, everyElement(startsWith('GET ')));
    });

    test('that is wrong, or is not there', () async {
      var (:code, :out) = await awgen('doctor', key: 'a-wrong-one');
      expect(code, 1);
      expect(wrong(out).single, contains('user_unauthorized'));
      (:code, :out) = await awgen('doctor', key: null);
      expect(code, 0);
      expect(wrong(out), [
        '! APPWRITE_API_KEY is not set, so the key is not tried',
      ]);
    });
  });

  test('a command needs the scopes of what the spec has for it', () {
    Map<String, String> rights(ProjectSpec spec) => {
      for (final (:command, :scopes) in rightsFor(spec, null))
        command: (scopes.toList()..sort()).join(' '),
    };
    expect(rights(readProjectSpec('test/fixtures/every_key.yaml')), {
      'pull, sync':
          'buckets.read columns.read databases.read tables.read '
          'vectorsdb.collections.read vectorsdb.read',
      'check':
          'buckets.read columns.read databases.read functions.read '
          'tables.read vectorsdb.collections.read vectorsdb.read',
      'apply':
          'buckets.read buckets.write columns.read columns.write '
          'databases.read databases.write indexes.read indexes.write '
          'tables.read tables.write vectorsdb.collections.read '
          'vectorsdb.collections.write vectorsdb.indexes.read '
          'vectorsdb.indexes.write vectorsdb.read vectorsdb.write',
      'deploy':
          'files.write functions.read functions.write messages.read '
          'messages.write teams.read teams.write users.read users.write',
    });
    spec('''
settings:
  auth:
    policies: {password-history: 5}
    mockPhones: {"+15550000000": "123456"}
  platforms:
    web: [example.com]
  teams: {editors: Editors}
  api: {services: {graphql: false}}
''');
    expect(
      rights(readProjectSpec(file('appwrite_typed.yaml').path)),
      {
        'pull, sync': 'columns.read tables.read',
        'check':
            'columns.read mocks.read platforms.read project.policies.read '
            'project.read tables.read teams.read',
        'apply':
            'mocks.read mocks.write platforms.read platforms.write '
            'project.policies.read project.policies.write project.read '
            'project.write teams.read teams.write',
        'indexes': 'columns.read indexes.write tables.read',
      },
    );
  });

  test('a section of the settings has a scope the server knows', () {
    // `GET` of each was tried on 2.8.2.
    const known = {
      'keys', 'mocks', 'monitors', 'platforms', 'project', 'project.oauth2',
      'project.policies', 'project.videos.profiles', 'providers', 'rules', //
      'teams', 'templates', 'topics', 'webhooks',
    };
    expect({
      for (final section in settingsSections) scopeOfSection(section.name),
    }, known);
  });

  test('a server of another line, or that is away', () async {
    version = '2.7.3';
    expect(
      wrong((await awgen('doctor')).out).single,
      contains('The server runs Appwrite 2.7.3'),
    );
    await http.close(force: true);
    final (:code, :out) = await awgen('doctor');
    expect(code, 1);
    expect(wrong(out).single, contains('Cannot reach'));
  });
}
