@TestOn('!windows')
library;

import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/toolchain.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory directory;
  late String output;

  String at(String path) => p.join(directory.path, path);

  /// A Flutter at [path], as far as awgen looks at it.
  void flutter(String path, {String? version}) {
    File(at('$path/bin/flutter')).createSync(recursive: true);
    if (version == null) return;
    File(at('$path/bin/cache/flutter.version.json'))
      ..createSync(recursive: true)
      ..writeAsStringSync('{"frameworkVersion": "$version"}');
  }

  setUp(() {
    directory = Directory.systemTemp.createTempSync('awgen_toolchain');
    output = at('app/packages/posts_client');
  });
  tearDown(() => directory.deleteSync(recursive: true));

  test('is the one FVM keeps above the package', () {
    flutter('sdks/3.44.1', version: '3.44.1');
    Directory(at('app/.fvm')).createSync(recursive: true);
    Link(at('app/.fvm/flutter_sdk')).createSync(at('sdks/3.44.1'));
    File(at('app/.fvmrc')).writeAsStringSync('{"flutter": "3.44.1"}');

    final tools = Toolchain.of(output, {'PATH': at('elsewhere')});
    final root = at('app/.fvm/flutter_sdk');
    expect('$tools', 'Flutter 3.44.1 from $root');
    expect(tools(['dart', 'pub', 'get']), ['$root/bin/dart', 'pub', 'get']);
  });

  test('is missed when FVM is to keep one and does not yet', () {
    File(at('app/.fvmrc')).createSync(recursive: true);
    expect(
      () => Toolchain.of(output, const {}),
      throwsA(
        isA<GenerationException>().having(
          (error) => error.message,
          'message',
          contains('Run `fvm install` in ${at('app')}'),
        ),
      ),
    );
  });

  test('is the one of PATH otherwise, called by its name', () {
    flutter('sdk', version: '3.44.0');
    final tools = Toolchain.of(output, {'PATH': '/nowhere:${at('sdk/bin')}'});
    expect('$tools', 'Flutter 3.44.0 from PATH');
    expect(tools(['flutter', 'pub', 'get']), ['flutter', 'pub', 'get']);
    expect('${Toolchain.of(output, const {})}', 'Flutter from PATH');
  });

  test('is the one of AWGEN_FLUTTER_ROOT before any other', () {
    flutter('sdk');
    File(at('app/.fvmrc')).createSync(recursive: true);
    final tools = Toolchain.of(output, {'AWGEN_FLUTTER_ROOT': at('sdk')});
    expect('$tools', 'Flutter from AWGEN_FLUTTER_ROOT');
    expect(tools(['flutter']), [at('sdk/bin/flutter')]);
    expect(
      () => Toolchain.of(output, {'AWGEN_FLUTTER_ROOT': at('nothing')}),
      throwsA(isA<GenerationException>()),
    );
  });
}
