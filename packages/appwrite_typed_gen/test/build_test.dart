import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/file_watch.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _model = '''
    aggregates:
      countUsers:
        model: UserCount
        select: {total: count(*)}
''';

void main() {
  late Directory directory;
  late StringBuffer out;
  late StringBuffer err;
  late List<String> commands;

  /// The exit code of each command, when it is not 0.
  late Map<String, int> failing;

  File file(String path) => File(p.join(directory.path, path));

  void write(String path, String content) => file(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  void spec({String doc = 'One.', String more = '', bool isMember = false}) =>
      write('appwrite_typed.yaml', '''
appwrite: "2.8"
packages:
  people:
    workspace: $isMember
    tables:
      users:
        queries:
          getAdults:
            doc: $doc
            where: [age >= 18]
${more.replaceAll(RegExp('^(?=.)', multiLine: true), '    ')}
  posts:
    workspace: $isMember
    tables:
      users: {client: false}
      comments: {client: false}
      posts: {}
''');

  /// Does what pub and build_runner do, as far as awgen looks at it.
  Future<ProcessResult> run(List<String> command, String output) async {
    final line = '${p.basename(output)}: ${command.join(' ')}';
    commands.add(line);
    final code = failing[line] ?? 0;
    if (code == 0 && command.contains('pub')) {
      final isMember = File(
        p.join(output, 'pubspec.yaml'),
      ).readAsStringSync().contains('resolution: workspace');
      final root = isMember ? directory.path : output;
      File(p.join(root, '.dart_tool', 'package_config.json'))
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');
    } else if (code == 0) {
      for (final model in Directory(
        p.join(output, 'lib'),
      ).listSync(recursive: true).whereType<File>()) {
        if (!model.readAsStringSync().contains(".mapper.dart';")) continue;
        File(
          model.path.replaceFirst(RegExp(r'\.dart$'), '.mapper.dart'),
        ).writeAsStringSync('// Built.\n');
      }
    }
    return ProcessResult(0, code, 'what it said', '');
  }

  Future<int> generate([
    List<String> arguments = const [],
    WaitForChange? waitForChange,
  ]) {
    out = StringBuffer();
    err = StringBuffer();
    commands = [];
    return runAwgen(
      ['generate', '--spec', file('appwrite_typed.yaml').path, ...arguments],
      out: out,
      err: err,
      run: run,
      waitForChange: waitForChange ?? (_) async => const {},
    );
  }

  /// What was told of each package, without the time.
  List<String> told() => [
    for (final line in '$out'.split('\n'))
      if (line.startsWith(RegExp('people|posts')))
        line.replaceFirst(RegExp(r'\d+ s$'), 'N s'),
  ]..sort();

  const pub = 'flutter pub get';
  const build = 'dart run build_runner build';

  setUp(() {
    directory = Directory.systemTemp.createTempSync('awgen_build_test');
    File('../../examples/blog/schema.snapshot.json').copySync(
      file('schema.snapshot.json').path,
    );
    failing = {};
    spec();
  });

  tearDown(() => directory.deleteSync(recursive: true));

  test('a package is built with the Flutter of FVM', () async {
    file('.fvmrc').writeAsStringSync('{}');
    expect(await generate(['--no-build']), 0);
    expect(await generate(), 2);
    expect('$err', contains('Run `fvm install` in ${directory.path}'));
    expect(commands, isEmpty);

    write('.fvm/flutter_sdk/bin/flutter', '');
    expect(await generate(), 0);
    final bin = file('.fvm/flutter_sdk/bin').path;
    expect(
      commands,
      containsAll([
        'people: $bin/flutter pub get',
        'people: $bin/dart run build_runner build',
      ]),
    );
    expect('$out', contains('\nFlutter from ${p.dirname(bin)}\n'));
  }, testOn: '!windows');

  test('a package is built once, and not again for nothing', () async {
    expect(await generate(), 0, reason: '$err');
    expect(
      commands,
      unorderedEquals([
        'people: $pub',
        'posts: $pub',
        'people: $build',
        'posts: $build',
      ]),
    );
    expect('$out', contains('\nBuilding people, posts\n'));

    final client = file('people/lib/src/users_client.dart');
    final written = client.lastModifiedSync();
    expect(await generate(), 0);
    expect(commands, isEmpty);
    expect(told(), [
      'people  nothing changed, no build needed',
      'posts   nothing changed, no build needed',
    ]);
    expect(client.lastModifiedSync(), written);
  });

  test('a comment in a client builds nothing, a model its package', () async {
    await generate();
    spec(doc: 'Two.');
    expect(await generate(), 0);
    expect(commands, isEmpty);
    // The client and the README.
    expect(told().first, 'people  2 files changed, no build needed');

    spec(doc: 'Two.', more: _model);
    expect(await generate(), 0, reason: '$err');
    expect(commands, ['people: $build']);
    expect(told().first, matches(r'^people  \d files changed, built in N s$'));
  });

  test('a type a model imports has it built, its mapper stays', () async {
    await generate();
    final type = file('people/lib/src/models/user_id.dart');
    type.writeAsStringSync('${type.readAsStringSync()}// Mine.\n');
    expect(await generate(['--no-build']), 0);
    expect(told().first, 'people  1 file changed, not built');
    expect(
      file('people/lib/src/models/user_document.mapper.dart').existsSync(),
      isTrue,
    );
    // The run that did not build leaves it to the next one.
    expect(await generate(), 0);
    expect(commands, ['people: $pub', 'people: $build']);
  });

  test('a mapper that is gone is built, one of nothing deleted', () async {
    await generate();
    file('posts/lib/src/models/post_document.mapper.dart').deleteSync();
    write('people/lib/src/old/a.mapper.dart', '');
    expect(await generate(), 0);
    expect(commands, ['posts: $build']);
    expect(Directory(file('people/lib/src/old').path).existsSync(), isFalse);
  });

  test('another pubspec is resolved and built', () async {
    await generate();
    final pubspec = file('posts/pubspec.yaml');
    pubspec.writeAsStringSync('${pubspec.readAsStringSync()}\n# Mine.\n');
    expect(await generate(), 0);
    expect(commands, ['posts: $pub', 'posts: $build']);

    Directory(file('people/.dart_tool').path).deleteSync(recursive: true);
    expect(await generate(), 0);
    expect(commands, ['people: $pub', 'people: $build']);
  });

  test('--rebuild builds everything', () async {
    await generate();
    expect(await generate(['--rebuild']), 0);
    expect(commands, hasLength(4));
    expect(await generate(['--rebuild', '--no-build']), 64);
  });

  test('a build that fails leaves the others alone and is due', () async {
    failing = {'people: $build': 3, 'posts: $pub': 65};
    expect(await generate(), 65);
    expect(commands, isNot(contains('posts: $build')));
    expect('$err', contains('`$build` failed in'));
    expect('$err', contains('what it said'));
    expect('$err', contains('they are not on pub.dev yet'));
    expect(told(), isEmpty);

    failing = {};
    expect(await generate(), 0);
    expect(commands, hasLength(4));
  });

  test('a workspace is resolved once', () async {
    spec(isMember: true);
    write('pubspec.yaml', 'name: root\nworkspace: [people, posts]\n');
    expect(await generate(), 0, reason: '$err');
    expect(
      commands,
      unorderedEquals(['people: $pub', 'people: $build', 'posts: $build']),
    );
    expect(await generate(), 0);
    expect(commands, isEmpty);
  });

  test('--watch goes on after a change, and after a mistake', () async {
    final steps = [
      () => spec(doc: '[', more: 'nope: 1\n'),
      () => spec(doc: 'Two.'),
    ].iterator;
    final watched = <Set<String>>[];
    expect(
      await generate(['--watch'], (since) async {
        watched.add({for (final path in since.keys) p.basename(path)});
        if (!steps.moveNext()) return const {};
        steps.current();
        return {since.keys.first};
      }),
      0,
    );
    expect('$err', isNotEmpty);
    expect('$out', contains('people  2 files changed, no build needed'));
    expect(watched, hasLength(3));
    for (final names in watched) {
      expect(names, {'appwrite_typed.yaml', 'schema.snapshot.json'});
    }
    expect(await generate(['--watch', '--check']), 64);
  });

  test('a change of a file is seen, and that it is gone', () async {
    const interval = Duration(milliseconds: 5);
    final path = file('a.txt').path;
    write('a.txt', 'a');
    var since = statesOf([path, file('b.txt').path]);
    final seen = changedFiles(since, interval: interval);
    write('a.txt', 'longer');
    expect(await seen, {path});
    since = statesOf([path]);
    file('a.txt').deleteSync();
    expect(await changedFiles(since, interval: interval), {path});
  });
}
