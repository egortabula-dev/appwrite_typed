// The expected messages are long sentences split over lines.
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

ProjectSpec _project(String native, {String second = ''}) =>
    ProjectSpec.fromYaml('''
appwrite: "2.8"
endpoint: https://example.com/v1
project: shop
packages:
  auth_client:
    auth:
      methods:
        - oauthNative: $native
$second
''');

const _withYandex = '[google, {yandex: {clientId: ours}}]';

const _files = {
  'package.json': [1, 2, 3],
  'src/main.js': [4, 5],
};

class _FakeServer implements FunctionServer {
  Map<String, dynamic>? existing;
  final stored = <String, FunctionVariable>{};
  final calls = <String>[];
  List<String> statuses = ['building', 'ready'];
  Uint8List? uploaded;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Map<String, dynamic>?> function(String functionId) async => existing;

  @override
  Future<void> createFunction(Map<String, dynamic> settings) async {
    calls.add('create ${settings['functionId']} ${settings['runtime']}');
    existing = settings;
  }

  @override
  Future<void> updateFunction(
    String functionId,
    Map<String, dynamic> settings,
  ) async => calls.add('update $functionId');

  @override
  Future<Map<String, FunctionVariable>> variables(String functionId) async => {
    ...stored,
  };

  @override
  Future<void> setVariable(
    String functionId,
    String key,
    String value, {
    String? variableId,
    bool secret = false,
  }) async {
    calls.add('${variableId == null ? 'add' : 'change'} $key=$value');
    stored[key] = (
      id: variableId ?? 'v${stored.length}',
      value: value,
      secret: secret,
    );
  }

  @override
  Future<String> createDeployment(
    String functionId,
    Uint8List code, {
    required String entrypoint,
    String? commands,
    bool activate = true,
  }) async {
    calls.add('upload');
    uploaded = code;
    return 'd1';
  }

  @override
  Future<Map<String, dynamic>> deployment(
    String functionId,
    String deploymentId,
  ) async => {
    'status': statuses.length > 1 ? statuses.removeAt(0) : statuses.single,
    'buildLogs': 'npm ERR!',
  };
}

Future<List<String>> _deploy(ProjectSpec spec, _FakeServer server) =>
    deployAuthFunction(spec, server, files: _files, poll: Duration.zero);

