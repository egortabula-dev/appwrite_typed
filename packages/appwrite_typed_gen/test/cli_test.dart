import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// A sink that cannot be written to: what a mistake in the generator itself
/// looks like from the outside.
final class _Broken implements StringSink {
  @override
  void write(Object? object) => throw StateError('cannot write');

  @override
  void writeAll(Iterable<dynamic> objects, [String separator = '']) =>
      throw StateError('cannot write');

  @override
  void writeCharCode(int charCode) => throw StateError('cannot write');

  @override
  void writeln([Object? object = '']) => throw StateError('cannot write');
}

void main() {
  late StringBuffer out;
  late StringBuffer err;
  late Directory directory;

  Future<int> awgen(List<String> arguments) =>
      runAwgen(arguments, out: out, err: err);

  String spec(String content) {
    final file = File(p.join(directory.path, 'appwrite_typed.yaml'))
      ..writeAsStringSync(content);
    return file.path;
  }

  setUp(() {
    out = StringBuffer();
    err = StringBuffer();
    directory = Directory.systemTemp.createTempSync('awgen_cli_test');
  });

  tearDown(() => directory.deleteSync(recursive: true));

  test('--help lists the commands and the exit codes', () async {
    expect(await awgen(['--help']), 0);
    for (final command in [
      'init',
      'pull',
      'check',
      'generate',
      'sync',
      'deploy',
    ]) {
      expect('$out', contains('  $command '));
    }
    expect('$out', contains('Exit codes: 0 done'));
    expect('$err', isEmpty);
  });

  test('a command says which options it takes', () async {
    expect(await awgen(['generate', '--help']), 0);
    expect('$out', contains('--[no-]build'));
    expect('$out', contains('--spec'));
    expect('$out', isNot(contains('--[no-]data')));
  });

  test('--version prints the version of the manifest', () async {
    expect(await awgen(['--version']), 0);
    final manifest = loadYaml(File('pubspec.yaml').readAsStringSync()) as Map;
    expect(generatorVersion, manifest['version']);
    expect(generatorVersion, startsWith('$appwriteServerVersion.'));
    expect('$out', startsWith('awgen $generatorVersion '));
  });

  test('a command line that cannot be read is wrong usage', () async {
    expect(await awgen([]), 64);
    expect(await awgen(['genrate']), 64);
    expect('$err', contains('generate'));
    expect(await awgen(['generate', '--nope']), 64);
    // An option of another command is not taken without a word.
    expect(await awgen(['deploy', '--no-build']), 64);
    expect('$out', isEmpty);
  });

  test('a wrong spec is reported with the file and the line', () async {
    final path = spec('appwrite: "2.7"\npackage: {name: a}\ntables: [a]\n');
    expect(await awgen(['generate', '--no-build', '--spec', path]), 2);
    expect('$err', matches(RegExp(r'appwrite_typed\.yaml:3:9: The spec: ')));
    expect('$err', contains('`tables` must be a mapping, but is a list.'));
    expect('$err', isNot(contains('#0')));
  });

  test('a spec that is not there is reported, not thrown', () async {
    expect(
      await awgen(['generate', '--spec', p.join(directory.path, 'no.yaml')]),
      2,
    );
    expect('$err', contains('no.yaml'));
  });

  test('a damaged snapshot is a problem of the files, not of the '
      'generator', () async {
    final path = spec('appwrite: "2.7"\npackage: {name: a}\ntables: {t: }\n');
    final snapshot = File(p.join(directory.path, 'schema.snapshot.json'));
    for (final content in ['<<<<<<< HEAD\n{', '{"appwrite": 5, "tables": 1}']) {
      snapshot.writeAsStringSync(content);
      err.clear();
      expect(await awgen(['generate', '--no-build', '--spec', path]), 2);
      expect('$err', contains('Pull the schema again.'));
    }
  });

  test('a release line that does not fit is said once for the whole '
      'spec', () async {
    final path = spec(
      'appwrite: "2.6"\npackages:\n  a: {auth: {methods: [anonymous]}}\n'
      '  b: {auth: {methods: [anonymous]}}\n',
    );
    expect(await awgen(['generate', '--no-build', '--spec', path]), 2);
    expect('This generator emits'.allMatches('$err'), hasLength(1));
    expect('$err', isNot(contains('errors.')));
  });

  test('a right spec is generated', () async {
    final path = spec(
      File('../../examples/orders/appwrite_typed.yaml').readAsStringSync(),
    );
    File(
      '../../examples/orders/schema.snapshot.json',
    ).copySync(p.join(directory.path, 'schema.snapshot.json'));
    expect(await awgen(['generate', '--no-build', '--spec', path]), 0);
    expect('$out', contains('Generated '));
    expect(
      File(
        p.join(directory.path, 'orders_client', 'pubspec.yaml'),
      ).existsSync(),
      isTrue,
    );
  });

  test('a mistake of the generator is called one, with its stack', () async {
    expect(await runAwgen(['--version'], out: _Broken(), err: err), 70);
    expect('$err', contains('This is a bug in awgen, not in your spec.'));
    expect('$err', contains('cannot write'));
    expect('$err', contains('#0'));
  });

  group('deploy', () {
    String functions(String settings) => spec('''
appwrite: "2.7"
endpoint: https://example.com/v1
project: demo
package: {name: reports_client}
functions:
  reports:
    package: {}
$settings    routes:
      getTags:
        method: GET
        path: /tags
        output: {list: string}
''');

    test('names the functions it knows when asked for another', () async {
      // Act
      final code = await awgen([
        'deploy',
        '--spec',
        functions(''),
        '--function',
        'report',
      ]);

      // Assert
      expect(code, 2);
      expect('$err', contains('There is no function `report` to deploy'));
      expect('$err', contains('Did you mean `reports`?'));
    });

    test('says a function is left out by `deploy: false`', () async {
      // Act
      final code = await awgen([
        'deploy',
        '--spec',
        functions('    deploy: false\n'),
        '--function',
        'reports',
      ]);

      // Assert
      expect(code, 2);
      expect('$err', contains('Function `reports` has `deploy: false`.'));
    });

    test('has nothing to do without a function to deploy', () async {
      expect(
        await awgen(['deploy', '--spec', functions('    deploy: false\n')]),
        0,
      );
      expect('$out', startsWith('Nothing to deploy'));
    });
  });
}
