import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A spec with `packages` and the functions described next to them.
const _source = r'''
appwrite: "2.8"
packages:
  app_client:
    functions: [social_auth]
  admin_client:
    target: server
    functions: [social_auth, reports]
functions:
  social_auth:
    package: {}
    routes:
      exchange: {method: POST}
  reports:
    routes:
      getReport: {method: GET, path: /reports/$reportId}
  nightly_cleanup:
    package: {}
    deploy:
      schedule: "0 3 * * *"
''';

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.toString(),
    'message',
    contains(fragment),
  ),
);

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('shared_functions_');
  });

  tearDown(() => directory.deleteSync(recursive: true));

  Map<String, GeneratedPackage> generated(String source) {
    final file = File(p.join(directory.path, 'appwrite_typed.yaml'))
      ..writeAsStringSync(source);
    return generateProject(file.path).map(
      (path, package) =>
          MapEntry(p.relative(path, from: directory.path), package),
    );
  }

  group('Functions described next to `packages`', () {
    test('are read once, whichever packages name them', () {
      // Act
      final project = ProjectSpec.fromYaml(_source);

      // Assert
      expect(
        [for (final function in project.allFunctions) function.id],
        ['social_auth', 'reports', 'nightly_cleanup'],
      );
      expect(
        [for (final function in project.functionPackages) function.id],
        ['social_auth', 'nightly_cleanup'],
      );
      expect(
        [for (final function in project.packages[0].functions) function.id],
        ['social_auth'],
      );
      expect(
        identical(
          project.packages[0].functions.single,
          project.packages[1].functions.first,
        ),
        isTrue,
      );
    });

    test('give a client only to the packages that name them', () {
      // Act
      final packages = generated(_source);

      // Assert
      expect(packages.keys, {
        'app_client',
        'admin_client',
        'social_auth_function',
        'nightly_cleanup_function',
      });
      expect(
        packages['app_client']!.files.keys,
        contains('lib/src/social_auth_function_client.dart'),
      );
      expect(
        packages['app_client']!.files.keys,
        isNot(contains('lib/src/reports_function_client.dart')),
      );
      expect(
        packages['admin_client']!.files.keys,
        containsAll([
          'lib/src/social_auth_function_client.dart',
          'lib/src/reports_function_client.dart',
        ]),
      );
      for (final name in ['app_client', 'admin_client']) {
        expect(
          packages[name]!.files.keys.where((path) => path.contains('nightly')),
          isEmpty,
          reason: 'no client of a function only the server starts',
        );
      }
    });

    test('need no package that calls them', () {
      // Arrange
      const source = '''
appwrite: "2.8"
packages:
  app_client:
    auth: {methods: [anonymous]}
functions:
  nightly_cleanup:
    package: {}
    deploy:
      schedule: "0 3 * * *"
''';

      // Act
      final packages = generated(source);

      // Assert
      expect(packages.keys, {'app_client', 'nightly_cleanup_function'});
    });

    test('are refused in a package that describes one of them again', () {
      expect(
        () => ProjectSpec.fromYaml(
          _source.replaceFirst(
            'functions: [social_auth]',
            'functions: {social_auth: {routes: {exchange: {method: POST}}}}',
          ),
        ),
        _fails(
          'function `social_auth` is described under `functions` at the top '
          'of the spec too',
        ),
      );
    });

    test('are refused by a name the spec does not describe', () {
      expect(
        () => ProjectSpec.fromYaml(
          _source.replaceFirst('[social_auth]', '[social_aut]'),
        ),
        _fails('the spec describes no function `social_aut`'),
      );
    });

    test('are refused when named twice in a package', () {
      expect(
        () => ProjectSpec.fromYaml(
          _source.replaceFirst('[social_auth]', '[social_auth, social_auth]'),
        ),
        _fails('names function `social_auth` twice'),
      );
    });

    test('are refused in a package when there is nothing to call', () {
      expect(
        () => ProjectSpec.fromYaml(
          _source.replaceFirst('[social_auth]', '[nightly_cleanup]'),
        ),
        _fails('function `nightly_cleanup` has no `routes`'),
      );
    });

    test('keep a package that only calls functions from being empty', () {
      expect(
        () => ProjectSpec.fromYaml(
          _source.replaceFirst('functions: [social_auth]', 'functions: []'),
        ),
        _fails('Package `app_client` needs'),
      );
    });

    test('cannot be a list in a spec of one package', () {
      expect(
        () => ProjectSpec.fromYaml('''
appwrite: "2.8"
package: {name: calls_client}
functions: [reports]
'''),
        _fails('`functions`'),
      );
    });
  });
}
