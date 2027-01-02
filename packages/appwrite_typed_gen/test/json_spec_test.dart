// One test starts the generator anew twice, and compiling it takes long on a
// busy machine.
@Timeout(Duration(minutes: 3))
library;

// The spec as JSON: found, read and generated from as the one in YAML.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/json_format.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory directory;
  late StringBuffer out;
  late StringBuffer err;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('awgen_json_test');
    out = StringBuffer();
    err = StringBuffer();
  });

  tearDown(() => directory.deleteSync(recursive: true));

  File file(String name) => File(p.join(directory.path, name));

  Future<int> awgen(List<String> arguments) => runAwgen(
    [...arguments, '--spec', file('appwrite_typed.json').path],
    out: out,
    err: err,
  );

  const small =
      '{"appwrite": "2.8", "package": {"name": "a"}, '
      '"auth": {"methods": ["anonymous"]}}';

  for (final example in Directory(
    '../../examples',
  ).listSync().whereType<Directory>()) {
    test('${p.basename(example.path)} is generated the same', () {
      for (final file in example.listSync().whereType<File>()) {
        final name = p.join(directory.path, p.basename(file.path));
        file.copySync(name);
        if (p.extension(name) != '.yaml') continue;
        // The spec names the others with their new names.
        File(p.setExtension(name, '.json')).writeAsStringSync(
          yamlToJson(
            file
                .readAsStringSync()
                .replaceFirst('schema: schema.yaml', 'schema: schema.json')
                .replaceFirst(
                  'settings: settings.yaml',
                  'settings: settings.json',
                ),
            schema: './any.schema.json',
          ),
        );
      }
      final yaml = generateProject(file('appwrite_typed.yaml').path);
      for (final file in directory.listSync()) {
        if (p.extension(file.path) == '.yaml') file.deleteSync();
      }
      final json = generateProject(file('appwrite_typed.json').path);
      expect(json.keys, yaml.keys);
      for (final MapEntry(key: name, value: package) in yaml.entries) {
        // The README names the file it is generated from, and nothing else
        // may differ.
        expect(json[name]!.files['README.md'], contains('appwrite_typed.json'));
        expect({
          for (final MapEntry(:key, :value) in json[name]!.files.entries)
            key: key == 'README.md'
                ? value.replaceAll('appwrite_typed.json', 'appwrite_typed.yaml')
                : value,
        }, package.files);
        expect(json[name]!.scaffold, package.scaffold);
      }
    });
  }

  test('the spec is found under either name, and not under both', () async {
    final awgen = p.absolute('bin', 'appwrite_typed_gen.dart');
    Future<ProcessResult> run() => Process.run(Platform.resolvedExecutable, [
      awgen,
      'schema',
    ], workingDirectory: directory.path);

    file('appwrite_typed.json').writeAsStringSync(small);
    final found = await run();
    expect(found.exitCode, 0, reason: '${found.stderr}');
    expect(file('appwrite_typed.schema.json').existsSync(), isTrue);

    file('appwrite_typed.yaml').writeAsStringSync(small);
    final both = await run();
    expect(both.exitCode, 2);
    expect(
      both.stderr,
      contains('Both appwrite_typed.yaml and appwrite_typed.json are here'),
    );
  });

  test('the editor is told of the schema by a key', () async {
    const key = r'"$schema": "./appwrite_typed.schema.json",';
    file('appwrite_typed.json').writeAsStringSync(small);
    expect(await awgen(['schema']), 0, reason: '$err');
    expect('$out', contains('put this as the first key of'));
    expect('$out', endsWith('$key\n'));

    out.clear();
    file(
      'appwrite_typed.json',
    ).writeAsStringSync(small.replaceFirst('{', '{$key '));
    expect(await awgen(['schema']), 0, reason: '$err');
    expect('$out', isNot(contains('For hints')));
  });

  test('what is not JSON is told with its place', () async {
    for (final (source, message) in [
      (
        '{\n  "appwrite": "2.8", // the line\n}',
        ':2:22: The spec is not valid JSON: Unexpected character.',
      ),
      ('{\n  "appwrite": "2.8",\n}', ':3:1: The spec is not valid JSON:'),
      ('{"appwrite": ', 'The spec is not valid JSON: Unexpected end of input.'),
      (
        '{"appwrite": "2.8", "appwrite": "2.8"}',
        'The spec is not valid JSON: Duplicate mapping key.',
      ),
      ('[]', 'The spec must be a JSON object.'),
      (small.replaceFirst('auth', 'auht'), 'unknown key `auht`'),
    ]) {
      err.clear();
      file('appwrite_typed.json').writeAsStringSync(source);
      expect(await awgen(['schema']), 2);
      expect('$err', contains(message));
    }
  });

  test('an escape of JSON that YAML does not have is read', () {
    for (final text in ['😀', r'\ud83d\ude00', r'\😀/"', 'a\u0007\n\t']) {
      final source = jsonEncode({'a': text}).replaceAllMapped(
        RegExp('[\ud800-\udfff]'),
        (match) => '\\u${match[0]!.codeUnitAt(0).toRadixString(16)}',
      );
      expect(jsonDecode(source), {'a': text});
      expect(jsonDecode(yamlToJson(jsonForYaml(source))), {'a': text});
    }
  });
}