void main() {
  final version = authFunctionVersion(_files);

  group('functionProvidersOf', () {
    test('collects the providers that sign in through the function', () {
      expect(functionProvidersOf(_project(_withYandex)), {
        'yandex': {'clientId': 'ours'},
      });
      expect(functionProvidersOf(_project('[google, apple]')), isEmpty);
    });

    test('refuses two packages with different settings of a provider', () {
      expect(
        () => functionProvidersOf(
          _project(
            _withYandex,
            second: '''
  other_client:
    auth:
      methods:
        - oauthNative: [{yandex: {clientId: theirs}}]
''',
          ),
        ),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            contains('two packages give different `clientId`'),
          ),
        ),
      );
    });
  });

  group('the files of the function', () {
    test('ship with the package', () async {
      final files = await authFunctionFiles();

      expect(files.keys, ['package.json', 'src/main.js']);
      expect(utf8.decode(files['src/main.js']!), contains('export default'));
    });

    test('get a version that follows their content', () {
      expect(version, hasLength(8));
      expect(authFunctionVersion(_files), version);
      expect(
        authFunctionVersion({
          ..._files,
          'src/main.js': [4, 6],
        }),
        isNot(version),
      );
    });

    test('are packed into a gzipped tar the system can read', () async {
      final directory = Directory.systemTemp.createTempSync('fp_tar');
      addTearDown(() => directory.deleteSync(recursive: true));
      final archive = File('${directory.path}/code.tar.gz')
        ..writeAsBytesSync(
          tarGz({
            'package.json': utf8.encode('{"type":"module"}'),
            'src/main.js': utf8.encode('export default 1;\n' * 100),
          }),
        );

      final result = await Process.run('tar', [
        '-xzf',
        archive.path,
        '-C',
        directory.path,
      ]);

      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(
        File('${directory.path}/package.json').readAsStringSync(),
        '{"type":"module"}',
      );
      expect(
        File('${directory.path}/src/main.js').readAsStringSync(),
        'export default 1;\n' * 100,
      );
    });
  });

  group('deployAuthFunction', () {
    test('creates the function, sets its variables and waits for the '
        'build', () async {
      final server = _FakeServer();

      final done = await _deploy(_project(_withYandex), server);

      expect(server.calls, [
        'create $authFunctionId node-22',
        'add APPWRITE_TYPED_YANDEX_CLIENT_ID=ours',
        'add $authFunctionVersionVariable=$version',
        'upload',
      ]);
      expect(server.existing?['scopes'], ['users.read', 'users.write']);
      expect(server.existing?['execute'], ['any']);
      expect(server.uploaded, isNotEmpty);
      expect(done.last, 'Deployed the code $version for yandex');
    });

    test('updates a function that exists and changes only the variables '
        'that differ', () async {
      final server = _FakeServer()
        ..existing = {'enabled': true}
        ..stored['APPWRITE_TYPED_YANDEX_CLIENT_ID'] = (
          id: 'v0',
          value: 'ours',
          secret: false,
        )
        ..stored[authFunctionVersionVariable] = (
          id: 'v1',
          value: 'old',
          secret: false,
        );

      await _deploy(_project(_withYandex), server);

      expect(server.calls, [
        'update $authFunctionId',
        'change $authFunctionVersionVariable=$version',
        'upload',
      ]);
    });

    test('fails with the build log when the server cannot build', () async {
      final server = _FakeServer()..statuses = ['failed'];

      expect(
        () => _deploy(_project(_withYandex), server),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            contains('npm ERR!'),
          ),
        ),
      );
    });

    test('touches nothing when no provider needs the function', () async {
      final server = _FakeServer();

      final done = await _deploy(_project('[google, apple]'), server);

      expect(server.calls, isEmpty);
      expect(done.single, startsWith('Nothing to deploy'));
    });
  });

  group('checkAuthFunction', () {
    Future<List<String>> check(ProjectSpec spec, _FakeServer server) =>
        checkAuthFunction(spec, server, files: _files);

    test('is silent when the spec needs no function', () async {
      expect(await check(_project('[google]'), _FakeServer()), isEmpty);
    });

    test('reports a missing function', () async {
      expect(await check(_project(_withYandex), _FakeServer()), [
        'function $authFunctionId: missing, and yandex sign in through it',
      ]);
    });

    test('is silent right after a deploy', () async {
      final server = _FakeServer();
      await _deploy(_project(_withYandex), server);
      server.existing = {...server.existing!, 'deploymentId': 'd1'};

      expect(await check(_project(_withYandex), server), isEmpty);
    });

    test('reports old code, another client id and broken settings', () async {
      final server = _FakeServer()
        ..existing = {
          'enabled': false,
          'deploymentId': '',
          'scopes': ['users.read'],
          'execute': ['users'],
        }
        ..stored['APPWRITE_TYPED_YANDEX_CLIENT_ID'] = (
          id: 'v0',
          value: 'theirs',
          secret: false,
        )
        ..stored[authFunctionVersionVariable] = (
          id: 'v1',
          value: 'old',
          secret: false,
        );

      expect(await check(_project(_withYandex), server), [
        'function $authFunctionId: disabled',
        'function $authFunctionId: has no active deployment',
        'function $authFunctionId: scopes users.read → users.read, '
            'users.write',
        'function $authFunctionId: guests may not execute it',
        'function $authFunctionId: code old → $version',
        'function $authFunctionId: APPWRITE_TYPED_YANDEX_CLIENT_ID theirs → '
            'ours',
      ]);
    });
  });

  test(
    'the function passes its own tests',
    () async {
      final result = await Process.run('node', [
        '--test',
        'test/function/main.test.mjs',
      ]);

      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    },
    skip: _hasNode() ? null : 'node is not installed',
  );
}

bool _hasNode() {
  try {
    return Process.runSync('node', ['--version']).exitCode == 0;
  } on ProcessException {
    return false;
  }
}
