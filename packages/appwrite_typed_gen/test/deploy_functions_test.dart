import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The function `reports` of a spec with [settings] added to it.
FunctionSpec _function([String settings = '']) => ProjectSpec.fromYaml('''
appwrite: "2.8"
package: {name: reports_client}
functions:
  reports:
    package: {}
    env:
      REPORTS_REGION: string!
      REPORTS_LIMIT: {type: int, default: 10}
      REPORTS_PASSWORD: {type: string, secret: true}
    routes:
      getTags:
        method: GET
        path: /tags
        output: {list: string}
$settings''').functionPackages.single;

/// A [FunctionServer] that keeps one function in memory and builds every
/// deployment into the statuses of [statuses].
class _FakeServer implements FunctionServer {
  Map<String, dynamic>? existing;
  final stored = <String, FunctionVariable>{};
  final calls = <String>[];
  List<String> statuses = ['building', 'ready'];
  String? entrypoint;
  String? runtimeOfBuild;
  bool refusesActivation = false;
  Set<String>? shared = {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  String? commands;
  var _deployments = 0;
  var _polls = 0;

  @override
  Future<Map<String, dynamic>?> function(String functionId) async =>
      existing == null ? null : {...existing!};

  @override
  Future<void> createFunction(Map<String, dynamic> settings) async {
    calls.add('create');
    existing = {...settings, 'deploymentId': ''};
  }

  @override
  Future<void> updateFunction(
    String functionId,
    Map<String, dynamic> settings,
  ) async {
    calls.add('update ${settings.keys.join(',')}');
    existing = {...existing!, ...settings};
  }

  @override
  Future<Map<String, FunctionVariable>> variables(String functionId) async => {
    for (final MapEntry(:key, :value) in stored.entries)
      key: value.secret ? (id: value.id, value: '', secret: true) : value,
  };

  @override
  Future<void> setVariable(
    String functionId,
    String key,
    String value, {
    String? variableId,
    bool secret = false,
  }) async {
    if (variableId != null) expect(stored[key]?.id, variableId);
    calls.add('${variableId == null ? 'add' : 'change'} $key');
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
    expect(activate, isFalse);
    runtimeOfBuild = existing!['runtime'] as String;
    this.entrypoint = entrypoint;
    this.commands = commands;
    _polls = 0;
    return 'd${++_deployments}';
  }

  @override
  Future<Map<String, dynamic>> deployment(
    String functionId,
    String deploymentId,
  ) async {
    final status = statuses[_polls.clamp(0, statuses.length - 1)];
    _polls++;
    return {'status': status, 'buildLogs': 'error: lib/main.dart:1'};
  }

  @override
  Future<void> activateDeployment(
    String functionId,
    String deploymentId,
  ) async {
    calls.add('activate');
    if (refusesActivation) throw const GenerationException('no');
    existing!['deploymentId'] = deploymentId;
  }

  @override
  Future<Set<String>?> projectVariables() async => shared;
}

void main() {
  late Directory package;
  late _FakeServer server;

  setUp(() {
    package = Directory.systemTemp.createTempSync('deploy_functions_');
    void write(String path, String content) => File(p.join(package.path, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
    write('pubspec.yaml', 'name: reports_function\n');
    write('lib/main.dart', 'void main() {}\n');
    write('lib/src/report.dart', "part 'report.mapper.dart';\n");
    write('lib/src/report.mapper.dart', "part of 'report.dart';\n");
    write('test/main_test.dart', '');
    write('.env', 'REPORTS_PASSWORD=hunter2\n');
    write('pubspec_overrides.yaml', '');
    server = _FakeServer();
  });

  tearDown(() => package.deleteSync(recursive: true));

  Future<FunctionPlan> plan(
    FunctionSpec function, {
    Map<String, String> values = const {'REPORTS_REGION': 'eu'},
    String? database,
    bool requireValues = true,
    bool force = false,
  }) => planFunction(
    function,
    directory: package.path,
    values: values,
    database: database,
    server: server,
    requireValues: requireValues,
    force: force,
  );

  Future<List<String>> deploy(
    FunctionSpec function, {
    Map<String, String> values = const {'REPORTS_REGION': 'eu'},
    bool force = false,
  }) async => applyFunctionPlan(
    await plan(function, values: values, force: force),
    server,
    poll: Duration.zero,
  );

  group('a function of the spec', () {
    test('is created with its settings, variables and code', () async {
      // Act
      final done = await deploy(_function());

      // Assert
      expect(server.calls.first, 'create');
      expect(server.existing, {
        'functionId': 'reports',
        'name': 'reports',
        'runtime': 'dart-3.11',
        'execute': <String>[],
        'events': <String>[],
        'schedule': '',
        'interval': 0,
        'timeout': 15,
        'enabled': true,
        'logging': true,
        'entrypoint': 'lib/main.dart',
        'commands': 'dart pub get',
        'scopes': <String>[],
        'deploymentId': 'd1',
      });
      expect(server.stored['REPORTS_REGION']?.value, 'eu');
      expect(server.stored, isNot(contains('REPORTS_LIMIT')));
      expect(server.entrypoint, 'lib/main.dart');
      expect(server.commands, 'dart pub get');
      expect(server.stored[versionVariable]?.value, endsWith(':d1'));
      expect(done.last, startsWith('Deployed the code'));
    });

    test('takes the settings of `deploy` and the scopes of `uses`', () {
      // Act
      final settings = functionSettings(
        ProjectSpec.fromYaml('''
appwrite: "2.8"
database: main
package: {name: reports_client}
functions:
  reports:
    package: {}
    uses:
      tables:
        orders: [get]
    deploy:
      name: Reports
      runtime: dart-3.8
      timeout: 30
      execute: [users]
      schedule: "0 3 * * *"
      events: [users.*.create]
      logging: false
      scopes: [users.read]
      commands: dart pub get && dart run build_runner build
    routes:
      getTags:
        method: GET
        path: /tags
        output: {list: string}
''').functionPackages.single,
      );

      // Assert
      expect(settings, {
        'name': 'Reports',
        'runtime': 'dart-3.8',
        'execute': ['users'],
        'events': ['users.*.create'],
        'schedule': '0 3 * * *',
        'interval': 0,
        'timeout': 30,
        'enabled': true,
        'logging': false,
        'entrypoint': 'lib/main.dart',
        'commands': 'dart pub get && dart run build_runner build',
        'scopes': ['rows.read', 'users.read'],
      });
    });

    test('sends what the server keeps by itself only when the spec sets '
        'it', () async {
      // Arrange
      final function = _function('''
    deploy:
      description: Makes reports
      interval: 30
      specification: {run: s-1vcpu-512mb}
      deploymentRetention: 7
''');
      await deploy(_function());
      server.existing!.addAll({
        'buildSpecification': 's-2vcpu-2gb',
        'runtimeSpecification': 's-2vcpu-2gb',
      });

      // Act
      final untouched = await plan(_function());
      final changed = await plan(function);

      // Assert
      expect(untouched.lines, isEmpty);
      expect(changed.lines, [
        'function reports: interval 0 → 30',
        'function reports: description unset → Makes reports',
        'function reports: runtimeSpecification s-2vcpu-2gb → s-1vcpu-512mb',
        'function reports: deploymentRetention unset → 7',
      ]);
      expect(
        () => _function('''
    deploy: {interval: 30, schedule: "0 3 * * *"}
'''),
        throwsA(
          isA<GenerationException>().having(
            (error) => '$error',
            'message',
            contains('by `schedule` or by `interval`, not by both'),
          ),
        ),
      );
    });

    test('is up to date when nothing changed, and uploads nothing', () async {
      // Arrange
      await deploy(_function());
      server.calls.clear();

      // Act
      final plan_ = await plan(_function());
      final done = await applyFunctionPlan(plan_, server);

      // Assert
      expect(plan_.lines, isEmpty);
      expect(done, ['function reports: up to date']);
      expect(server.calls, isEmpty);
    });

    test('is deployed again when a variable changes', () async {
      // Arrange
      await deploy(_function());
      server.calls.clear();

      // Act
      final plan_ = await plan(
        _function(),
        values: const {'REPORTS_REGION': 'us'},
      );
      await applyFunctionPlan(plan_, server, poll: Duration.zero);

      // Assert
      expect(plan_.lines, [
        'function reports: variable REPORTS_REGION: eu → us',
      ]);
      expect(server.calls, [
        'change $versionVariable',
        'change REPORTS_REGION',
        'upload',
        'activate',
        'change $versionVariable',
      ]);
    });

    test('updates only the settings when they alone changed', () async {
      // Arrange
      await deploy(_function());
      server.calls.clear();
      server.existing!['timeout'] = 99;
      server.existing!['installationId'] = 'git';

      // Act
      final plan_ = await plan(_function());
      await applyFunctionPlan(plan_, server);

      // Assert
      expect(plan_.lines, ['function reports: timeout 99 → 15']);
      expect(server.calls.single, startsWith('update installationId,name,'));
    });

    test('is deployed again when the code changes or another deployment is '
        'active', () async {
      // Arrange
      await deploy(_function());
      File(
        p.join(package.path, 'lib/main.dart'),
      ).writeAsStringSync('void main() { print(1); }\n');

      // Act
      final changed = await plan(_function());
      await deploy(_function());
      server.existing!['deploymentId'] = 'by-hand';
      final replaced = await plan(_function());

      // Assert
      expect(changed.lines.single, startsWith('function reports: code '));
      expect(changed.redeploys, isTrue);
      expect(replaced.redeploys, isTrue);
      expect(replaced.lines.single, contains('runs another deployment than'));
    });

    test('notices a changed secret without showing it', () async {
      // Arrange
      await deploy(
        _function(),
        values: const {'REPORTS_REGION': 'eu', 'REPORTS_PASSWORD': 'one'},
      );

      // Act
      final same = await plan(
        _function(),
        values: const {'REPORTS_REGION': 'eu', 'REPORTS_PASSWORD': 'one'},
      );
      final changed = await plan(
        _function(),
        values: const {'REPORTS_REGION': 'eu', 'REPORTS_PASSWORD': 'two'},
      );

      // Assert
      expect(server.stored['REPORTS_PASSWORD']?.secret, isTrue);
      expect(server.stored[secretsVariable]?.value, isNot(contains('one')));
      expect(same.lines, isEmpty);
      expect(changed.lines, [
        'function reports: variable REPORTS_PASSWORD: changed',
      ]);
    });

    test('refuses a run when neither it nor the server has a required '
        'value', () async {
      await expectLater(
        plan(_function(), values: const {}),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            contains('needs REPORTS_REGION'),
          ),
        ),
      );
      expect(server.calls, isEmpty);
    });

    for (final (what, hold) in [
      (
        'the function',
        (_FakeServer server) => server.stored['REPORTS_REGION'] = (
          id: 'v',
          value: 'eu',
          secret: false,
        ),
      ),
      (
        'the project',
        (_FakeServer server) => server.shared = {'REPORTS_REGION'},
      ),
    ]) {
      test('leaves a required variable as it is when $what has it', () async {
        // Arrange
        await deploy(_function());
        server.stored.remove('REPORTS_REGION');
        hold(server);
        server.calls.clear();

        // Act
        final plan_ = await plan(_function(), values: const {});

        // Assert
        expect(plan_.lines, isEmpty);
        expect(plan_.variables, isEmpty);
      });
    }

    test('says that it could not read the variables of the project', () async {
      server.shared = null;
      await expectLater(
        plan(_function(), values: const {}),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            allOf(contains('needs REPORTS_REGION'), contains('project.read')),
          ),
        ),
      );
    });

    test('tells, when values are not required, which one is not set', () async {
      // Act
      server.existing = {'deploymentId': 'd0'};
      final lines = (await plan(
        _function(),
        values: const {},
        requireValues: false,
      )).lines;

      // Assert
      expect(
        lines,
        contains(
          'function reports: variable REPORTS_REGION is '
          'not set',
        ),
      );
    });

    test('refuses a value that is not of the type of the variable', () {
      expect(
        plan(
          _function(),
          values: const {'REPORTS_REGION': 'eu', 'REPORTS_LIMIT': 'ten'},
        ),
        throwsA(isA<GenerationException>()),
      );
    });

    test('fails with the log of a build that failed, and deploys again the '
        'next time', () async {
      // Arrange
      server.statuses = ['building', 'failed'];

      // Act & Assert
      await expectLater(
        deploy(_function()),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            allOf(contains('could not build'), contains('lib/main.dart:1')),
          ),
        ),
      );
      expect(server.stored[versionVariable]?.value, pendingVersion);
      server.statuses = ['ready'];
      expect((await plan(_function())).redeploys, isTrue);
    });

    group('that runs already', () {
      final changed = _function('''
    deploy: {runtime: dart-3.8, scopes: [users.read], timeout: 30}
''');
      const values = {'REPORTS_REGION': 'us'};

      setUp(() async {
        await deploy(_function());
        server.calls.clear();
      });

      test('gets its settings after the build, right before the new code '
          'runs', () async {
        // Act
        await deploy(changed, values: values);

        // Assert
        expect(server.runtimeOfBuild, 'dart-3.8');
        expect(
          [for (final call in server.calls) call.split(' ').first],
          [
            'change',
            'update',
            'change',
            'upload',
            'update',
            'activate',
            'change',
          ],
        );
        expect(server.existing!['scopes'], ['users.read']);
        expect(server.existing!['deploymentId'], 'd2');
      });

      test('keeps its settings and plain variables when the build '
          'fails', () async {
        // Arrange
        final before = {...server.existing!};
        server.statuses = ['failed'];

        // Act
        await expectLater(
          deploy(changed, values: values),
          throwsA(isA<GenerationException>()),
        );

        // Assert
        expect(server.existing, before);
        expect(server.stored['REPORTS_REGION']?.value, 'eu');
        server.statuses = ['ready'];
        expect((await plan(changed, values: values)).lines, hasLength(5));
      });

      test('gets its settings back when the new code cannot be made '
          'active', () async {
        // Arrange
        final before = {...server.existing!};
        server.refusesActivation = true;

        // Act
        await expectLater(
          deploy(changed),
          throwsA(isA<GenerationException>()),
        );

        // Assert
        expect(server.existing, before);
      });

      test('says which secret keeps its new value when the build '
          'fails', () async {
        // Arrange
        await deploy(_function(), values: {...values, 'REPORTS_PASSWORD': 'a'});
        server.statuses = ['failed'];

        // Act & Assert
        await expectLater(
          deploy(_function(), values: {...values, 'REPORTS_PASSWORD': 'b'}),
          throwsA(
            isA<GenerationException>().having(
              (error) => error.message,
              'message',
              contains('The secret variable REPORTS_PASSWORD keeps'),
            ),
          ),
        );
      });
    });

    test('gives the database of the environment to a function with '
        '`uses`', () async {
      // Arrange
      final function = ProjectSpec.fromYaml('''
appwrite: "2.8"
database: main
package: {name: reports_client}
functions:
  reports:
    package: {}
    uses:
      tables:
        orders: [get]
    routes:
      getTags:
        method: GET
        path: /tags
        output: {list: string}
''').functionPackages.single;

      // Act
      await applyFunctionPlan(
        await plan(function, database: 'live'),
        server,
        poll: Duration.zero,
      );

      // Assert
      expect(server.stored['APPWRITE_TYPED_DATABASE_ID']?.value, 'live');
      expect(server.existing!['scopes'], ['rows.read']);
    });
  });

  group('the code of a function', () {
    test('leaves out tests, local files and what starts with a dot', () {
      // Act
      final files = bundleFunction(package.path, function: 'reports');

      // Assert
      expect(files.keys.toSet(), {
        'pubspec.yaml',
        'lib/main.dart',
        'lib/src/report.dart',
        'lib/src/report.mapper.dart',
      });
    });

    test('refuses a package whose models were not built', () {
      File(p.join(package.path, 'lib/src/report.mapper.dart')).deleteSync();
      expect(
        () => bundleFunction(package.path, function: 'reports'),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            contains('needs lib/src/report.mapper.dart'),
          ),
        ),
      );
    });

    test('refuses a dependency by `path:` from outside the package', () {
      // Arrange
      File(p.join(package.path, 'pubspec.yaml')).writeAsStringSync('''
name: reports_function
dependencies:
  inside:
    path: packages/inside
  appwrite_functions_router:
    path: ../router
  fpdart: ^1.2.0
  other:
    git: {url: https://example.com/other.git}
''');

      // Act & Assert
      expect(
        () => bundleFunction(package.path, function: 'reports'),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('appwrite_functions_router (../router)'),
              isNot(contains('inside')),
              isNot(contains('other')),
            ),
          ),
        ),
      );
    });

    test('packs a path longer than a tar name can hold', () async {
      // Arrange
      final long = 'lib/src/generated/tables/exceptions/${'a' * 90}.dart';
      final archive = File(p.join(package.path, 'code.tar.gz'))
        ..writeAsBytesSync(tarGz({long: utf8.encode('x')}));

      // Act
      final listed = await Process.run('tar', ['-tzf', archive.path]);

      // Assert
      expect('${listed.stdout}'.trim(), long);
    });

    test('has a version that changes with a file or a setting of the '
        'build', () {
      final files = {
        'a': [1],
      };
      expect(
        bundleVersion(files),
        bundleVersion({
          'a': [1],
        }),
      );
      expect(
        bundleVersion(files),
        isNot(
          bundleVersion({
            'a': [2],
          }),
        ),
      );
      expect(
        bundleVersion(files, ['dart pub get']),
        isNot(bundleVersion(files, ['dart pub get && make'])),
      );
    });
  });

  group('the spec of deployment', () {
    test('is taken by default, and `deploy: false` leaves it out', () {
      expect(_function().deploy?.runtime, 'dart-3.11');
      expect(
        ProjectSpec.fromYaml('''
appwrite: "2.8"
package: {name: reports_client}
functions:
  reports:
    package: {}
    deploy: false
    routes:
      getTags:
        method: GET
        path: /tags
        output: {list: string}
''').functionPackages.single.deploy,
        isNull,
      );
    });

    for (final (what, settings, message) in [
      (
        'a runtime that is not Dart',
        '    deploy: {runtime: node-22}\n',
        '`runtime` is a Dart runtime',
      ),
      (
        'a Dart older than 3.8',
        '    deploy: {runtime: dart-3.5}\n',
        '`runtime` is a Dart runtime',
      ),
      (
        'a timeout that is not seconds',
        '    deploy: {timeout: 0}\n',
        '`timeout` is a number of seconds',
      ),
      ('an unknown key', '    deploy: {memory: 512}\n', 'memory'),
      (
        'a role that Appwrite does not have',
        '    deploy: {execute: [everyone]}\n',
        '`everyone` in `execute` is not a role of Appwrite',
      ),
      (
        'a role with an empty id',
        '    deploy: {execute: ["team:"]}\n',
        '`team:` in `execute` is not a role of Appwrite',
      ),
      (
        'a scope that Appwrite does not have',
        '    deploy: {scopes: [rows.readwrite]}\n',
        '`rows.readwrite` in `scopes` is not a scope',
      ),
    ]) {
      test('refuses $what', () {
        expect(
          () => _function(settings),
          throwsA(
            isA<GenerationException>().having(
              (error) => error.toString(),
              'message',
              contains(message),
            ),
          ),
        );
      });
    }

    test('takes every kind of role of Appwrite', () {
      const roles = [
        'any',
        'guests',
        'users',
        'users/verified',
        'user:u1',
        'user:u1/unverified',
        'team:t1',
        'team:t1/owner',
        'member:m1',
        'label:vip',
      ];
      final quoted = roles.map((role) => '"$role"').join(', ');
      expect(
        _function(
          '    deploy: {execute: [$quoted]}\n',
        ).deploy!.execute.map((role) => role.value),
        roles,
      );
    });

    test('refuses the id of the sign-in function', () {
      expect(
        () => ProjectSpec.fromYaml('''
appwrite: "2.8"
package: {name: reports_client}
functions:
  appwrite-typed-auth:
    name: Auth
    package: {name: auth_function}
    routes:
      getTags:
        method: GET
        path: /tags
        output: {list: string}
'''),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.toString(),
            'message',
            contains('is the id of the sign-in function'),
          ),
        ),
      );
    });
  });

  group('a file of values', () {
    test('reads lines, quotes and comments', () {
      // Arrange
      final file = File(p.join(package.path, 'values.env'))
        ..writeAsStringSync(
          '# values\n'
          'A=1\n'
          'export B = two words # note\n'
          'C="with # hash"\n'
          "D='x'\n",
        );

      // Act & Assert
      expect(readEnvFile(file.path), {
        'A': '1',
        'B': 'two words',
        'C': 'with # hash',
        'D': 'x',
      });
    });
  });
}
