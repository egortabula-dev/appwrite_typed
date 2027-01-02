import 'dart:io';
import 'dart:math';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/preview.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late StringBuffer out;
  late StringBuffer err;
  late Directory directory;
  late String specPath;

  Future<int> generate([List<String> arguments = const []]) {
    out = StringBuffer();
    err = StringBuffer();
    return runAwgen(
      ['generate', '--spec', specPath, ...arguments],
      out: out,
      err: err,
    );
  }

  File file(String path) => File(p.join(directory.path, path));

  /// Every file under the directory with its content.
  Map<String, String> disk() => {
    for (final file in directory.listSync(recursive: true).whereType<File>())
      p.relative(file.path, from: directory.path): file.readAsStringSync(),
  };

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('awgen_preview_test');
    specPath = p.join(directory.path, 'appwrite_typed.yaml');
    for (final name in ['appwrite_typed.yaml', 'schema.snapshot.json']) {
      File('../../examples/orders/$name').copySync(file(name).path);
    }
  });

  tearDown(() => directory.deleteSync(recursive: true));

  group('generate --check', () {
    setUp(() => generate(['--no-build']));

    test('passes when the packages match the spec', () async {
      expect(await generate(['--check']), 0);
      expect('$out', 'Nothing to change: the packages match the spec\n');
    });

    test('fails when the spec is ahead of the packages, and writes '
        'nothing', () async {
      final spec = File(specPath);
      spec.writeAsStringSync('${spec.readAsStringSync()}\ntesting: true\n');
      final before = disk();
      expect(await generate(['--check']), 1);
      expect(
        '$out',
        'orders_client\n'
            '  changed  README.md\n'
            '  added    lib/testing.dart\n',
      );
      expect('$err', contains('Run `awgen generate`'));
      expect(disk(), before);
    });

    test('fails when a file was changed, deleted or put in by hand', () async {
      const lib = 'orders_client/lib';
      final client = file('$lib/src/orders_client.dart');
      client.writeAsStringSync('${client.readAsStringSync()}// Mine\n');
      file('$lib/orders_client.dart').deleteSync();
      file('$lib/src/helper.dart').writeAsStringSync('const a = 1;\n');
      expect(await generate(['--check']), 1);
      expect(
        '$out',
        'orders_client\n'
            '  added    lib/orders_client.dart\n'
            '  removed  lib/src/helper.dart\n'
            '  changed  lib/src/orders_client.dart\n',
      );
    });

    test('does not look at mappers, hidden files, line endings and what is '
        'outside lib', () async {
      for (final path in [
        'lib/src/models/order.mapper.dart',
        'lib/.DS_Store',
        'test/orders_test.dart',
        'README.md',
      ]) {
        file('orders_client/$path')
          ..createSync(recursive: true)
          ..writeAsStringSync('anything');
      }
      final client = file('orders_client/lib/src/orders_client.dart');
      client.writeAsStringSync(
        client.readAsStringSync().replaceAll('\n', '\r\n'),
      );
      expect(await generate(['--check']), 0);
    });

    test('a wrong spec is not a difference', () async {
      File(specPath).writeAsStringSync('appwrite: "2.8"\nnope: 1\n');
      expect(await generate(['--check']), 2);
    });
  });

  group('generate --dry-run', () {
    test('lists a package that is not there yet, and writes nothing', () async {
      final before = disk();
      expect(await generate(['--dry-run']), 0);
      expect('$out', contains('\norders_client\n  added '));
      expect('$out', contains('  added    pubspec.yaml\n'));
      expect('$out', isNot(contains('+++')));
      expect('$err', isNot(contains('awgen generate')));
      expect(disk(), before);
    });

    test('names the files a real run changes', () async {
      await generate(['--no-build']);
      file('orders_client/lib/src/old.dart').writeAsStringSync('');
      file('orders_client/analysis_options.yaml').writeAsStringSync('# x\n');
      final pubspec = file('orders_client/pubspec.yaml');
      pubspec.writeAsStringSync(
        pubspec.readAsStringSync().replaceFirst(
          'version: 0.1.0',
          'version: 0.1.5',
        ),
      );
      expect(await generate(['--dry-run']), 0);
      expect(
        '$out',
        'orders_client\n'
            '  changed  analysis_options.yaml\n'
            '  removed  lib/src/old.dart\n',
      );
      await generate(['--no-build']);
      expect(await generate(['--check']), 0);
      expect(pubspec.readAsStringSync(), contains('version: 0.1.5\n'));
    });
  });

  group('--diff', () {
    test('needs --dry-run or --check', () async {
      expect(await generate(['--diff']), 64);
      expect('$err', contains('`--diff` goes with `--dry-run` or `--check`.'));
    });

    test('is a patch that does what a run does', () async {
      await generate(['--no-build']);
      final expected = disk();
      final client = file('orders_client/lib/src/orders_client.dart');
      client.writeAsStringSync(
        client.readAsStringSync().replaceFirst('class ', 'class  ').trimRight(),
      );
      file('orders_client/lib/orders_client.dart').deleteSync();
      file('orders_client/lib/src/helper.dart').writeAsStringSync('// Mine\n');
      expect(await generate(['--check', '--diff']), 1);
      expect('$out', contains('\n-// Mine\n'));

      final patch = file('run.patch')..writeAsStringSync('$out');
      final result = Process.runSync('git', [
        'apply',
        patch.path,
      ], workingDirectory: directory.path);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      patch.deleteSync();
      expect(disk(), expected);
    });

    test('says that a file is not text', () async {
      await generate(['--no-build']);
      file('orders_client/lib/logo.png').writeAsBytesSync([0xff, 0xd8, 0]);
      expect(await generate(['--check', '--diff']), 1);
      expect(
        '$out',
        contains('Binary file orders_client/lib/logo.png differs'),
      );
    });
  });

  test('the list and the diff are in color at a terminal', () async {
    await generate(['--no-build']);
    const lib = 'orders_client/lib';
    file('$lib/orders_client.dart').deleteSync();
    file('$lib/src/helper.dart').writeAsStringSync('// Mine\n');
    file('orders_client/analysis_options.yaml').writeAsStringSync('# x\n');
    final colored = StringBuffer();
    await runAwgen(
      ['generate', '--spec', specPath, '--dry-run', '--diff'],
      out: colored,
      err: err,
      colorOut: true,
    );
    for (final text in [
      '\x1b[1morders_client\x1b[0m\n',
      '  \x1b[32madded    lib/orders_client.dart\x1b[0m\n',
      '  \x1b[31mremoved  lib/src/helper.dart\x1b[0m\n',
      '  \x1b[33mchanged  analysis_options.yaml\x1b[0m\n',
      '\x1b[36m@@ -1,1 +0,0 @@\x1b[0m\n\x1b[31m-// Mine\x1b[0m\n',
    ]) {
      expect('$colored', contains(text));
    }
    // The colors are all there is to the difference.
    await generate(['--dry-run', '--diff']);
    expect('$colored'.replaceAll(RegExp(r'\x1b\[\d+m'), ''), '$out');
  });

  group('diffHunks', () {
    test('shows three lines around a change', () {
      final before = [for (var i = 1; i <= 20; i++) '$i\n'].join();
      expect(
        diffHunks(before, before.replaceFirst('10\n', 'ten\n')),
        '@@ -7,7 +7,7 @@\n 7\n 8\n 9\n-10\n+ten\n 11\n 12\n 13\n',
      );
    });

    test('is empty for equal texts', () {
      expect(diffHunks('a\n', 'a\n'), isEmpty);
      expect(diffHunks('', ''), isEmpty);
    });

    test('turns any text into any other', () {
      final random = Random(1);
      String text() => [
        for (var i = random.nextInt(40); i > 0; i--)
          '${random.nextInt(4)}${i == 1 && random.nextBool() ? '' : '\n'}',
      ].join();
      for (var i = 0; i < 2000; i++) {
        final before = text();
        final after = text();
        final hunks = diffHunks(before, after);
        expect(_patched(before, hunks), after, reason: hunks);
      }
    });
  });
}

/// [before] with [hunks] applied by the numbers of their lines.
String _patched(String before, String hunks) {
  final source = before.split('\n');
  final result = <String>[];
  var at = 0;
  final lines = hunks.split('\n')..removeLast();
  for (final (index, line) in lines.indexed) {
    if (RegExp(r'^@@ -(\d+),(\d+) \+(\d+),(\d+) @@$').firstMatch(line)
        case final match?) {
      final [from, count, to, newCount] = [
        for (var i = 1; i <= 4; i++) int.parse(match[i]!),
      ];
      final start = count == 0 ? from : from - 1;
      while (at < start) {
        result.add('${source[at++]}\n');
      }
      expect(result.length, newCount == 0 ? to : to - 1);
      continue;
    }
    final text = line.substring(1);
    switch (line[0]) {
      case r'\':
        if (!lines[index - 1].startsWith('-')) {
          result.last = result.last.trimRight();
        }
      case '+':
        result.add('$text\n');
      case '-':
        expect(source[at++], text);
      case _:
        expect(source[at++], text);
        result.add('$text\n');
    }
  }
  final rest = source.sublist(at).join('\n');
  return result.join() + rest;
}
