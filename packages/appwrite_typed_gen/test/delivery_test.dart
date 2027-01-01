import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/delivery.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

const _pubspec =
    '''
name: posts_client

dependencies:
  appwrite: $appwriteSdkVersion
  appwrite_typed: "^$generatorVersion"
  dart_mappable: ^4.10.0
''';

Map<Object?, Object?> _source(String pubspec, String name) =>
    ((loadYaml(pubspec) as Map)['dependencies'] as Map)[name] as Map;

void main() {
  group('a new pubspec takes our packages', () {
    test('by path from the checkout awgen runs from', () {
      final pubspec = deliver(
        _pubspec,
        output: '/work/app/packages/posts_client',
        checkout: '/work/appwrite_typed/packages',
      );
      expect(_source(pubspec, 'appwrite_typed'), {
        'path': '../../../appwrite_typed/packages/appwrite_typed',
      });
      // The rest is as it was.
      expect(pubspec, contains('\n  appwrite: $appwriteSdkVersion\n'));
      expect(pubspec, contains('\n  dart_mappable: ^4.10.0\n'));
    }, testOn: '!windows');

    test('by git at the tag of the release otherwise', () {
      for (final name in [
        'appwrite_typed',
        'appwrite_typed_server',
        'appwrite_functions_router',
      ]) {
        final pubspec = deliver(
          _pubspec.replaceAll('appwrite_typed', name),
          output: '/work/app/posts_client',
          checkout: null,
        );
        expect(_source(pubspec, name), {
          'git': {
            'url': repositoryUrl,
            'ref': 'v$generatorVersion',
            'path': 'packages/$name',
          },
        });
      }
    });

    test('in every package of a spec', () {
      for (final example in ['blog', 'reports']) {
        final packages = generateProject(
          '../../examples/$example/appwrite_typed.yaml',
        );
        for (final MapEntry(key: output, value: package) in packages.entries) {
          final pubspec = loadYaml(package.scaffold['pubspec.yaml']!) as Map;
          final ours = {
            for (final MapEntry(:String key, :value)
                in (pubspec['dependencies'] as Map)
                    .cast<String, Object?>()
                    .entries)
              if (key.startsWith('appwrite_')) key: value,
          };
          expect(ours, isNotEmpty);
          for (final MapEntry(key: name, value: source) in ours.entries) {
            final path = (source! as Map)['path'] as String;
            expect(
              p.canonicalize(p.join(output, path)),
              p.canonicalize(p.join('..', name)),
            );
          }
        }
      }
    });
  });

  group('the checkout', () {
    late Directory directory;

    setUp(
      () => directory = Directory.systemTemp.createTempSync('awgen_delivery'),
    );
    tearDown(() => directory.deleteSync(recursive: true));

    String library(String repository) {
      final packages = p.join(directory.path, repository, 'packages');
      File(
        p.join(packages, 'appwrite_typed', 'pubspec.yaml'),
      ).createSync(recursive: true);
      return p.join(packages, 'appwrite_typed_gen', 'lib', 'a.dart');
    }

    test('is where the packages are next to the generator', () {
      expect(
        checkoutOf(library('appwrite_typed')),
        p.join(directory.path, 'appwrite_typed', 'packages'),
      );
      expect(
        checkoutOf(p.join(directory.path, 'appwrite_typed_gen-3.0.0', 'lib')),
        isNull,
      );
    });

    test('is not the copy pub keeps of a git dependency', () {
      expect(checkoutOf(library('appwrite_typed-${'0a' * 20}')), isNull);
    });
  });

  group('the key `awgen` of a spec', () {
    ProjectSpec read(String awgen, {String more = ''}) => ProjectSpec.fromYaml(
      'appwrite: "2.8"\n'
      'awgen: $awgen\n'
      '$more'
      'package: {name: posts_client}\n'
      'tables: {posts: }\n',
    );

    test('lets the versions it allows through', () {
      expect(read('').awgen, isNull);
      expect(
        read('^$generatorVersion').awgen,
        VersionConstraint.parse('^$generatorVersion'),
      );
      expect(read('">=1.0.0"').awgen, isNotNull);
    });

    test('stops another version, whatever else is in the spec', () {
      expect(
        () => read('^99.1.0', more: 'a key of the future: 1\n'),
        throwsA(
          isA<GenerationException>()
              .having(
                (error) => error.message,
                'message',
                'The spec is for awgen ^99.1.0, and this is awgen '
                    '$generatorVersion.',
              )
              .having(
                (error) => error.hint,
                'hint',
                allOf(
                  contains('`ref: v99.1.0`'),
                  contains('--git-ref v99.1.0'),
                ),
              ),
        ),
      );
    });

    test('is a version', () {
      expect(
        () => read('newest'),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.message,
            'message',
            '`awgen`: `newest` is no version, such as `^$generatorVersion`.',
          ),
        ),
      );
    });
  });
}
